import Foundation
import ImageIO
#if os(macOS)
import AppKit
#else
import UIKit
#endif
import UniformTypeIdentifiers

/// The data file and contact photos in the App Group container, shared with the widgets.
nonisolated enum Storage {
    /// group.<prefix>.birthdays, from the Info.plist (see Config/Config.xcconfig).
    static let appGroup = Bundle.main.object(forInfoDictionaryKey: "AppGroupID") as? String ?? ""

    #if DEBUG
    /// `-demoFolder <path>` (debug builds): the data in that folder instead of the App Group, for
    /// screenshots with demo data on a Mac that has real data. Reminders are then left alone,
    /// because the ones scheduled belong to the real data.
    static let demoFolder = UserDefaults.standard.string(forKey: "demoFolder")
        .map { URL(filePath: $0, directoryHint: .isDirectory) }
    #endif

    static var folder: URL {
        #if DEBUG
        if let demoFolder {
            try? FileManager.default.createDirectory(at: demoFolder, withIntermediateDirectories: true)
            return demoFolder
        }
        #endif
        let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)
            ?? URL.applicationSupportDirectory  // unsigned simulator builds have no App Group
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static var dataURL: URL { folder.appending(path: "birthdays.json") }

    static var photosFolder: URL {
        let url = folder.appending(path: "Photos", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static func load() -> AppData { loadIfReadable() ?? AppData() }

    /// nil if the file exists but can't be read right now, e.g. before the first unlock after a
    /// restart. No file yet is an empty list.
    static func loadIfReadable() -> AppData? {
        guard FileManager.default.fileExists(atPath: dataURL.path(percentEncoded: false)) else { return AppData() }
        guard let raw = try? Data(contentsOf: dataURL) else { return nil }
        if let data = try? decoder.decode(AppData.self, from: raw) { return data }
        // The next save would overwrite it with an empty list, so keep a copy to recover from,
        // named by its content so loading it again (widgets, every launch) doesn't pile up copies.
        try? FileManager.default.copyItem(at: dataURL, to: folder.appending(path: "birthdays-unreadable-\(stableHash(raw)).json"))
        return AppData()
    }

    static func save(_ data: AppData) throws {
        try encoder.encode(data).write(to: dataURL, options: .atomic)
    }

    // MARK: Photos

    static func photoURL(_ id: UUID) -> URL { photosFolder.appending(path: "\(id.uuidString).jpg") }

    /// Stores a contact photo as a small JPEG. Returns whether there is a photo now.
    @discardableResult
    static func savePhoto(_ data: Data?, for id: UUID) -> Bool {
        guard let data, let jpeg = thumbnail(data, maxPixels: 300) else {
            removePhoto(id)
            return false
        }
        return (try? jpeg.write(to: photoURL(id), options: .atomic)) != nil
    }

    static func removePhoto(_ id: UUID) {
        try? FileManager.default.removeItem(at: photoURL(id))
    }

    static func photo(_ id: UUID) -> PlatformImage? {
        PlatformImage(contentsOfFile: photoURL(id).path(percentEncoded: false))
    }

    private static func thumbnail(_ data: Data, maxPixels: Int) -> Data? {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels,
        ]
        guard let img = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else { return nil }
        let out = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(out, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(dest, img, [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
        return CGImageDestinationFinalize(dest) ? out as Data : nil
    }

    /// ISO 8601 with milliseconds, like the timestamps in iCloud, so comparing a change time
    /// that went through this file with one from iCloud doesn't lose the fraction.
    private static let precise = Date.ISO8601FormatStyle(includingFractionalSeconds: true)

    private static var encoder: JSONEncoder {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        e.dateEncodingStrategy = .custom { date, encoder in
            var c = encoder.singleValueContainer()
            try c.encode(precise.format(date))
        }
        return e
    }

    /// Reads both, with milliseconds and the whole seconds older versions wrote. The dates are
    /// only change times, so one that can't be read counts as long ago rather than making the
    /// whole file unreadable.
    private static var decoder: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .custom { decoder in
            let text = try decoder.singleValueContainer().decode(String.self)
            return (try? precise.parse(text)) ?? (try? Date.ISO8601FormatStyle().parse(text)) ?? .distantPast
        }
        return d
    }
}

/// Links into the app. Widgets send `solabirthdays://list` (the main list); notifications open a
/// birthday, `solabirthdays://birthday/<id>`, which older widget timelines may still send too.
nonisolated enum DeepLink {
    static let scheme = "solabirthdays"

    /// Where a link leads.
    enum Target: Equatable {
        case birthday(UUID)
        /// The main list: nothing open, search cleared, scrolled to the top.
        case list
    }

    static let listURL = URL(string: "\(scheme)://list")!

    static func url(_ id: UUID) -> URL { URL(string: "\(scheme)://birthday/\(id.uuidString)")! }

    /// nil for links that aren't the app's; a birthday link with a broken id opens the list.
    static func target(from url: URL) -> Target? {
        guard url.scheme == scheme else { return nil }
        switch url.host() {
        case "list": return .list
        case "birthday": return UUID(uuidString: url.lastPathComponent).map(Target.birthday) ?? .list
        default: return nil
        }
    }
}
