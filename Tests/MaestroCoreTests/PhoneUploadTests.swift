import Foundation
import Testing
@testable import MaestroCore

private let noon = Date(timeIntervalSince1970: 1_765_195_200)  // 2025-12-08 12:00:00 UTC

private func stamp(_ date: Date = noon) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "yyyyMMdd-HHmmss"
    return formatter.string(from: date)
}

/// Runs the test in a fresh folder that is removed afterwards.
private func withFolder(_ body: (URL) throws -> Void) throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("maestro-upload-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: folder) }
    try body(folder)
}

@Test func fileNameHasDatePrefixAndSanitizedName() {
    #expect(PhoneUpload.fileName(for: "IMG 1 (2).jpg", now: noon) == "\(stamp())-IMG-1--2-.jpg")
    #expect(PhoneUpload.fileName(for: "foto_2024-01.png", now: noon) == "\(stamp())-foto_2024-01.png")
    #expect(PhoneUpload.fileName(for: "héllo.png", now: noon) == "\(stamp())-h-llo.png")
}

@Test func fileNameKeepsOnlyTheLastPathComponent() {
    #expect(PhoneUpload.fileName(for: "/a/b/IMG 1.jpg", now: noon) == "\(stamp())-IMG-1.jpg")
    #expect(PhoneUpload.fileName(for: "a/b/c.png", now: noon) == "\(stamp())-c.png")
}

@Test func emptyNameBecomesBestand() {
    #expect(PhoneUpload.fileName(for: "", now: noon) == "\(stamp())-bestand")
}

@Test func fileNameIsCutAt80Characters() {
    let long = String(repeating: "x", count: 90)
    #expect(PhoneUpload.fileName(for: long, now: noon) == "\(stamp())-" + String(repeating: "x", count: 80))
}

@Test func storeWritesTheBytesUnderTheName() throws {
    try withFolder { folder in
        let url = try PhoneUpload.store(Data([1, 2, 3]), name: "foto.png", in: folder, now: noon)
        #expect(url.lastPathComponent == "\(stamp())-foto.png")
        #expect(url.deletingLastPathComponent().path == folder.path)
        #expect(try Data(contentsOf: url) == Data([1, 2, 3]))
    }
}

@Test func storePrunesFilesOlderThanSevenDays() throws {
    try withFolder { folder in
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let day: TimeInterval = 86_400
        let old = folder.appendingPathComponent("old.png"), recent = folder.appendingPathComponent("recent.png")
        for (url, age) in [(old, 8.0), (recent, 6.0)] {
            try Data([0]).write(to: url)
            try FileManager.default.setAttributes([.modificationDate: noon.addingTimeInterval(-age * day)], ofItemAtPath: url.path)
        }
        _ = try PhoneUpload.store(Data([0]), name: "new.png", in: folder, now: noon)
        #expect(!FileManager.default.fileExists(atPath: old.path))
        #expect(FileManager.default.fileExists(atPath: recent.path))
    }
}
