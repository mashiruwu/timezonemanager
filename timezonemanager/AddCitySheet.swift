import Foundation
import SwiftUI
import Combine
import CoreLocation
import MapKit

public struct AddCitySheet: View {
    let onSelect: (City) -> Void
    @Environment(\.dismiss) private var dismiss
    @StateObject private var searchModel = PlaceSearchModel()
    @State private var now: Date = AppClock.now()
    @State private var searchText: String = ""

    @EnvironmentObject private var storeManager: StoreManager
    @State private var selectedPlace: ResolvedPlace? = nil
    @State private var isResolvingPlace: Bool = false
    @State private var resolutionError: String? = nil
    @State private var showPaywall: Bool = false
    @State private var personName: String = ""
    @State private var customEmoji: String = ""

    public var body: some View {
        NavigationStack {
            if let selectedPlace {
                detailsForm(for: selectedPlace)
            } else {
                searchList
            }
        }
        .onChange(of: searchText) { newValue in
            resolutionError = nil
            searchModel.searchText = newValue
        }
        .onReceive(Self.ticker) { _ in
            // Tick every second but only redraw when the shown time changes.
            let next = AppClock.now()
            let unit: Calendar.Component = UserDefaults.standard.bool(forKey: "showSeconds") ? .second : .minute
            if !Calendar.current.isDate(next, equalTo: now, toGranularity: unit) { now = next }
        }
    }

    private static let ticker = Timer.publish(every: 1, tolerance: 0.2, on: .main, in: .common).autoconnect()

    private static let popularCities = ["London", "New York", "Tokyo", "Lisbon", "Dubai", "Sydney"]

    private var isQueryEmpty: Bool {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var searchList: some View {
        List {
            Section {
                searchField
                    .listRowInsets(EdgeInsets(top: 0, leading: TZDesign.Spacing.screen, bottom: 0, trailing: TZDesign.Spacing.screen))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }

            if let resolutionError {
                Section {
                    Label(resolutionError, systemImage: "exclamationmark.triangle.fill")
                        .font(TZDesign.Typography.subheadline)
                        .foregroundStyle(TZDesign.Colors.error)
                }
            }

            if isResolvingPlace {
                Section {
                    HStack(spacing: TZDesign.Spacing.s) {
                        ProgressView()
                        Text("Finding the time zone…")
                            .foregroundStyle(TZDesign.Colors.labelSecondary)
                    }
                }
            }

            if isQueryEmpty {
                Section {
                    VStack(spacing: TZDesign.Spacing.m) {
                        TZMascot(mood: .thinking, size: 88, animated: false)
                        Text("Type a city, then tap it to add.")
                            .font(TZDesign.Typography.subheadline)
                            .foregroundStyle(TZDesign.Colors.labelSecondary)
                        // Search in the user's language: the chip shows "Londres", so search "Londres".
                        FlowChips(items: Self.popularCities) { searchText = String(localized: String.LocalizationValue($0)) }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, TZDesign.Spacing.m)
                    .listRowBackground(Color.clear)
                } header: {
                    TZSectionHeader(title: "Popular")
                }
            } else if !searchModel.results.isEmpty {
                Section {
                    ForEach(searchModel.results, id: \.self) { result in
                        placeButton(for: result)
                    }
                } header: {
                    TZSectionHeader(title: "Places")
                }
            } else if !searchModel.hasAnswered {
                Section {
                    HStack(spacing: TZDesign.Spacing.s) {
                        ProgressView()
                        Text("Searching…")
                            .foregroundStyle(TZDesign.Colors.labelSecondary)
                    }
                }
            } else if !isResolvingPlace {
                Section {
                    Text("No places found. Try the city name in English.")
                        .font(TZDesign.Typography.subheadline)
                        .foregroundStyle(TZDesign.Colors.labelSecondary)
                }
            }
        }
        .tzFormStyle()
        .navigationTitle("Add a city")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(TZDesign.Colors.labelTertiary)
            TextField("Search a city or country", text: $searchText)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.search)
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(TZDesign.Colors.labelTertiary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .font(TZDesign.Typography.body)
        .padding(.horizontal, TZDesign.Spacing.m)
        .frame(minHeight: TZDesign.Spacing.primaryControl)
        .background(TZDesign.Colors.surface, in: RoundedRectangle(cornerRadius: TZDesign.Radius.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: TZDesign.Radius.card, style: .continuous)
            .stroke(TZDesign.Colors.separator, lineWidth: TZDesign.Border.hairline))
    }

    private func placeButton(for result: MKLocalSearchCompletion) -> some View {
        Button {
            resolve(result)
        } label: {
            HStack(spacing: TZDesign.Spacing.s) {
                TZRowIcon(systemImage: "mappin", tint: TZDesign.Illustration.tint(for: result.title))
                VStack(alignment: .leading, spacing: 2) {
                    Text(result.title)
                        .font(TZDesign.Typography.headline)
                        .foregroundStyle(TZDesign.Colors.label)
                    if !result.subtitle.isEmpty {
                        Text(result.subtitle)
                            .font(TZDesign.Typography.footnote)
                            .foregroundStyle(TZDesign.Colors.labelSecondary)
                    }
                }
                Spacer()
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(TZDesign.Colors.primary)
            }
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isResolvingPlace)
    }

    private func detailsForm(for place: ResolvedPlace) -> some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    TZPlaceHeader(
                        flag: currentEmoji(for: place),
                        title: personName.isEmpty ? place.city : personName,
                        subtitle: personName.isEmpty ? place.country : "\(place.city), \(place.country)",
                        timeZone: TimeZone(identifier: place.timeZoneId),
                        tintID: place.timeZoneId,
                        now: now
                    )
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }

                Section {
                    if storeManager.hasAccess(to: .personalizeCity) {
                        TZFieldRow(placeholder: "Person's name (optional)", text: $personName,
                                   systemImage: "person.fill", tint: TZDesign.Illustration.lavender)
                            .textContentType(.name)
                        TZFieldRow(placeholder: "Emoji (optional)", text: $customEmoji,
                                   systemImage: "face.smiling", tint: TZDesign.Illustration.butter)
                    } else {
                        TZLockedRow(title: "Add a name and emoji", systemImage: "person.fill",
                                    tint: TZDesign.Illustration.lavender) {
                            showPaywall = true
                        }
                    }
                } header: {
                    TZSectionHeader(title: "Who is there?")
                } footer: {
                    Text("Add a name to see \"Ana\" instead of \"São Paulo\".")
                        .font(TZDesign.Typography.footnote)
                }
            }
            .tzFormStyle()

            Button("Add \(personName.isEmpty ? place.city : personName)") {
                addCity(place)
            }
            .buttonStyle(TZPrimaryButtonStyle())
            .padding(.horizontal, TZDesign.Spacing.screen)
            .padding(.vertical, TZDesign.Spacing.s)
            .background(TZDesign.Colors.background)
        }
        .navigationTitle("Details")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) {
            ProPaywallView(contextText: "Names and emoji are part of Pro.")
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button {
                    selectedPlace = nil
                } label: {
                    Label("Back", systemImage: "chevron.left")
                }
            }
        }
    }

    private func currentEmoji(for place: ResolvedPlace) -> String {
        let trimmed = customEmoji.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? displayFlag(for: place) : trimmed
    }

    private func addCity(_ place: ResolvedPlace) {
        let trimmedName = personName.trimmingCharacters(in: .whitespacesAndNewlines)
        let city = City(
            name: place.city,
            country: place.country,
            timeZoneId: place.timeZoneId,
            personName: trimmedName.isEmpty ? nil : trimmedName,
            emoji: currentEmoji(for: place)
        )
        onSelect(city)
        dismiss()
    }

    private func resolve(_ result: MKLocalSearchCompletion) {
        isResolvingPlace = true
        resolutionError = nil

        Task {
            do {
                selectedPlace = try await searchModel.resolve(result)
            } catch {
                // CLGeocoder errors read like "kCLErrorDomain error 8"; show our own words.
                resolutionError = (error as? PlaceResolutionError)?.errorDescription
                    ?? String(localized: "Couldn't find that place. Check your connection and try again.")
            }
            isResolvingPlace = false
        }
    }

    private func displayFlag(for place: ResolvedPlace) -> String {
        CountryService.shared.flag(forCountryCode: place.countryCode)
    }
}

/// Wrapping row of small pills.
private struct FlowChips: View {
    let items: [String]
    let onTap: (String) -> Void
    @ScaledMetric(relativeTo: .subheadline) private var chipWidth: CGFloat = 96

    var body: some View {
        let columns = [GridItem(.adaptive(minimum: chipWidth), spacing: TZDesign.Spacing.xs)]
        LazyVGrid(columns: columns, spacing: TZDesign.Spacing.xs) {
            ForEach(items, id: \.self) { item in
                TZPill(title: LocalizedStringKey(item), isSelected: false) { onTap(item) }
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
}

private struct ResolvedPlace: Equatable {
    let city: String
    let country: String
    let countryCode: String?
    let timeZoneId: String
}

private enum PlaceResolutionError: LocalizedError {
    case missingPlace
    case missingTimeZone

    var errorDescription: String? {
        switch self {
        case .missingPlace:
            return String(localized: "Could not find that place.")
        case .missingTimeZone:
            return String(localized: "Timezone information is not available for that place.")
        }
    }
}

private final class PlaceSearchModel: NSObject, ObservableObject, MKLocalSearchCompleterDelegate {
    @Published var results: [MKLocalSearchCompletion] = []
    /// False between typing and MapKit's answer, so "No places found" doesn't flash.
    @Published var hasAnswered = false

    var searchText: String = "" {
        didSet {
            let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            if query.isEmpty {
                results = []
            }
            hasAnswered = false
            completer.queryFragment = query
        }
    }

    private let completer = MKLocalSearchCompleter()
    private let geocoder = CLGeocoder()

    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = .address
    }

    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        let filtered = completer.results.filter { result in
            if result.title.rangeOfCharacter(from: .decimalDigits) != nil {
                return false
            }
            if result.subtitle.rangeOfCharacter(from: .decimalDigits) != nil {
                return false
            }
            return true
        }

        DispatchQueue.main.async {
            self.results = filtered
            self.hasAnswered = true
        }
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        DispatchQueue.main.async {
            self.results = []
            self.hasAnswered = true
        }
    }

    func resolve(_ completion: MKLocalSearchCompletion) async throws -> ResolvedPlace {
        let search = [completion.title, completion.subtitle]
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .joined(separator: ", ")

        guard let placemark = try await geocoder.geocodeAddressString(search).first else {
            throw PlaceResolutionError.missingPlace
        }

        guard let timeZoneId = placemark.timeZone?.identifier else {
            throw PlaceResolutionError.missingTimeZone
        }

        return ResolvedPlace(
            city: placemark.locality ?? placemark.name ?? completion.title,
            country: placemark.country ?? completion.subtitle,
            countryCode: placemark.isoCountryCode,
            timeZoneId: timeZoneId
        )
    }
}
