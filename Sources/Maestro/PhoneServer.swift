import FlyingFox
import Foundation
import MaestroCore
import os

/// The HTTP server of the phone on 127.0.0.1 (KTD1, KTD2). Off the main actor it checks every request with the
/// gatekeeper, reads the body, serves the web files, icons and chats and encodes the answers; the bridge gets one
/// `MainActor.run` per request with `Sendable` values (KTD14).
final class PhoneServer: HTTPHandler, Sendable {
    static let defaultPort = 7766
    private static let log = Logger(subsystem: "Maestro", category: "Phone")
    /// The files of the web app, served by these names only, never as a folder (KTD13).
    private static let webFiles: [String: String] = [
        "index.html": "text/html; charset=utf-8", "app.js": "text/javascript; charset=utf-8",
        "app.css": "text/css; charset=utf-8", "sw.js": "text/javascript; charset=utf-8",
        "manifest.webmanifest": "application/manifest+json", "icon-180.png": "image/png", "icon-512.png": "image/png",
    ]
    /// No inline script and no frame around the app; on every answer, so no page can be framed (KTD13).
    private static let securityHeaders: HTTPHeaders = [
        HTTPHeader("Content-Security-Policy"): "default-src 'self'; frame-ancestors 'none'",
        HTTPHeader("X-Frame-Options"): "DENY",
        HTTPHeader("X-Content-Type-Options"): "nosniff",
    ]

    private let port: Int
    /// `MAESTRO_PORT` is set: loopback is a valid host and no Tailscale login is needed (KTD2).
    private let testRun: Bool
    private let webFolder: URL?
    /// Where the files the phone sends go (`uploads/`).
    private let support: URL
    private let icons: IconResolver
    private let bridge: PhoneBridge
    private let chats = ChatCache()
    /// HP's Tailscale login once it was looked up, and the projects whose icon may be served.
    private let state = OSAllocatedUnfairLock<(login: String?, projects: Set<Project.ID>)>(initialState: (nil, []))

    init(port: Int, testRun: Bool, webFolder: URL?, support: URL, bridge: PhoneBridge) {
        self.port = port
        self.testRun = testRun
        self.webFolder = webFolder
        self.support = support
        self.bridge = bridge
        // Only `iconURL(for:)` is used; the server never searches.
        icons = IconResolver(iconsFolder: support.appendingPathComponent("icons")) { _ in Data() }
    }

    /// Listens until the task is cancelled; throws when the port cannot be bound.
    func run() async throws {
        let server = HTTPServer(address: try .inet(ip4: "127.0.0.1", port: UInt16(port)), handler: self)
        Self.log.info("Phone server on 127.0.0.1:\(self.port), test run: \(self.testRun)")
        try await server.run()
    }

    func handleRequest(_ request: HTTPRequest) async throws -> HTTPResponse {
        let method = request.method.rawValue
        let declared = request.headers[.contentLength].flatMap(Int.init) ?? 0
        if !testRun, state.withLock({ $0.login }) == nil { await lookUpLogin() }
        let verdict = check(request, method: method, bodyLength: declared)
        guard verdict == .allow else { return error(verdict.rawValue, "Geweigerd") }
        let body = method == "GET" ? Data() : try await request.bodyData
        if body.count > PhoneRequestGuard.bodyLimit(method: method, path: request.path) { return error(413, "Te groot") }
        switch (method, request.path) {
        case ("GET", "/api/home"):
            let (home, projects) = await MainActor.run { [bridge] in (bridge.home(), bridge.projectIDs) }
            remember(projects)
            return json(home)
        case ("GET", "/api/pane"):
            return await pane(request)
        case ("POST", "/api/send"): return await act(body) { (bridge, request: PhoneSendRequest) in bridge.send(request) }
        case ("POST", "/api/choose"): return await act(body) { (bridge, request: PhoneChooseRequest) in bridge.choose(request) }
        case ("POST", "/api/start"): return await act(body) { (bridge, request: PhoneProjectRequest) in bridge.start(request) }
        case ("POST", "/api/stop"): return await act(body) { (bridge, request: PhoneProjectRequest) in bridge.stop(request) }
        case ("POST", "/api/close"): return await act(body) { (bridge, request: PhoneProjectRequest) in bridge.close(request) }
        case ("POST", "/api/deactivate"):
            return await act(body) { (bridge, request: PhoneProjectRequest) in bridge.deactivate(request) }
        case ("POST", "/api/rename"): return await act(body) { (bridge, request: PhoneRenameRequest) in bridge.rename(request) }
        case ("POST", "/api/upload"): return await upload(request, body)
        case ("POST", "/api/janitor/open"):
            return await act(body) { (bridge, request: PhoneJanitorOpenRequest) in bridge.openIssue(request) }
        case ("POST", "/api/janitor/close"):
            guard let request = try? JSONDecoder().decode(PhoneJanitorOpenRequest.self, from: body) else {
                return error(400, "Onleesbare vraag")
            }
            return reply(await bridge.closeIssue(request))
        case ("GET", "/api/push/key"): return reply(await MainActor.run { [bridge] in bridge.pushKey() })
        case ("POST", "/api/push/subscribe"):
            return await act(body) { (bridge, request: PushSubscription) in bridge.subscribe(request) }
        case ("GET", let path) where path.hasPrefix("/icons/"): return icon(path)
        case ("GET", "/"): return file("index.html")
        case ("GET", let path): return file(String(path.dropFirst()))
        default: return error(404, "Niet gevonden")
        }
    }

    // MARK: Gatekeeper

    private func check(_ request: HTTPRequest, method: String, bodyLength: Int) -> PhoneRequestGuard.Verdict {
        PhoneRequestGuard.check(
            method: method, path: request.path, host: request.headers[.host], origin: request.headers[HTTPHeader("Origin")],
            contentType: request.headers[.contentType], bodyLength: bodyLength,
            login: request.headers[HTTPHeader("Tailscale-User-Login")], expectedLogin: state.withLock { $0.login },
            port: port, testRun: testRun)
    }

    /// Asks `tailscale status --json` for HP's login; a failure leaves it unknown, so the next request asks again (KTD2).
    private func lookUpLogin() async {
        guard let tailscale = await Subprocess.path(of: "tailscale", fixedPath: "/opt/homebrew/bin/tailscale", run: Subprocess.run),
              let output = try? await Subprocess.run(tailscale, ["status", "--json"], URL(fileURLWithPath: NSHomeDirectory()), nil, 10),
              let login = PhoneRequestGuard.ownLogin(fromStatus: Data(output.utf8)) else {
            return Self.log.error("Could not look up the Tailscale login; the phone server lets nothing in")
        }
        state.withLock { $0.login = login }
    }

    // MARK: API

    /// The pane at the place in the query, with its chat read off the main actor from the path the bridge gives (KTD5).
    private func pane(_ request: HTTPRequest) async -> HTTPResponse {
        let query = request.query
        guard let project = query["project"].flatMap(UUID.init(uuidString:)),
              let kind = query["column"].flatMap(PaneKind.init(rawValue:)),
              let index = query["slot"].flatMap(Int.init) else { return error(400, "Onvolledige vraag") }
        let ref = PhonePaneRef(project: project, pane: PaneRef(kind: kind, index: index))
        let (snapshot, projects) = await MainActor.run { [bridge] in (bridge.pane(ref), bridge.projectIDs) }
        remember(projects)
        switch snapshot {
        case .failure(let failure): return reply(failure.reply)
        case .success(var snapshot):
            if let conversation = snapshot.conversation {
                snapshot.view.chat = await chats.chat(projectPath: conversation.projectPath, session: conversation.session)
            }
            return json(snapshot.view)
        }
    }

    /// Stores the file the phone sent off the main actor, then lets the bridge put its path on the prompt of the pane;
    /// a file the pane did not take is removed again.
    private func upload(_ request: HTTPRequest, _ body: Data) async -> HTTPResponse {
        let query = request.query
        guard let project = query["project"].flatMap(UUID.init(uuidString:)),
              let kind = query["column"].flatMap(PaneKind.init(rawValue:)),
              let index = query["slot"].flatMap(Int.init),
              let paneID = query["paneID"].map(PaneID.init) else { return error(400, "Onvolledige vraag") }
        let ref = PhonePaneRef(project: project, pane: PaneRef(kind: kind, index: index))
        let url: URL
        do {
            url = try PhoneUpload.store(body, name: query["name"] ?? "bestand", in: support.appendingPathComponent("uploads"))
        } catch {
            Self.log.error("Could not store an upload from the phone: \(error)")
            return self.error(500, "Bestand niet bewaard")
        }
        let reply = await MainActor.run { [bridge] in bridge.attach(ref, paneID: paneID, path: url.path) }
        if reply.status != 200 { try? FileManager.default.removeItem(at: url) }
        return self.reply(reply)
    }

    /// Decodes the body off the main actor, then lets the bridge act in one turn of the main actor.
    private func act<Request: Decodable & Sendable>(
        _ body: Data, _ action: @escaping @MainActor @Sendable (PhoneBridge, Request) -> PhoneReply
    ) async -> HTTPResponse {
        guard let request = try? JSONDecoder().decode(Request.self, from: body) else { return error(400, "Onleesbare vraag") }
        return reply(await MainActor.run { [bridge] in action(bridge, request) })
    }

    // MARK: Files

    private func remember(_ projects: Set<Project.ID>) { state.withLock { $0.projects = projects } }

    /// The icon of a known project only: `/icons/<uuid>.png` (KTD13).
    private func icon(_ path: String) -> HTTPResponse {
        let name = path.dropFirst("/icons/".count)
        guard name.hasSuffix(".png"), let id = UUID(uuidString: String(name.dropLast(4))),
              state.withLock({ $0.projects.contains(id) }),
              let data = try? Data(contentsOf: icons.iconURL(for: id)) else { return error(404, "Niet gevonden") }
        return response(200, data, type: "image/png")
    }

    /// A file of the web app by its name from the fixed list; until the app holds the folder it is 404.
    private func file(_ name: String) -> HTTPResponse {
        guard let type = Self.webFiles[name], let folder = webFolder,
              let data = try? Data(contentsOf: folder.appendingPathComponent(name)) else { return error(404, "Niet gevonden") }
        return response(200, data, type: type)
    }

    // MARK: Answers

    private func reply(_ reply: PhoneReply) -> HTTPResponse {
        guard let body = reply.body else { return response(reply.status, Data(), type: nil) }
        return json(body, status: reply.status)
    }

    private func json(_ value: any Encodable, status: Int = 200) -> HTTPResponse {
        do {
            return response(status, try JSONEncoder().encode(value), type: "application/json")
        } catch {
            Self.log.error("Could not encode a phone answer: \(error)")
            return response(500, Data(), type: nil)
        }
    }

    private func error(_ status: Int, _ message: String) -> HTTPResponse { json(PhoneError(error: message), status: status) }

    private func response(_ status: Int, _ body: Data, type: String?) -> HTTPResponse {
        var headers = Self.securityHeaders
        if let type { headers[.contentType] = type }
        headers[.cacheControl] = "no-store"
        return HTTPResponse(statusCode: HTTPStatusCode(status, phrase: HTTPURLResponse.localizedString(forStatusCode: status)),
                            headers: headers, body: body)
    }
}
