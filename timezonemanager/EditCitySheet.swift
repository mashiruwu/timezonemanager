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
    @State private var paywallContextText: LocalizedStringKey = ""
    @State private var showSettingsAlert: Bool = false
    private let onSave: (City) -> Void

    init(city: City, onSave: @escaping (City) -> Void) {
        self._draft = State(initialValue: city)
        self.onSave = onSave
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Form {
                    Section {
                        TZPlaceHeader(
                            flag: draft.emoji ?? CountryService.shared.flag(for: draft.timeZoneId),
                            title: (draft.personName ?? "").isEmpty ? draft.name : draft.personName!,
                            subtitle: (draft.personName ?? "").isEmpty ? draft.country : "\(draft.name), \(draft.country)",
                            timeZone: TimeZone(identifier: draft.timeZoneId),
                            tintID: draft.id.uuidString
                        )
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                    }

                    Section {
                        if storeManager.hasAccess(to: .personalizeCity) {
                            TZFieldRow(placeholder: "Person's name", text: Binding(
                                get: { draft.personName ?? "" },
                                set: { draft.personName = $0.isEmpty ? nil : $0 }
                            ), systemImage: "person.fill", tint: TZDesign.Illustration.lavender)
                            TZFieldRow(placeholder: "Emoji", text: Binding(
                                get: { draft.emoji ?? "" },
                                set: { draft.emoji = $0.isEmpty ? nil : $0 }
                            ), systemImage: "face.smiling", tint: TZDesign.Illustration.butter)
                        } else {
                            TZLockedRow(title: "Name, emoji and groups", systemImage: "person.fill",
                                        tint: TZDesign.Illustration.lavender) {
                                paywallContextText = "Personalize your people and places with Pro."
                                showPaywall = true
                            }
                        }
                    } header: {
                        TZSectionHeader(title: "Personalize")
                    }

                    if storeManager.hasAccess(to: .personalizeCity) && !appData.groups.isEmpty {
                        Section {
                            ForEach(appData.groups) { group in
                                TZCheckRow(leading: group.emoji ?? "📁", title: group.name,
                                           isOn: selectedGroupIDs.contains(group.id)) {
                                    if selectedGroupIDs.contains(group.id) {
                                        selectedGroupIDs.remove(group.id)
                                    } else {
                                        selectedGroupIDs.insert(group.id)
                                    }
                                }
                            }
                        } header: {
                            TZSectionHeader(title: "Groups")
                        }
                    }

                    Section {
                        if storeManager.hasAccess(to: .availabilityNotifications) {
                            Toggle(isOn: Binding(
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
                            )) {
                                Label { Text("Alert when they start work") } icon: {
                                    TZRowIcon(systemImage: "bell.fill", tint: TZDesign.Illustration.peach)
                                }
                            }

                            if showSettingsAlert {
                                Label("Notifications are off. Turn them on in iOS Settings.", systemImage: "exclamationmark.triangle.fill")
                                    .font(TZDesign.Typography.footnote)
                                    .foregroundStyle(TZDesign.Colors.error)
                            }
                        } else {
                            TZLockedRow(title: "Alert when they start work", systemImage: "bell.fill",
                                        tint: TZDesign.Illustration.peach) {
                                paywallContextText = "Get a heads-up when someone starts their workday with Pro."
                                showPaywall = true
                            }
                        }
                    } header: {
                        TZSectionHeader(title: "Notifications")
                    }
                }
                .tzFormStyle()

                Button("Save") {
                    saveChanges()
                    dismiss()
                }
                .buttonStyle(TZPrimaryButtonStyle())
                .padding(.horizontal, TZDesign.Spacing.screen)
                .padding(.vertical, TZDesign.Spacing.s)
                .background(TZDesign.Colors.background)
            }
            .navigationTitle("Edit")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showPaywall) {
                ProPaywallView(contextText: paywallContextText)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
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
