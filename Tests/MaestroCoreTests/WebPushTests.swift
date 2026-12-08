import CryptoKit
import Foundation
import os
import Testing
@testable import MaestroCore

/// Answers each push request with the next status of a list and remembers the requests.
private final class SendStub: Sendable {
    private let state: OSAllocatedUnfairLock<(statuses: [Int], requests: [URLRequest])>

    init(_ statuses: [Int]) { state = OSAllocatedUnfairLock(initialState: (statuses, [])) }

    var requests: [URLRequest] { state.withLock { $0.requests } }

    /// The `PushSender`; after the list it answers 201.
    @Sendable func send(_ request: URLRequest) async throws -> Int {
        state.withLock { state in
            state.requests.append(request)
            return state.statuses.isEmpty ? 201 : state.statuses.removeFirst()
        }
    }
}

private let appleEndpoint = "https://web.push.apple.com/QGuQyavXutnMH3a0Avu8kVaTQBzkRJGZpIb8NUvQhbZy"

/// A subscription with the receiver keys of RFC 8291 section 5.
private func subscription(_ endpoint: String = appleEndpoint) -> PushSubscription {
    PushSubscription(endpoint: endpoint, keys: .init(
        p256dh: "BCVxsr7N_eNgVRqvHtD0zTZsEc6-VV-JvLexhqUzORcxaOzi6-AYWXvTBHm4bjyPjs7Vd8pZGH6SRpkNtoIAiw4",
        auth: "BTBZMqHH6r4Tts7J_aSIgg"))
}

/// A support folder with a contact address.
private func supportFolder(contact: String? = "mailto:dirigent@voorbeeld.nl") throws -> URL {
    let folder = try makeTempDir()
    if let contact { try Data(contact.utf8).write(to: folder.appendingPathComponent("push-contact")) }
    return folder
}

private func mode(_ url: URL) throws -> Int {
    try #require(FileManager.default.attributesOfItem(atPath: url.path)[.posixPermissions] as? Int)
}

private func b64(_ text: String) throws -> Data { try #require(Data(base64URL: text)) }

// MARK: - Encryption

@Test func encryptionGivesTheBodyOfRFC8291() throws {
    let sender = try P256.KeyAgreement.PrivateKey(rawRepresentation: b64("yfWPiYE-n46HLnH0KqZOF1fJJU3MYrct3AELtAQ-oRw"))
    let body = try WebPush.encrypt(Data("When I grow up, I want to be a watermelon".utf8),
                                   p256dh: b64(subscription().keys.p256dh), auth: b64(subscription().keys.auth),
                                   salt: b64("DGv6ra1nlYgDCS1FRnbzlw"), senderKey: sender)
    let expected = "DGv6ra1nlYgDCS1FRnbzlwAAEABBBP4z9KsN6nGRTbVYI_c7VJSPQTBtkgcy27ml"
        + "mlMoZIIgDll6e3vCYLocInmYWAmS6TlzAC8wEqKK6PBru3jl7A_yl95bQpu6cVPT"
        + "pK4Mqgkf1CXztLVBSt2Ks3oZwbuwXPXLWyouBWLVWGNWQexSgSxsj_Qulcy4a-fN"
    #expect(body == (try b64(expected)))
    // The RFC header says 145, but its body is 144 bytes: header 86, payload and delimiter 42, tag 16.
    #expect(body.count == 144)
}

@Test func encryptionWithABrokenKeyThrows() throws {
    #expect(throws: (any Error).self) {
        try WebPush.encrypt(Data("x".utf8), p256dh: Data(repeating: 4, count: 65), auth: Data(count: 16))
    }
}

// MARK: - Topic

@Test func topicIs32URLSafeCharactersAndStable() {
    let project = UUID()
    let topic = WebPush.topic(for: PhonePaneRef(project: project, pane: PaneRef(kind: .claude, index: 2)))
    #expect(topic.count == 32)
    #expect(topic.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") })
    #expect(topic == WebPush.topic(for: PhonePaneRef(project: project, pane: PaneRef(kind: .claude, index: 2))))
    #expect(topic != WebPush.topic(for: PhonePaneRef(project: project, pane: PaneRef(kind: .claude, index: 1))))
    #expect(topic != WebPush.topic(for: PhonePaneRef(project: project, pane: PaneRef(kind: .shell, index: 2))))
    #expect(topic != WebPush.topic(for: PhonePaneRef(project: UUID(), pane: PaneRef(kind: .claude, index: 2))))
}

// MARK: - Key

@Test func keyIsMadeOnceWithMode0600() throws {
    let folder = try makeTempDir().appendingPathComponent("support")
    let first = try WebPush(supportFolder: folder, send: SendStub([]).send)
    let second = try WebPush(supportFolder: folder, send: SendStub([]).send)
    #expect(first.publicKey == second.publicKey)
    #expect(first.publicKey.count == 65)
    #expect(try mode(folder.appendingPathComponent("vapid.key")) == 0o600)
}

@Test func brokenKeyFileThrowsInsteadOfMakingANewKey() throws {
    let folder = try makeTempDir()
    try Data("kapot".utf8).write(to: folder.appendingPathComponent("vapid.key"))
    #expect(throws: (any Error).self) { try WebPush(supportFolder: folder, send: SendStub([]).send) }
}

// MARK: - JWT

@Test func jwtHasTheOriginExpiryAndAValidSignature() throws {
    let push = try WebPush(supportFolder: try supportFolder(), send: SendStub([]).send)
    let now = Date()
    let token = try push.jwt(endpoint: try #require(URL(string: appleEndpoint)), contact: "mailto:dirigent@voorbeeld.nl", now: now)
    let parts = token.split(separator: ".").map(String.init)
    #expect(parts.count == 3)
    let header = try #require(try JSONSerialization.jsonObject(with: b64(parts[0])) as? [String: String])
    #expect(header == ["typ": "JWT", "alg": "ES256"])
    let claims = try #require(try JSONSerialization.jsonObject(with: b64(parts[1])) as? [String: Any])
    #expect(claims["aud"] as? String == "https://web.push.apple.com")
    #expect(claims["sub"] as? String == "mailto:dirigent@voorbeeld.nl")
    let exp = try #require(claims["exp"] as? Int)
    #expect(exp > Int(now.timeIntervalSince1970) && exp < Int(now.timeIntervalSince1970) + 24 * 3600)
    let signature = try b64(parts[2])
    #expect(signature.count == 64)
    let key = try P256.Signing.PublicKey(x963Representation: push.publicKey)
    #expect(key.isValidSignature(try P256.Signing.ECDSASignature(rawRepresentation: signature),
                                 for: Data("\(parts[0]).\(parts[1])".utf8)))
}

@Test func jwtAudienceKeepsAPort() throws {
    let push = try WebPush(supportFolder: try supportFolder(), send: SendStub([]).send)
    let token = try push.jwt(endpoint: try #require(URL(string: "https://fcm.googleapis.com:8443/wp/abc")), contact: "mailto:a@b.nl", now: Date())
    let claims = try #require(try JSONSerialization.jsonObject(with: b64(String(token.split(separator: ".")[1]))) as? [String: Any])
    #expect(claims["aud"] as? String == "https://fcm.googleapis.com:8443")
}

// MARK: - Sending

@Test func sendBuildsTheRequestWithTheHeaders() async throws {
    let folder = try supportFolder()
    try PushSubscriptions.add(subscription(), in: folder)
    let stub = SendStub([])
    let push = try WebPush(supportFolder: folder, send: stub.send, retryDelay: .zero)
    let place = PhonePaneRef(project: UUID(), pane: PaneRef(kind: .claude, index: 0))
    try await push.send(Data("{\"project\":\"Voorbeeld\"}".utf8), topic: WebPush.topic(for: place))
    let request = try #require(stub.requests.first)
    #expect(stub.requests.count == 1)
    #expect(request.url?.absoluteString == appleEndpoint)
    #expect(request.httpMethod == "POST")
    #expect(request.timeoutInterval == 10)
    #expect(request.value(forHTTPHeaderField: "TTL") == "300")
    #expect(request.value(forHTTPHeaderField: "Urgency") == "high")
    #expect(request.value(forHTTPHeaderField: "Topic") == WebPush.topic(for: place))
    #expect(request.value(forHTTPHeaderField: "Content-Encoding") == "aes128gcm")
    let authorization = try #require(request.value(forHTTPHeaderField: "Authorization"))
    #expect(authorization.hasPrefix("vapid t="))
    #expect(authorization.hasSuffix(", k=\(push.publicKey.base64URLEncodedString())"))
    // Header of 86 bytes, the payload, the delimiter and the tag of 16 bytes.
    #expect(request.httpBody?.count == 86 + 23 + 1 + 16)
}

@Test(arguments: [nil, "", "  \n"])
func sendWithoutContactSendsNothing(contact: String?) async throws {
    let folder = try supportFolder(contact: contact)
    try PushSubscriptions.add(subscription(), in: folder)
    let stub = SendStub([])
    let push = try WebPush(supportFolder: folder, send: stub.send, retryDelay: .zero)
    await #expect(throws: WebPushError.noContact) { try await push.send(Data("x".utf8), topic: "t") }
    #expect(stub.requests.isEmpty)
}

@Test func contactWithoutMailtoGetsIt() async throws {
    let folder = try supportFolder(contact: "dirigent@voorbeeld.nl\n")
    try PushSubscriptions.add(subscription(), in: folder)
    let stub = SendStub([])
    try await WebPush(supportFolder: folder, send: stub.send, retryDelay: .zero).send(Data("x".utf8), topic: "t")
    let token = try #require(stub.requests.first?.value(forHTTPHeaderField: "Authorization")?.dropFirst(8).split(separator: ",").first)
    let claims = try #require(try JSONSerialization.jsonObject(with: b64(String(token.split(separator: ".")[1]))) as? [String: Any])
    #expect(claims["sub"] as? String == "mailto:dirigent@voorbeeld.nl")
}

@Test(arguments: [404, 410])
func goneSubscriptionIsRemoved(status: Int) async throws {
    let folder = try supportFolder()
    let other = subscription("https://fcm.googleapis.com/fcm/send/abc")
    try PushSubscriptions.add(subscription(), in: folder)
    try PushSubscriptions.add(other, in: folder)
    let stub = SendStub([status])
    try await WebPush(supportFolder: folder, send: stub.send, retryDelay: .zero).send(Data("x".utf8), topic: "t")
    #expect(stub.requests.count == 2)
    #expect(PushSubscriptions.load(in: folder) == [other])
}

@Test(arguments: [503, 429])
func busyPushServiceIsTriedTwiceMoreThenFails(status: Int) async throws {
    let folder = try supportFolder()
    try PushSubscriptions.add(subscription(), in: folder)
    let stub = SendStub([status, status, status])
    let push = try WebPush(supportFolder: folder, send: stub.send, retryDelay: .zero)
    await #expect(throws: WebPushError.failed(status: status)) { try await push.send(Data("x".utf8), topic: "t") }
    #expect(stub.requests.count == 3)
    #expect(PushSubscriptions.load(in: folder) == [subscription()])
}

@Test func retrySucceedsOnTheSecondTry() async throws {
    let folder = try supportFolder()
    try PushSubscriptions.add(subscription(), in: folder)
    let stub = SendStub([503, 201])
    try await WebPush(supportFolder: folder, send: stub.send, retryDelay: .zero).send(Data("x".utf8), topic: "t")
    #expect(stub.requests.count == 2)
}

@Test func otherErrorIsNotRetried() async throws {
    let folder = try supportFolder()
    try PushSubscriptions.add(subscription(), in: folder)
    let stub = SendStub([403])
    let push = try WebPush(supportFolder: folder, send: stub.send, retryDelay: .zero)
    await #expect(throws: WebPushError.failed(status: 403)) { try await push.send(Data("x".utf8), topic: "t") }
    #expect(stub.requests.count == 1)
}

@Test func sendWithoutSubscriptionsSendsNothing() async throws {
    let stub = SendStub([])
    try await WebPush(supportFolder: try supportFolder(), send: stub.send, retryDelay: .zero).send(Data("x".utf8), topic: "t")
    #expect(stub.requests.isEmpty)
}

// MARK: - Subscriptions

@Test func subscriptionDecodesFromTheBrowserJSON() throws {
    let json = #"{"endpoint":"\#(appleEndpoint)","expirationTime":null,"keys":{"p256dh":"\#(subscription().keys.p256dh)","auth":"BTBZMqHH6r4Tts7J_aSIgg"}}"#
    #expect(try JSONDecoder().decode(PushSubscription.self, from: Data(json.utf8)) == subscription())
}

@Test(arguments: [
    "https://web.push.apple.com/abc", "https://fcm.googleapis.com/fcm/send/abc",
    "https://updates.push.services.mozilla.com/wpush/v2/abc",
])
func knownPushServiceIsAccepted(endpoint: String) throws {
    let folder = try makeTempDir()
    try PushSubscriptions.add(subscription(endpoint), in: folder)
    #expect(PushSubscriptions.load(in: folder) == [subscription(endpoint)])
    #expect(try mode(folder.appendingPathComponent("push-subscriptions.json")) == 0o600)
}

@Test(arguments: [
    "http://web.push.apple.com/abc", "https://push.voorbeeld.nl/abc", "https://web.push.apple.com.voorbeeld.nl/abc",
    "https://push.services.mozilla.com.voorbeeld.nl/abc", "https://evilpush.services.mozilla.com/abc",
    "ftp://fcm.googleapis.com/abc", "", "geen url",
])
func unknownEndpointIsRefused(endpoint: String) throws {
    let folder = try makeTempDir()
    #expect(throws: WebPushError.invalidSubscription) { try PushSubscriptions.add(subscription(endpoint), in: folder) }
    #expect(PushSubscriptions.load(in: folder).isEmpty)
}

@Test func subscriptionWithBrokenKeysIsRefused() throws {
    let folder = try makeTempDir()
    let badKey = PushSubscription(endpoint: appleEndpoint, keys: .init(p256dh: "AAAA", auth: subscription().keys.auth))
    let badAuth = PushSubscription(endpoint: appleEndpoint, keys: .init(p256dh: subscription().keys.p256dh, auth: "AAAA"))
    #expect(throws: WebPushError.invalidSubscription) { try PushSubscriptions.add(badKey, in: folder) }
    #expect(throws: WebPushError.invalidSubscription) { try PushSubscriptions.add(badAuth, in: folder) }
}

@Test func eleventhSubscriptionIsRefused() throws {
    let folder = try makeTempDir()
    for index in 0..<10 { try PushSubscriptions.add(subscription("https://web.push.apple.com/\(index)"), in: folder) }
    #expect(throws: WebPushError.invalidSubscription) {
        try PushSubscriptions.add(subscription("https://web.push.apple.com/10"), in: folder)
    }
    #expect(PushSubscriptions.load(in: folder).count == 10)
    // Replacing one of the ten still works.
    try PushSubscriptions.add(subscription("https://web.push.apple.com/3"), in: folder)
    #expect(PushSubscriptions.load(in: folder).count == 10)
}

@Test func sameEndpointReplacesTheOld() throws {
    let folder = try makeTempDir()
    try PushSubscriptions.add(PushSubscription(endpoint: appleEndpoint, keys: .init(p256dh: subscription().keys.p256dh, auth: "AAAAAAAAAAAAAAAAAAAAAA")), in: folder)
    try PushSubscriptions.add(subscription(), in: folder)
    #expect(PushSubscriptions.load(in: folder) == [subscription()])
}

@Test func removeDropsOnlyThatEndpoint() throws {
    let folder = try makeTempDir()
    let other = subscription("https://fcm.googleapis.com/fcm/send/abc")
    try PushSubscriptions.add(subscription(), in: folder)
    try PushSubscriptions.add(other, in: folder)
    PushSubscriptions.remove(endpoint: appleEndpoint, in: folder)
    #expect(PushSubscriptions.load(in: folder) == [other])
    #expect(try mode(folder.appendingPathComponent("push-subscriptions.json")) == 0o600)
}

@Test(arguments: ["", "kapot", "{}", "[{\"endpoint\":1}]"])
func emptyOrBrokenFileGivesNoSubscriptions(text: String) throws {
    let folder = try makeTempDir()
    try Data(text.utf8).write(to: folder.appendingPathComponent("push-subscriptions.json"))
    #expect(PushSubscriptions.load(in: folder).isEmpty)
}

@Test func missingFileGivesNoSubscriptions() throws {
    #expect(PushSubscriptions.load(in: try makeTempDir().appendingPathComponent("nergens")).isEmpty)
}
