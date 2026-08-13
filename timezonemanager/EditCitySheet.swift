import Foundation
import SwiftUI

public struct EditCitySheet: View {
    @Binding var city: City
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var storeManager: StoreManager
    @State private var showPaywall: Bool = false
    @AppStorage("workStartHour") private var workStartHour: Int = 9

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
                    if storeManager.isPro {
                        TextField("Person Name", text: Binding(
                            get: { city.personName ?? "" },
                            set: { city.personName = $0.isEmpty ? nil : $0 }
                        ))
                        TextField("Emoji", text: Binding(
                            get: { city.emoji ?? "" },
                            set: { city.emoji = $0.isEmpty ? nil : $0 }
                        ))
                        TextField("Group Name (e.g. Work)", text: Binding(
                            get: { city.groupName ?? "" },
                            set: { city.groupName = $0.isEmpty ? nil : $0 }
                        ))
                    } else {
                        Button {
                            showPaywall = true
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "lock.fill")
                                    .foregroundStyle(.secondary)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Person name, emoji, groups")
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
                
                if storeManager.isPro {
                    Section(header: Text("Notifications")) {
                        Button("Notify when available (\(workStartHour):00 local time)") {
                            Task {
                                try? await NotificationService.shared.scheduleAvailabilityNotification(for: city, atLocalHour: workStartHour)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Edit Details")
            .sheet(isPresented: $showPaywall) {
                ProPaywallView(contextText: "Personalize your cities with Pro.")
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
