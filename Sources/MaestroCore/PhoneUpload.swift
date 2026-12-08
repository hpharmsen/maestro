import Foundation

/// A file the phone sends for a Claude pane, stored in `uploads/` of the support folder under a dated, safe name.
public enum PhoneUpload {
    private static let keepFor: TimeInterval = 7 * 86_400
    private static let stamp: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return formatter
    }()

    /// `<yyyyMMdd-HHmmss>-<name>`: the last path component with everything outside ASCII letters, digits, `.`, `-`
    /// and `_` replaced by `-`, at most 80 characters, and `bestand` when nothing is left.
    public static func fileName(for original: String, now: Date) -> String {
        let last = original.split(separator: "/").last ?? ""
        let safe = String(last.map { $0.isASCII && ($0.isLetter || $0.isNumber || "._-".contains($0)) ? $0 : "-" }.prefix(80))
        return "\(stamp.string(from: now))-\(safe.isEmpty ? "bestand" : safe)"
    }

    /// Writes the file in the folder, making it when missing, and removes files older than 7 days. Returns the URL.
    public static func store(_ data: Data, name original: String, in folder: URL, now: Date = Date()) throws -> URL {
        let files = FileManager.default
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(fileName(for: original, now: now))
        try data.write(to: url, options: .atomic)
        let cutoff = now.addingTimeInterval(-keepFor)
        // A file that cannot be read or removed is harmless and gets another try at the next upload.
        for file in (try? files.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey])) ?? [] {
            guard let values = try? file.resourceValues(forKeys: [.isRegularFileKey, .contentModificationDateKey]),
                  values.isRegularFile == true, let modified = values.contentModificationDate, modified < cutoff else { continue }
            try? files.removeItem(at: file)
        }
        return url
    }
}
