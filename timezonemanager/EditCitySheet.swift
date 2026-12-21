import Foundation
import SwiftUI

public struct EditCitySheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var storeManager: StoreManager
    @EnvironmentObject private var appData: AppDataStore
    @State private var draft: City
    @State private var selectedGroupIDs: Set<CityGroup.ID> = []
    @State private var didLoadGroups = false
    @State private var showPaywall: Bool = false
    @State private var paywallContextText: String = ""
    @State private var showSettingsAlert: Bool = false
    private let onSave: (City) -> Void

    init(city: City, onSave: @escaping (City) -> Void) {
        self._draft = State(initialValue: city)
        self.onSave = onSave
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Location")) {
                    HStack {
                        Text(draft.emoji ?? CountryService.shared.flag(for: draft.timeZoneId))
                        Text("\(draft.name), \(draft.country)")
                    }
                }

                Section(header: Text("Personalize")) {
                    if storeManager.hasAccess(to: .personalizeCity) {
                        TextField("Person Name", text: Binding(
                            get: { draft.personName ?? "" },
                            set: { draft.personName = $0.isEmpty ? nil : $0 }
                        ))
                        TextField("Emoji", text: Binding(
                            get: { draft.emoji ?? "" },
                            set: { draft.emoji = $0.isEmpty ? nil : $0 }
                        ))
                        
                        if !appData.groups.isEmpty {
                            NavigationLink("Manage Groups") {
                                List {
                                    ForEach(appData.groups) { group in
                                        Button {
                                            if selectedGroupIDs.contains(group.id) {
                                                selectedGroupIDs.remove(group.id)
                                            } else {
                                                selectedGroupIDs.insert(group.id)
                                            }
                                        } label: {
                                            HStack {
                                                Text(group.emoji ?? "📁")
                                                Text(group.name)
                                                    .foregroundColor(.primary)
                                                Spacer()
                                                if selectedGroupIDs.contains(group.id) {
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
                            get: { draft.notifyWhenAvailable },
                            set: { newValue in
                                if newValue {
                                    Task {
                                        let authorized = (try? await NotificationService.shared.requestAuthorization()) ?? false
                                        if authorized {
                                            draft.notifyWhenAvailable = true
                                            showSettingsAlert = false
                                        } else {
                                            showSettingsAlert = true
                                        }
                                    }
                                } else {
                                    draft.notifyWhenAvailable = false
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
                    Button("Save") {
                        saveChanges()
                        dismiss()
                    }
                }
            }
            .onAppear(perform: loadGroupSelectionIfNeeded)
        }
    }

    private func loadGroupSelectionIfNeeded() {
        guard !didLoadGroups else { return }
        selectedGroupIDs = Set(appData.groups.filter { $0.cityIDs.contains(draft.id) }.map(\.id))
        didLoadGroups = true
    }

    private func saveChanges() {
        draft.personName = draft.personName?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        draft.emoji = draft.emoji?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        onSave(draft)

        for group in appData.groups {
            var updatedGroup = group
            let shouldContainCity = selectedGroupIDs.contains(group.id)
            let containsCity = updatedGroup.cityIDs.contains(draft.id)
            if shouldContainCity && !containsCity {
                updatedGroup.cityIDs.append(draft.id)
                appData.updateGroup(updatedGroup)
            } else if !shouldContainCity && containsCity {
                updatedGroup.cityIDs.removeAll { $0 == draft.id }
                appData.updateGroup(updatedGroup)
            }
        }
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
