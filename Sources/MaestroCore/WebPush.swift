import CryptoKit
import Foundation

/// Sends a push request and returns the HTTP status.
public typealias PushSender = @Sendable (URLRequest) async throws -> Int

/// Why a notification or a subscription was not accepted.
public enum WebPushError: Error, Equatable, Sendable {
    /// The support folder has no 'push-contact' with a mailto address.
    case noContact
    /// The subscription has no https endpoint on a known push service, bad keys, or would be the eleventh.
    case invalidSubscription
    /// The push service answered with this status, also after retries; 0 means no answer.
    case failed(status: Int)
}

/// A browser's push subscription, in the shape of `PushSubscription.toJSON()`.
public struct PushSubscription: Codable, Equatable, Sendable {
    public struct Keys: Codable, Equatable, Sendable {
        public let p256dh: String
        public let auth: String

        public init(p256dh: String, auth: String) {
            self.p256dh = p256dh
            self.auth = auth
        }
    }

    public let endpoint: String
    public let keys: Keys

    public init(endpoint: String, keys: Keys) {
        self.endpoint = endpoint
        self.keys = keys
    }
}

/// Web push with VAPID (RFC 8292) and aes128gcm encryption (RFC 8291), keyed by 'vapid.key' in the support folder.
public struct WebPush: Sendable {
    private let supportFolder: URL
    private let key: P256.Signing.PrivateKey
    private let send: PushSender
    private let retryDelay: Duration

    /// The uncompressed public key of 65 bytes, the `applicationServerKey` of the browser.
    public var publicKey: Data { key.publicKey.x963Representation }

    /// Loads the key pair, making it once when the folder has none; a broken key file throws.
    public init(supportFolder: URL, send: @escaping PushSender = WebPush.urlSession, retryDelay: Duration = .seconds(2)) throws {
        let url = supportFolder.appendingPathComponent("vapid.key")
        if FileManager.default.fileExists(atPath: url.path) {
            key = try P256.Signing.PrivateKey(rawRepresentation: Data(contentsOf: url))
        } else {
            key = P256.Signing.PrivateKey()
            try writePrivate(key.rawRepresentation, to: url)
        }
        self.supportFolder = supportFolder
        self.send = send
        self.retryDelay = retryDelay
    }

    /// The real sender: `URLSession` with the timeout of the request.
    public static let urlSession: PushSender = { request in
        ((try await URLSession.shared.data(for: request)).1 as? HTTPURLResponse)?.statusCode ?? 0
    }

    /// The `Topic` of a pane place: 24 bytes of SHA-256 as URL-safe base64, 32 characters (RFC 8030 allows no more).
    public static func topic(for place: PhonePaneRef) -> String {
        Data(SHA256.hash(data: Data("\(place.project.uuidString)/\(place.pane.kind.rawValue)/\(place.pane.index)".utf8)).prefix(24))
            .base64URLEncodedString()
    }

    /// Encrypts a payload as one aes128gcm record for a receiver key and auth secret (RFC 8291).
    public static func encrypt(_ plaintext: Data, p256dh: Data, auth: Data,
                               salt: Data = SymmetricKey(size: .bits128).withUnsafeBytes { Data($0) },
                               senderKey: P256.KeyAgreement.PrivateKey = .init()) throws -> Data {
        precondition(plaintext.count <= 3993, "a push body holds at most 4096 bytes")
        let receiver = try P256.KeyAgreement.PublicKey(x963Representation: p256dh)
        let senderPublic = senderKey.publicKey.x963Representation
        let ikm = try senderKey.sharedSecretFromKeyAgreement(with: receiver).hkdfDerivedSymmetricKey(
            using: SHA256.self, salt: auth, sharedInfo: Data("WebPush: info\0".utf8) + p256dh + senderPublic, outputByteCount: 32)
        func derive(_ info: String, _ count: Int) -> SymmetricKey {
            HKDF<SHA256>.deriveKey(inputKeyMaterial: ikm, salt: salt, info: Data("Content-Encoding: \(info)\0".utf8), outputByteCount: count)
        }
        let nonce = try AES.GCM.Nonce(data: derive("nonce", 12).withUnsafeBytes { Data($0) })
        let sealed = try AES.GCM.seal(plaintext + [2], using: derive("aes128gcm", 16), nonce: nonce)
        // Header: salt, record size 4096, key length, sender key.
        return salt + [0, 0, 0x10, 0, UInt8(senderPublic.count)] + senderPublic + sealed.ciphertext + sealed.tag
    }

    /// The signed VAPID token for the origin of an endpoint, valid for 12 hours.
    public func jwt(endpoint: URL, contact: String, now: Date) throws -> String {
        guard let scheme = endpoint.scheme, let host = endpoint.host() else { throw WebPushError.invalidSubscription }
        struct Claims: Encodable { let aud: String, exp: Int, sub: String }
        let claims = Claims(aud: "\(scheme)://\(host)" + (endpoint.port.map { ":\($0)" } ?? ""),
                            exp: Int(now.timeIntervalSince1970) + 12 * 3600, sub: contact)
        let input = try [JSONEncoder().encode(["typ": "JWT", "alg": "ES256"]), JSONEncoder().encode(claims)]
            .map { $0.base64URLEncodedString() }.joined(separator: ".")
        return input + "." + (try key.signature(for: Data(input.utf8))).rawRepresentation.base64URLEncodedString()
    }

    /// Sends the payload to every subscription; 404 and 410 remove one, 429 and 5xx are tried twice more.
    /// Throws `noContact` before sending anything, or the first failure after trying them all.
    public func send(_ payload: Data, topic: String) async throws {
        let contact = try readContact()
        var failure: WebPushError?
        for subscription in PushSubscriptions.load(in: supportFolder) {
            let request = try request(payload, topic: topic, to: subscription, contact: contact)
            var status = 0
            for attempt in 0..<3 {
                if attempt > 0 { try await Task.sleep(for: retryDelay * attempt) }
                status = (try? await send(request)) ?? 0
                guard status == 0 || status == 429 || status >= 500 else { break }
            }
            switch status {
            case 200..<300: break
            case 404, 410: PushSubscriptions.remove(endpoint: subscription.endpoint, in: supportFolder)
            default: failure = failure ?? .failed(status: status)
            }
        }
        if let failure { throw failure }
    }

    /// The encrypted POST with the headers of RFC 8030 and the VAPID authorization.
    private func request(_ payload: Data, topic: String, to subscription: PushSubscription, contact: String) throws -> URLRequest {
        guard let url = URL(string: subscription.endpoint), let p256dh = Data(base64URL: subscription.keys.p256dh),
              let auth = Data(base64URL: subscription.keys.auth) else { throw WebPushError.invalidSubscription }
        var request = URLRequest(url: url, timeoutInterval: 10)
        request.httpMethod = "POST"
        request.httpBody = try Self.encrypt(payload, p256dh: p256dh, auth: auth)
        for (field, value) in [("TTL", "300"), ("Urgency", "high"), ("Topic", topic), ("Content-Encoding", "aes128gcm"),
                               ("Content-Type", "application/octet-stream"),
                               ("Authorization", "vapid t=\(try jwt(endpoint: url, contact: contact, now: Date())), k=\(publicKey.base64URLEncodedString())")] {
            request.setValue(value, forHTTPHeaderField: field)
        }
        return request
    }

    /// The mailto address in 'push-contact'; missing or empty throws `noContact`.
    private func readContact() throws -> String {
        let text = (try? String(contentsOf: supportFolder.appendingPathComponent("push-contact"), encoding: .utf8))?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !text.isEmpty else { throw WebPushError.noContact }
        return text.hasPrefix("mailto:") ? text : "mailto:" + text
    }
}

/// The subscriptions in 'push-subscriptions.json' in the support folder: at most 10, one per endpoint.
public enum PushSubscriptions {
    /// Push services Maestro will POST to.
    private static let hosts = ["web.push.apple.com", "fcm.googleapis.com"]
    private static let lock = NSLock()

    public static func fileURL(in supportFolder: URL) -> URL {
        supportFolder.appendingPathComponent("push-subscriptions.json")
    }

    /// The stored subscriptions; a missing, empty or broken file gives none.
    public static func load(in supportFolder: URL) -> [PushSubscription] {
        (try? JSONDecoder().decode([PushSubscription].self, from: Data(contentsOf: fileURL(in: supportFolder)))) ?? []
    }

    /// Stores a subscription, replacing one with the same endpoint; throws `invalidSubscription` for a bad or eleventh one.
    public static func add(_ subscription: PushSubscription, in supportFolder: URL) throws {
        guard let url = URL(string: subscription.endpoint), url.scheme == "https", let host = url.host()?.lowercased(),
              hosts.contains(host) || host.hasSuffix(".push.services.mozilla.com"),
              let p256dh = Data(base64URL: subscription.keys.p256dh), (try? P256.KeyAgreement.PublicKey(x963Representation: p256dh)) != nil,
              Data(base64URL: subscription.keys.auth)?.count == 16 else { throw WebPushError.invalidSubscription }
        try lock.withLock {
            let others = load(in: supportFolder).filter { $0.endpoint != subscription.endpoint }
            guard others.count < 10 else { throw WebPushError.invalidSubscription }
            try save(others + [subscription], in: supportFolder)
        }
    }

    /// Removes the subscription with this endpoint.
    public static func remove(endpoint: String, in supportFolder: URL) {
        lock.withLock { try? save(load(in: supportFolder).filter { $0.endpoint != endpoint }, in: supportFolder) }
    }

    private static func save(_ subscriptions: [PushSubscription], in supportFolder: URL) throws {
        try writePrivate(JSONEncoder().encode(subscriptions), to: fileURL(in: supportFolder))
    }
}

/// Writes a file readable by the owner only: a temporary file made with mode 0600, renamed over the target.
private func writePrivate(_ data: Data, to url: URL) throws {
    let folder = url.deletingLastPathComponent()
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let temp = folder.appendingPathComponent(".\(url.lastPathComponent).\(UUID().uuidString)")
    let descriptor = open(temp.path, O_WRONLY | O_CREAT | O_EXCL, 0o600)
    guard descriptor >= 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
    do {
        let handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        try handle.write(contentsOf: data)
        try handle.close()
        guard rename(temp.path, url.path) == 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
    } catch {
        unlink(temp.path)
        throw error
    }
}

extension Data {
    /// Decodes URL-safe base64 with or without padding.
    init?(base64URL text: String) {
        let plain = text.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        self.init(base64Encoded: plain + String(repeating: "=", count: (4 - plain.count % 4) % 4))
    }

    /// URL-safe base64 without padding.
    func base64URLEncodedString() -> String {
        base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
