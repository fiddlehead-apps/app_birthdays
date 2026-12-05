import Foundation

/// The versions of the Lock Screen line above the clock, in the order `ViewThatFits` tries them:
/// the first one that fits is shown. Plain values, no formatting, so `tools/check_inline_line.sh`
/// can check them without a device.
///
/// On a day with birthdays, today's people come first, by name; the upcoming birthdays
/// (days 1–7) only appear as a count, and only next to all of today's names or next to the bare
/// count of today's people. Without birthdays today, the line names the next person, as before.
nonisolated enum InlineLine {
    /// At most this many names are shown; with more people, the rest become "+N".
    static let maxNames = 3
    /// `InlineView` has this many fixed `ViewThatFits` slots; `versions` never returns more.
    static let maxVersions = 6

    struct Version: Equatable {
        /// After the party popper: "Anna, Ben", "Anna +1" or "2".
        var today: String?
        /// After the cake.
        var soon: Soon?
    }

    enum Soon: Equatable {
        /// "Ben in 3", "Ben in 3; +2"
        case nameIn(String, days: Int, more: Int)
        /// "Ben", "Ben +2"
        case name(String, more: Int)
        /// "3"
        case count(Int)
    }

    /// - Parameters:
    ///   - today: the short names of everyone whose birthday is today, in list order (all of
    ///     them, not just the first few).
    ///   - next: the next person after today within 7 days, and in how many days.
    ///   - soonCount: everyone in days 1–7.
    static func versions(today: [String], next: (name: String, days: Int)?, soonCount: Int) -> [Version] {
        var result: [Version] = []
        if today.isEmpty {
            guard let next, soonCount > 0 else { return [] }
            result = [Version(soon: .nameIn(next.name, days: next.days, more: soonCount - 1)),
                      Version(soon: .name(next.name, more: soonCount - 1)),
                      Version(soon: .count(soonCount))]
        } else {
            let soon = soonCount > 0 ? Soon.count(soonCount) : nil
            if today.count <= maxNames {
                let all = today.joined(separator: ", ")
                if let soon { result.append(Version(today: all, soon: soon)) }
                result.append(Version(today: all))
            }
            for k in stride(from: min(today.count - 1, maxNames), through: 1, by: -1) {
                result.append(Version(today: "\(today.prefix(k).joined(separator: ", ")) +\(today.count - k)"))
            }
            if let soon { result.append(Version(today: "\(today.count)", soon: soon)) }
            result.append(Version(today: "\(today.count)"))
        }
        return result
    }
}
