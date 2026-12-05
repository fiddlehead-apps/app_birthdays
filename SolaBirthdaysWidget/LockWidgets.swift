import SwiftUI
import WidgetKit

#if os(iOS)
/// Above the clock, after the date the system shows there itself: who has a birthday today
/// and who's coming up in the next 7 days. `InlineLine` lists the versions; the first one that
/// fits is shown.
struct InlineView: View {
    let entry: BirthdayEntry

    var body: some View {
        let versions = entry.inlineVersions
        // Fixed slots: ViewThatFits is only proven with a fixed list of views in an inline widget.
        // Unused slots repeat the shortest version.
        let slot = { (i: Int) in line(versions.isEmpty ? nil : versions[min(i, versions.count - 1)]) }
        ViewThatFits {
            slot(0)
            slot(1)
            slot(2)
            slot(3)
            slot(4)
            slot(5)
        }
        .accessibilityLabel(WidgetSpeech.summary(entry))
        .widgetURL(DeepLink.listURL)
    }

    private func line(_ version: InlineLine.Version?) -> Text {
        guard let version else { return Text(verbatim: "") }
        var parts: [Text] = []
        if let today = version.today {
            parts += [Text(Image(systemName: "party.popper")), Text(verbatim: " \(today)")]
        }
        if let soon = version.soon {
            if !parts.isEmpty { parts.append(Text(verbatim: " · ")) }
            parts += [Text(Image(systemName: "birthday.cake")), Text(verbatim: " \(text(soon))")]
        }
        return parts.reduce(Text(verbatim: "")) { Text("\($0)\($1)") }
    }

    /// "Ben in 3; +2", "Ben +2", "3"
    private func text(_ soon: InlineLine.Soon) -> String {
        switch soon {
        case .nameIn(let name, let days, let more):
            let next = String(localized: "\(name) in \(days)", comment: "Lock Screen: name and days until their birthday")
            return more > 0 ? "\(next); +\(more)" : next
        case .name(let name, let more):
            return more > 0 ? "\(name) +\(more)" : name
        case .count(let n):
            return "\(n)"
        }
    }
}

/// What VoiceOver reads for the Lock Screen widgets instead of icons and bare numbers.
enum WidgetSpeech {
    /// "Birthday today: Anna, Ben and Clara. In the next 7 days: 2." or
    /// "Next birthday: Ben. In 3 days. In the next 7 days: 3."
    static func summary(_ entry: BirthdayEntry) -> String {
        var parts: [String] = []
        if !entry.today.isEmpty {
            let names = entry.today.map(\.birthday.shortName).formatted(.list(type: .and))
            parts.append(String(localized: "Birthday today: \(names).", comment: "VoiceOver, Lock Screen widget: everyone whose birthday is today"))
        } else if let next = entry.nextSoon {
            parts.append(String(localized: "Next birthday: \(next.birthday.shortName).", comment: "VoiceOver, Lock Screen widget: the next person"))
            parts.append("\(Texts.days(next.days)).")
        }
        if entry.soonCount > 0 {
            parts.append(String(localized: "In the next 7 days: \(entry.soonCount).", comment: "VoiceOver, Lock Screen widget: how many birthdays in the next 7 days, not counting today"))
        }
        return parts.joined(separator: " ")
    }

    /// The round widget: everyone on the first date, and when.
    static func circular(_ entry: BirthdayEntry) -> String {
        guard let first = entry.items.first else { return String(localized: "Birthdays") }
        let names = entry.items.prefix(entry.firstGroupCount).map(\.birthday.shortName).formatted(.list(type: .and))
        if first.days == 0 {
            return String(localized: "Birthday today: \(names).", comment: "VoiceOver, Lock Screen widget: everyone whose birthday is today")
        }
        return String(localized: "Next birthday: \(names).", comment: "VoiceOver, Lock Screen widget: the next person") + " \(Texts.days(first.days))."
    }
}

/// Rectangular: the next three birthdays. Circular: days until the next one. A tap opens the list.
struct LockView: View {
    let entry: BirthdayEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if family == .accessoryCircular { CircularView(entry: entry) } else { RectangularView(entry: entry) }
        }
        .containerBackground(for: .widget) { Color.clear }
        .widgetURL(DeepLink.listURL)
    }
}

struct RectangularView: View {
    let entry: BirthdayEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            if entry.items.isEmpty {
                Label("Birthdays", systemImage: "birthday.cake")
                    .font(.system(size: 15, weight: .bold))
                    .widgetAccentable()
                Group {
                    switch entry.empty {
                    case .noBirthdays: Text("No birthdays yet")
                    case .allHidden: Text("All birthdays are hidden")
                    case .locked: EmptyView()
                    }
                }
                .font(.system(size: 14))
            }
            ForEach(entry.items.prefix(3)) { u in
                HStack(spacing: 4) {
                    if u.days == 0 {
                        Image(systemName: "party.popper.fill")
                            .font(.system(size: 12))
                    }
                    Text(u.birthday.shortName)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text(u.days == 0 ? Texts.days(0) : Texts.count(u.days))
                        .monospacedDigit()
                        .lineLimit(1)
                }
                .font(.system(size: 15, weight: u.days == 0 ? .bold : .medium))
                .widgetAccentable(u.days == 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct CircularView: View {
    let entry: BirthdayEntry

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            if let first = entry.items.first {
                VStack(spacing: -1) {
                    Image(systemName: first.days == 0 ? "party.popper.fill" : "birthday.cake.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .widgetAccentable()
                    if first.days > 0 {
                        Text(verbatim: "\(first.days)")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .minimumScaleFactor(0.6)
                    }
                    // "Anna +1" when several share the date, so nobody is silently left out.
                    Text(verbatim: entry.firstGroupCount > 1 ? "\(first.birthday.shortName) +\(entry.firstGroupCount - 1)" : first.birthday.shortName)
                        .font(.system(size: first.days == 0 ? 12 : 10, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .padding(.horizontal, 6)
                }
            } else {
                Image(systemName: "birthday.cake")
                    .font(.system(size: 22, weight: .semibold))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WidgetSpeech.circular(entry))
    }
}
#endif
