import Foundation

/// Gatekeeper of the phone API: lets a request in only from HP's phone through 'tailscale serve' (KTD2).
public enum PhoneRequestGuard {
    /// Outcome of a check; the raw value is the HTTP status.
    public enum Verdict: Int, Sendable {
        case allow = 200, forbidden = 403, payloadTooLarge = 413, unsupportedMediaType = 415
    }

    public static let maxBodyLength = 64 * 1024
    public static let maxUploadLength = 20 * 1024 * 1024
    public static let maxSaveLength = 2 * 1024 * 1024

    /// The body limit of a route: 20 MB for an upload, 2 MB for saving a file, else 64 KB; the server checks the read body against it too.
    public static func bodyLimit(method: String, path: String) -> Int {
        guard method.uppercased() == "POST" else { return maxBodyLength }
        return switch path {
        case "/api/upload": maxUploadLength
        case "/api/file/save": maxSaveLength
        default: maxBodyLength
        }
    }

    private static func isUpload(method: String, path: String) -> Bool { method.uppercased() == "POST" && path == "/api/upload" }

    /// Checks a request; in a test run loopback is the host and no login is needed.
    public static func check(
        method: String, path: String, host: String?, origin: String?, contentType: String?, bodyLength: Int,
        login: String?, expectedLogin: String?, port: Int, testRun: Bool
    ) -> Verdict {
        guard let host = host?.lowercased() else { return .forbidden }
        let ownOrigin: String
        if host.hasSuffix(".ts.net") { ownOrigin = "https://\(host)" }
        else if testRun && host == "127.0.0.1:\(port)" { ownOrigin = "http://\(host)" }
        else { return .forbidden }
        if let origin, origin.lowercased() != ownOrigin { return .forbidden }
        if !testRun, expectedLogin == nil || login != expectedLogin { return .forbidden }
        if bodyLength > bodyLimit(method: method, path: path) { return .payloadTooLarge }
        let mediaType = contentType?.split(separator: ";", omittingEmptySubsequences: false).first
            .map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
        let required = isUpload(method: method, path: path) ? "application/octet-stream" : "application/json"
        if method.uppercased() != "GET", mediaType != required { return .unsupportedMediaType }
        return .allow
    }

    /// The login of the own user from 'tailscale status --json'; nil when it is not there.
    public static func ownLogin(fromStatus data: Data) -> String? {
        struct Status: Decodable {
            struct Node: Decodable { let UserID: Int64 }
            struct User: Decodable { let LoginName: String }
            let me: Node?
            let users: [String: User]?
            enum CodingKeys: String, CodingKey { case me = "Self", users = "User" }
        }
        guard let status = try? JSONDecoder().decode(Status.self, from: data), let id = status.me?.UserID,
              let login = status.users?[String(id)]?.LoginName, !login.isEmpty else { return nil }
        return login
    }
}
