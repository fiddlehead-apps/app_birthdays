import Foundation
import WidgetKit

struct BirthdayEntry: TimelineEntry {
    let date: Date
    /// Visible birthdays by next date, as seen from `date`; the first 12.
    let items: [Upcoming]
    /// Everyone whose birthday is on `date`, from the full list: `items` stops at 12.
    let today: [Upcoming]
    /// The next birthday after `date` within 7 days, if any.
    let nextSoon: Upcoming?
    /// How many birthdays fall in the next 7 days, not counting today, from the full list.
    let soonCount: Int
    /// How many people share the date of the first birthday, from the full list.
    let firstGroupCount: Int
    /// Why `items` is empty, if it is.
    private(set) var empty: Empty

    enum Empty {
        case noBirthdays, allHidden
        /// The data can't be read before the first unlock after a restart.
        case locked
    }

    init(date: Date, data: AppData) {
        self.date = date
        let all = data.upcoming(from: date)
        items = Array(all.prefix(12))
        today = all.filter { $0.days == 0 }
        let soon = all.filter { (1...7).contains($0.days) }
        nextSoon = soon.first
        soonCount = soon.count
        firstGroupCount = all.first.map { first in all.prefix { $0.days == first.days }.count } ?? 0
        empty = data.birthdays.isEmpty ? .noBirthdays : .allHidden
    }

    /// The versions of the line above the clock, see `InlineLine`.
    var inlineVersions: [InlineLine.Version] {
        InlineLine.versions(today: today.map(\.birthday.shortName),
                            next: nextSoon.map { (name: $0.birthday.shortName, days: $0.days) },
                            soonCount: soonCount)
    }

    static func locked(_ date: Date) -> BirthdayEntry {
        var entry = BirthdayEntry(date: date, data: AppData())
        entry.empty = .locked
        return entry
    }

    /// Made-up birthdays for the widget gallery.
    static var sample: BirthdayEntry {
        var data = AppData()
        let cal = Calendar.birthdays
        for (name, short, days, year) in [("Anna Berger", "Anna", 3, 1992), ("Ben Krüger", "Ben", 9, 1988),
                                          ("Clara Wolf", "Clara", 16, 2001), ("David Roth", "David", 24, 1979)] {
            let d = cal.date(byAdding: .day, value: days, to: .now) ?? .now
            let c = cal.dateComponents([.month, .day], from: d)
            data.birthdays.append(Birthday(name: name, shortName: short, month: c.month ?? 1, day: c.day ?? 1, year: year))
        }
        return BirthdayEntry(date: .now, data: data)
    }
}
