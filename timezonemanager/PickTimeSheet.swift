import SwiftUI

/// "What's 3 PM in Tokyo for everyone?" Pick a moment in anyone's time zone;
/// Plan then shows everyone at that moment.
struct PickTimeSheet: View {
    let now: Date
    let start: Date
    let baseTimeZone: TimeZone
    let cities: [City]
    let onPick: (Date) -> Void

    @Environment(\.dismiss) private var dismiss
    /// nil means "you".
    @State private var zoneCityID: City.ID?
    @State private var picked: Date

    init(now: Date, start: Date, baseTimeZone: TimeZone, cities: [City], onPick: @escaping (Date) -> Void) {
        self.now = now
        self.start = start
        self.baseTimeZone = baseTimeZone
        self.cities = cities
        self.onPick = onPick
        _picked = State(initialValue: start)
    }

    private var zone: TimeZone {
        cities.first { $0.id == zoneCityID }.flatMap { TimeZone(identifier: $0.timeZoneId) } ?? baseTimeZone
    }

    /// A week back (for "when was that call?") up to two months ahead.
    private var range: ClosedRange<Date> {
        now.addingTimeInterval(-7 * 86400)...now.addingTimeInterval(60 * 86400)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: TZDesign.Spacing.xs) {
                            TZPill(title: "You", systemImage: "location.fill", isSelected: zoneCityID == nil) {
                                zoneCityID = nil
                            }
                            ForEach(cities) { city in
                                TZPill(verbatimTitle: city.personName.flatMap { $0.isEmpty ? nil : $0 } ?? city.name,
                                       emoji: city.emoji ?? CountryService.shared.flag(for: city.timeZoneId),
                                       isSelected: zoneCityID == city.id) {
                                    zoneCityID = city.id
                                }
                            }
                        }
                        .padding(.horizontal, TZDesign.Spacing.m)
                    }
                    .padding(.horizontal, -TZDesign.Spacing.m)
                    .listRowBackground(Color.clear)
                } header: {
                    TZSectionHeader(title: "In whose time?")
                }

                Section {
                    DatePicker("Date", selection: $picked, in: range, displayedComponents: .date)
                    DatePicker("Time", selection: $picked, in: range, displayedComponents: .hourAndMinute)
                } header: {
                    TZSectionHeader(title: "When")
                } footer: {
                    Text(summary)
                        .font(TZDesign.Typography.footnote)
                }
                // The pickers read and write in the chosen person's time zone.
                .environment(\.timeZone, zone)
            }
            .tzFormStyle()
            .navigationTitle("Pick a time")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Show everyone") {
                        onPick(picked)
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var summary: String {
        let yours = TimeFormatterService.shared.suggestionTitleString(from: picked, in: baseTimeZone)
        return String(localized: "For you that's \(yours).")
    }
}

extension PlanView {
    /// Plain-text list of everyone's time at `date`, for the share sheet.
    static func shareText(at date: Date, baseCityName: String, baseTimeZone: TimeZone, cities: [City]) -> String {
        let f = TimeFormatterService.shared
        var lines = [String(localized: "\(baseCityName) (you): \(f.suggestionTitleString(from: date, in: baseTimeZone))")]
        for city in cities {
            guard let tz = TimeZone(identifier: city.timeZoneId) else { continue }
            let name = city.personName.flatMap { $0.isEmpty ? nil : $0 }.map { "\($0) · \(city.name)" } ?? city.name
            lines.append("\(name): \(f.suggestionTitleString(from: date, in: tz))")
        }
        return lines.joined(separator: "\n")
    }
}
