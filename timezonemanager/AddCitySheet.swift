import Foundation
import SwiftUI
import Combine
import CoreLocation
import MapKit

public struct AddCitySheet: View {
    let onSelect: (City) -> Void
    @Environment(\.dismiss) private var dismiss
    @StateObject private var searchModel = PlaceSearchModel()
    @State private var now: Date = Date()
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
        .onReceive(Timer.publish(every: UserDefaults.standard.bool(forKey: "showSeconds") ? 1 : 60, on: .main, in: .common).autoconnect()) { _ in
            now = Date()
        }
    }

    private var searchList: some View {
        List {
            searchField

            if let resolutionError {
                Text(resolutionError)
                    .font(.subheadline)
                    .foregroundStyle(.red)
            }

            if isResolvingPlace {
                HStack {
                    ProgressView()
                    Text("Finding timezone...")
                        .foregroundStyle(.secondary)
                }
            }

            ForEach(searchModel.results, id: \.self) { result in
                placeButton(for: result)
            }

            if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text("Search for a city or place")
                    .foregroundStyle(.secondary)
            } else if searchModel.results.isEmpty && !isResolvingPlace {
                Text("No places found")
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Add City")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("Search city or country", text: $searchText)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.vertical, 6)
    }

    private func placeButton(for result: MKLocalSearchCompletion) -> some View {
        Button {
            resolve(result)
        } label: {
            HStack {
                VStack(alignment: .leading) {
                    Text(result.title)
                        .foregroundStyle(.primary)
                    Text(result.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }

    private func detailsForm(for place: ResolvedPlace) -> some View {
        Form {
            Section(header: Text("Location")) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(displayFlag(for: place))
                        Text("\(place.city), \(place.country)")
                    }
                    if let tz = TimeZone(identifier: place.timeZoneId) {
                        Text("\(place.timeZoneId) • \(TimeFormatterService.shared.gmtOffsetString(timeZone: tz, at: now))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section(header: Text("Personalize")) {
                if storeManager.hasAccess(to: .personalizeCity) {
                    TextField("Person name (optional)", text: $personName)
                        .textContentType(.name)
                    TextField("Emoji (optional)", text: $customEmoji)
                } else {
                    Button {
                        showPaywall = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "lock.fill")
                                .foregroundStyle(.secondary)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Person name and emoji")
                                    .foregroundStyle(.primary)
                                Text("Pro Feature")
                                    .font(.caption)
                                    .foregroundStyle(.purple)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .navigationTitle("Details")
        .sheet(isPresented: $showPaywall) {
            ProPaywallView(contextText: "Personalization is a Pro feature.")
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Back") { selectedPlace = nil }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Add") {
                    let trimmedName = personName.trimmingCharacters(in: .whitespacesAndNewlines)
                    let trimmedEmoji = customEmoji.trimmingCharacters(in: .whitespacesAndNewlines)
                    let city = City(
                        name: place.city,
                        country: place.country,
                        timeZoneId: place.timeZoneId,
                        personName: trimmedName.isEmpty ? nil : trimmedName,
                        emoji: trimmedEmoji.isEmpty ? displayFlag(for: place) : trimmedEmoji
                    )
                    onSelect(city)
                    dismiss()
                }
            }
        }
    }

    private func resolve(_ result: MKLocalSearchCompletion) {
        isResolvingPlace = true
        resolutionError = nil

        Task {
            do {
                selectedPlace = try await searchModel.resolve(result)
            } catch {
                resolutionError = error.localizedDescription
            }
            isResolvingPlace = false
        }
    }

    private func displayFlag(for place: ResolvedPlace) -> String {
        CountryService.shared.flag(forCountryCode: place.countryCode)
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
            return "Could not find that place."
        case .missingTimeZone:
            return "Timezone information is not available for that place."
        }
    }
}

private final class PlaceSearchModel: NSObject, ObservableObject, MKLocalSearchCompleterDelegate {
    @Published var results: [MKLocalSearchCompletion] = []

    var searchText: String = "" {
        didSet {
            let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            if query.isEmpty {
                results = []
            }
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
        }
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        DispatchQueue.main.async {
            self.results = []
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
