import Foundation
import Testing
@testable import MaestroCore

private let tsHost = "voorbeeld.tailabc.ts.net", login = "alex@example.com"

/// Runs the guard with a valid JSON POST from the phone, overridable per field.
private func check(
    method: String = "POST", path: String = "/api/send", host: String? = tsHost, origin: String? = nil,
    contentType: String? = "application/json", bodyLength: Int = 20,
    login sent: String? = login, expected: String? = login, testRun: Bool = false
) -> PhoneRequestGuard.Verdict {
    PhoneRequestGuard.check(
        method: method, path: path, host: host, origin: origin, contentType: contentType, bodyLength: bodyLength,
        login: sent, expectedLogin: expected, port: 7766, testRun: testRun)
}

@Test func jsonPostToTailnetHostWithOwnLoginIsAllowed() {
    #expect(check() == .allow)
}

@Test func foreignOrMissingHostIsForbidden() {
    #expect(check(host: "evil.example") == .forbidden)
    #expect(check(host: "ts.net.evil.example") == .forbidden)
    #expect(check(host: nil) == .forbidden)
}

@Test func tailnetHostIsCaseInsensitive() {
    #expect(check(host: "Voorbeeld.TailABC.TS.NET") == .allow)
}

@Test func loopbackHostIsForbiddenOutsideTestRunAndAllowedInTestRun() {
    #expect(check(host: "127.0.0.1:7766") == .forbidden)
    #expect(check(host: "127.0.0.1:7766", testRun: true) == .allow)
}

@Test func loopbackHostWithOtherPortIsForbiddenInTestRun() {
    #expect(check(host: "127.0.0.1:8080", testRun: true) == .forbidden)
    #expect(check(host: "localhost:7766", testRun: true) == .forbidden)
}

@Test func foreignOriginIsForbiddenAndOwnOrNoOriginIsAllowed() {
    #expect(check(origin: "https://evil.example") == .forbidden)
    #expect(check(origin: "http://\(tsHost)") == .forbidden)
    #expect(check(origin: "https://\(tsHost)") == .allow)
    #expect(check(origin: nil) == .allow)
}

@Test func ownLoopbackOriginIsAllowedInTestRun() {
    #expect(check(host: "127.0.0.1:7766", origin: "http://127.0.0.1:7766", testRun: true) == .allow)
    #expect(check(host: "127.0.0.1:7766", origin: "https://evil.example", testRun: true) == .forbidden)
}

@Test func postWithOtherMediaTypeIsUnsupported() {
    #expect(check(contentType: "text/plain") == .unsupportedMediaType)
    #expect(check(contentType: "text/plain; x=application/json") == .unsupportedMediaType)
    #expect(check(contentType: "application/jsonx") == .unsupportedMediaType)
    #expect(check(contentType: nil) == .unsupportedMediaType)
    #expect(check(contentType: "") == .unsupportedMediaType)
}

@Test func jsonMediaTypeWithParametersIsAllowed() {
    #expect(check(contentType: "application/json; charset=utf-8") == .allow)
    #expect(check(contentType: " Application/JSON ;charset=utf-8") == .allow)
}

@Test func bodyOver64KilobytesIsTooLarge() {
    #expect(check(bodyLength: 65 * 1024) == .payloadTooLarge)
    #expect(check(bodyLength: 64 * 1024 + 1) == .payloadTooLarge)
    #expect(check(bodyLength: 64 * 1024) == .allow)
}

@Test func uploadTakesOctetStreamUpTo20Megabytes() {
    #expect(check(path: "/api/upload", contentType: "application/octet-stream", bodyLength: 5 * 1024 * 1024) == .allow)
    #expect(check(path: "/api/upload", contentType: "application/octet-stream", bodyLength: 25 * 1024 * 1024) == .payloadTooLarge)
    #expect(check(path: "/api/upload", contentType: "application/json", bodyLength: 20) == .unsupportedMediaType)
}

@Test func jsonRouteKeepsThe64KilobyteLimit() {
    #expect(check(bodyLength: 5 * 1024 * 1024) == .payloadTooLarge)
}

@Test func bodyLimitIs20MegabytesForUploadPostOnly() {
    #expect(PhoneRequestGuard.bodyLimit(method: "POST", path: "/api/upload") == 20 * 1024 * 1024)
    #expect(PhoneRequestGuard.bodyLimit(method: "GET", path: "/api/upload") == 64 * 1024)
    #expect(PhoneRequestGuard.bodyLimit(method: "POST", path: "/api/send") == 64 * 1024)
}

@Test func getWithoutContentTypeIsAllowed() {
    #expect(check(method: "GET", contentType: nil, bodyLength: 0) == .allow)
}

@Test func otherMethodWithoutJsonIsUnsupported() {
    #expect(check(method: "PUT", contentType: "text/plain") == .unsupportedMediaType)
}

@Test func outsideTestRunMissingWrongOrUnknownLoginIsForbidden() {
    #expect(check(login: nil) == .forbidden)
    #expect(check(login: "sam@example.com") == .forbidden)
    #expect(check(login: "") == .forbidden)
    #expect(check(expected: nil) == .forbidden)
    #expect(check(login: nil, expected: nil) == .forbidden)
}

@Test func inTestRunMissingLoginIsAllowed() {
    #expect(check(host: "127.0.0.1:7766", login: nil, expected: nil, testRun: true) == .allow)
}

@Test func verdictCarriesHttpStatus() {
    #expect(PhoneRequestGuard.Verdict.forbidden.rawValue == 403)
    #expect(PhoneRequestGuard.Verdict.payloadTooLarge.rawValue == 413)
    #expect(PhoneRequestGuard.Verdict.unsupportedMediaType.rawValue == 415)
}

// MARK: own login from tailscale status

private let statusJSON = """
    {"Version": "1.90.0", "Self": {"ID": "nX1", "HostName": "voorbeeld", "UserID": 4242},
     "User": {"4242": {"ID": 4242, "LoginName": "alex@example.com", "DisplayName": "Alex"},
              "77": {"ID": 77, "LoginName": "sam@example.com"}}}
    """

@Test func ownLoginIsTheLoginNameOfTheSelfUser() {
    #expect(PhoneRequestGuard.ownLogin(fromStatus: Data(statusJSON.utf8)) == "alex@example.com")
}

@Test func brokenStatusOrMissingUserGivesNoLogin() {
    #expect(PhoneRequestGuard.ownLogin(fromStatus: Data("not json".utf8)) == nil)
    #expect(PhoneRequestGuard.ownLogin(fromStatus: Data()) == nil)
    let noUser = #"{"Self": {"UserID": 4242}, "User": {"77": {"LoginName": "sam@example.com"}}}"#
    #expect(PhoneRequestGuard.ownLogin(fromStatus: Data(noUser.utf8)) == nil)
    #expect(PhoneRequestGuard.ownLogin(fromStatus: Data(#"{"Self": {"UserID": 4242}}"#.utf8)) == nil)
    #expect(PhoneRequestGuard.ownLogin(fromStatus: Data(#"{"User": {}}"#.utf8)) == nil)
    let empty = #"{"Self": {"UserID": 1}, "User": {"1": {"LoginName": ""}}}"#
    #expect(PhoneRequestGuard.ownLogin(fromStatus: Data(empty.utf8)) == nil)
}

// MARK: saving a file

@Test func saveTakesJsonUpTo2Megabytes() {
    let save = "/api/file/save"
    #expect(check(path: save, bodyLength: 1536 * 1024) == .allow)
    #expect(check(path: save, bodyLength: 2560 * 1024) == .payloadTooLarge)
    #expect(check(path: save, contentType: "application/octet-stream", bodyLength: 20) == .unsupportedMediaType)
    #expect(check(bodyLength: 100 * 1024) == .payloadTooLarge)
    #expect(check(path: "/api/upload", contentType: "application/octet-stream", bodyLength: 5 * 1024 * 1024) == .allow)
    #expect(PhoneRequestGuard.bodyLimit(method: "POST", path: save) == 2 * 1024 * 1024)
    #expect(PhoneRequestGuard.bodyLimit(method: "GET", path: save) == 64 * 1024)
}
