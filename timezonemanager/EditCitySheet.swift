import Foundation
import SwiftUI

public struct EditCitySheet: View {
    @Binding var city: City
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var storeManager: StoreManager
    @State private var showPaywall: Bool = false
    @State private var paywallContextText: String = ""
    @State private var showSettingsAlert: Bool = false
    @EnvironmentObject private var appData: AppDataStore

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
                    if storeManager.hasAccess(to: .personalizeCity) {
                        TextField("Person Name", text: Binding(
                            get: { city.personName ?? "" },
                            set: { city.personName = $0.isEmpty ? nil : $0 }
                        ))
                        TextField("Emoji", text: Binding(
                            get: { city.emoji ?? "" },
                            set: { city.emoji = $0.isEmpty ? nil : $0 }
                        ))
                        
                        if !appData.groups.isEmpty {
                            NavigationLink("Manage Groups") {
                                List {
                                    ForEach(appData.groups) { group in
                                        Button {
                                            var updatedGroup = group
                                            if updatedGroup.cityIDs.contains(city.id) {
                                                updatedGroup.cityIDs.removeAll(where: { $0 == city.id })
                                            } else {
                                                updatedGroup.cityIDs.append(city.id)
                                            }
                                            appData.updateGroup(updatedGroup)
                                        } label: {
                                            HStack {
                                                Text(group.emoji ?? "📁")
                                                Text(group.name)
                                                    .foregroundColor(.primary)
                                                Spacer()
                                                if group.cityIDs.contains(city.id) {
                                                    Image(systemName: "checkmark")
                                                        .foregroundColor(.blue)
                                                }
                                            }
                                        }
                                    }
                                }
                                .navigationTitle("Assign Groups")
                            }
                        }
                    } else {
                        Button {
                            paywallContextText = "Personalize your cities with Pro."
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
                
                Section(header: Text("Notifications")) {
                    if storeManager.hasAccess(to: .availabilityNotifications) {
                        Toggle("Notify when available", isOn: Binding(
                            get: { city.notifyWhenAvailable },
                            set: { newValue in
                                if newValue {
                                    Task {
                                        let status = await NotificationService.shared.checkPermissionStatus()
                                        if status == .denied {
                                            showSettingsAlert = true
                                        } else {
                                            city.notifyWhenAvailable = true
                                            // The AppDataStore handles scheduling on update
                                        }
                                    }
                                } else {
                                    city.notifyWhenAvailable = false
                                }
                            }
                        ))
                        
                        if showSettingsAlert {
                            Text("Notifications are disabled. Please enable them in iOS Settings.")
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                    } else {
                        Button {
                            paywallContextText = "Availability notifications are a Pro feature. Unlock Pro to get notified when your contacts are available."
                            showPaywall = true
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "bell.fill")
                                    .foregroundStyle(.secondary)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Notify when available")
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
            .navigationTitle("Edit Details")
            .sheet(isPresented: $showPaywall) {
                ProPaywallView(contextText: paywallContextText)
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
