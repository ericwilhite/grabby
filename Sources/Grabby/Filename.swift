import Foundation

enum Filename {
    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        return f
    }()

    /// Sortable timestamped name, e.g. `2026-08-20_08-11-32.png`.
    /// Same-second collisions get `_2`, `_3`, … which still sort after the original.
    static func next(in directory: URL, prefix: String = "", date: Date = Date(), ext: String = "png") -> URL {
        let base = prefix + formatter.string(from: date)
        var url = directory.appendingPathComponent(base).appendingPathExtension(ext)
        var n = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = directory.appendingPathComponent("\(base)_\(n)").appendingPathExtension(ext)
            n += 1
        }
        return url
    }
}
