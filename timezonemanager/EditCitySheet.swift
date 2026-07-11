import Foundation
import SwiftUI

public struct EditCitySheet: View {
    @Binding var city: City
    @Environment(\.dismiss) private var dismiss

    @State private var showPersonalizationPaywall: Bool = false

    init(city: Binding<City>) {
        self._city = city
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Location")) {
                    HStack {
                        Text(city.emoji ?? CountryService.shared.flag(for: city.timeZoneId))
                        Text("\(city.name), \(city.country)")
                    }
                }

                Section(header: Text("Personalize")) {
                    Button {
                        showPersonalizationPaywall = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "lock.fill")
                                .foregroundStyle(.secondary)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Person name and emoji")
                                    .foregroundStyle(.primary)
                                Text("Coming soon")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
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
            .navigationTitle("Edit Details")
            .alert("Coming Soon", isPresented: $showPersonalizationPaywall) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Adding a person name or custom emoji will be part of the upcoming subscription features.")
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
