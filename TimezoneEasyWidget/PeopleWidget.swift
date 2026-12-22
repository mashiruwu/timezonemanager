import SwiftUI
import WidgetKit

// MARK: Timeline

struct PeopleEntry: TimelineEntry {
    let date: Date
    let snapshot: PeopleSnapshot
    /// True when the app hasn't shared a list yet (fresh install, or no people).
    var isEmpty: Bool { snapshot.people.isEmpty }
}

struct PeopleProvider: TimelineProvider {
    func placeholder(in context: Context) -> PeopleEntry {
        PeopleEntry(date: .now, snapshot: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (PeopleEntry) -> Void) {
        let saved = PeopleSnapshot.load()
        let snapshot = (context.isPreview || (saved?.people.isEmpty ?? true)) ? .sample : saved!
        completion(PeopleEntry(date: .now, snapshot: snapshot))
    }

    /// One entry per minute for the next hour, each on the minute boundary, so the
    /// clocks turn over exactly when the minute does. WidgetKit asks again at the end.
    func getTimeline(in context: Context, completion: @escaping (Timeline<PeopleEntry>) -> Void) {
        let snapshot = PeopleSnapshot.load() ?? PeopleSnapshot(people: [], is24Hour: PeopleClock.localePrefers24Hour,
                                                                workStartHour: 9, workEndHour: 18, weekendsOff: true)
        let start = Calendar.current.dateInterval(of: .minute, for: .now)?.start ?? .now
        let entries = (0..<60).map { PeopleEntry(date: start.addingTimeInterval(Double($0) * 60), snapshot: snapshot) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

// MARK: Widget

struct PeopleWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PeopleWidget", provider: PeopleProvider()) { entry in
            PeopleWidgetView(entry: entry)
                .containerBackground(for: .widget) { WidgetTheme.background }
        }
        .configurationDisplayName("Your people")
        .description("Their local time and whether it's a good moment to reach them. Pinned people come first.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryInline])
    }
}

/// One person, worked out for the entry's minute.
private struct PersonLine {
    let person: PeopleSnapshot.Person
    let time: String
    let status: PeopleStatus
    let when: String?

    init(_ person: PeopleSnapshot.Person, at date: Date, snapshot: PeopleSnapshot) {
        let tz = TimeZone(identifier: person.timeZoneId) ?? .current
        self.person = person
        time = PeopleClock.time(date, in: tz, is24Hour: snapshot.is24Hour)
        status = PeopleStatus.at(date, in: tz, workStart: snapshot.workStartHour,
                                 workEnd: snapshot.workEndHour, weekendsOff: snapshot.weekendsOff)
        let day: String? = switch PeopleClock.dayDifference(at: date, base: .current, target: tz) {
        case 1: String(localized: "Tomorrow")
        case -1: String(localized: "Yesterday")
        default: nil
        }
        let offset = PeopleClock.shortOffset(from: .current, to: tz, at: date)
        let parts = [day, offset].compactMap { $0 }
        when = parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

struct PeopleWidgetView: View {
    let entry: PeopleEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if entry.isEmpty {
            emptyView
        } else {
            switch family {
            case .systemSmall: small
            case .systemLarge: list(limit: 7)
            case .accessoryRectangular: rectangular
            case .accessoryInline: inline
            default: list(limit: 3)
            }
        }
    }

    private func lines(_ limit: Int) -> [PersonLine] {
        entry.snapshot.people.prefix(limit).map { PersonLine($0, at: entry.date, snapshot: entry.snapshot) }
    }

    // Small: the first (pinned) person, big.
    private var small: some View {
        let line = lines(1)[0]
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                EmojiTile(emoji: line.person.emoji, id: line.person.id, size: 30)
                Text(verbatim: line.person.title)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(WidgetTheme.label)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            Text(verbatim: line.time)
                .font(.system(size: 30, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(WidgetTheme.label)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .contentTransition(.numericText())
            StatusLabel(status: line.status)
            if let when = line.when {
                Text(verbatim: when)
                    .font(.system(.caption2, design: .rounded).weight(.semibold))
                    .foregroundStyle(WidgetTheme.labelSecondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    // Medium / large: the same two-line cards as the app, compact.
    private func list(limit: Int) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(lines(limit).enumerated()), id: \.element.person.id) { index, line in
                if index > 0 { Spacer(minLength: 2) }
                PersonRow(line: line)
            }
            if entry.snapshot.people.count > limit { Spacer(minLength: 0) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            ForEach(lines(3), id: \.person.id) { line in
                HStack(spacing: 4) {
                    Text(verbatim: "\(line.person.emoji) \(line.person.title)")
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    Text(verbatim: line.time)
                        .font(.system(.body, design: .rounded).weight(.semibold).monospacedDigit())
                }
                .font(.system(.body, design: .rounded))
            }
        }
        .widgetAccentable()
    }

    private var inline: some View {
        let line = lines(1)[0]
        return Text(verbatim: "\(line.person.title) \(line.time) · \(line.status.label)")
    }

    private var emptyView: some View {
        VStack(alignment: .leading, spacing: 6) {
            if family == .accessoryInline {
                Text("Add people in the app")
            } else {
                Image(systemName: "person.2.fill")
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundStyle(WidgetTheme.primary)
                Text("Add people in the app")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(WidgetTheme.label)
                if family != .accessoryRectangular {
                    Text("Their local time shows up here.")
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(WidgetTheme.labelSecondary)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

// MARK: Pieces

private struct PersonRow: View {
    let line: PersonLine

    var body: some View {
        HStack(spacing: 8) {
            EmojiTile(emoji: line.person.emoji, id: line.person.id, size: 28)
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: line.person.title)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(WidgetTheme.label)
                    .lineLimit(1)
                StatusLabel(status: line.status)
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 1) {
                Text(verbatim: line.time)
                    .font(.system(.subheadline, design: .rounded).weight(.bold).monospacedDigit())
                    .foregroundStyle(WidgetTheme.label)
                    .contentTransition(.numericText())
                if let when = line.when {
                    Text(verbatim: when)
                        .font(.system(.caption2, design: .rounded).weight(.semibold))
                        .foregroundStyle(WidgetTheme.labelSecondary)
                        .lineLimit(1)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct StatusLabel: View {
    let status: PeopleStatus

    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(WidgetTheme.status(status)).frame(width: 6, height: 6)
            Text(verbatim: status.label)
                .font(.system(.caption2, design: .rounded).weight(.semibold))
                .foregroundStyle(WidgetTheme.status(status))
                .lineLimit(1)
        }
    }
}

private struct EmojiTile: View {
    let emoji: String
    let id: UUID
    let size: CGFloat

    var body: some View {
        Text(verbatim: emoji)
            .font(.system(size: size * 0.55))
            .frame(width: size, height: size)
            .background(WidgetTheme.tint(for: id), in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
            .accessibilityHidden(true)
    }
}

// MARK: Theme (mirrors TZDesign's tokens)

enum WidgetTheme {
    static let background = dynamic(light: 0xFFFFFF, dark: 0x1B1D22)
    static let label = dynamic(light: 0x13151A, dark: 0xFFFFFF)
    static let labelSecondary = dynamic(light: 0x62656F, dark: 0xCFD1D8)
    static let primary = dynamic(light: 0x2F6BF0, dark: 0x7DA7FF)
    static let success = dynamic(light: 0x1A7D3F, dark: 0x59D17E)
    static let warning = dynamic(light: 0xAD5C00, dark: 0xFFA04A)
    static let error = dynamic(light: 0xC9343A, dark: 0xFF6468)
    static let info = dynamic(light: 0x6A5BE0, dark: 0xA79BFF)
    private static let tints = [
        dynamic(light: 0xCFF5DF, dark: 0x1D4A34), dynamic(light: 0xFFE89A, dark: 0x203C60),
        dynamic(light: 0xFFD9BD, dark: 0x55301D), dynamic(light: 0xE6E9FF, dark: 0x2A2F5E)
    ]

    static func status(_ status: PeopleStatus) -> Color {
        switch status.colorName {
        case "green": success
        case "orange": warning
        case "red": error
        default: info
        }
    }

    /// Same tile colour the app gives this person.
    static func tint(for id: UUID) -> Color {
        let sum = id.uuidString.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return tints[sum % tints.count]
    }

    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? color(dark) : color(light) })
    }

    private static func color(_ hex: UInt32) -> UIColor {
        UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

#Preview(as: .systemMedium) {
    PeopleWidget()
} timeline: {
    PeopleEntry(date: .now, snapshot: .sample)
}
