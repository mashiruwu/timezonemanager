import SwiftUI

struct ManageGroupsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var storeManager: StoreManager
    @EnvironmentObject private var appData: AppDataStore
    @State private var groupToEdit: CityGroup?
    @State private var showCreateGroup = false

    var body: some View {
        NavigationStack {
            List {
                if appData.groups.isEmpty {
                    TZStateView(
                        title: "No groups yet",
                        message: "Make groups like Work or Family to filter your list in one tap.",
                        primaryTitle: "Create a group",
                        primaryAction: { showCreateGroup = true }
                    ) {
                        TZMascot(mood: .greeting, size: 90)
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                } else {
                    Section {
                        ForEach(appData.groups) { group in
                            Button {
                                groupToEdit = group
                            } label: {
                                HStack(spacing: TZDesign.Spacing.s) {
                                    Text(group.emoji ?? "📁")
                                        .frame(width: 30, height: 30)
                                        .background(TZDesign.Illustration.tint(for: group.id.uuidString),
                                                    in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    Text(group.name)
                                        .foregroundStyle(TZDesign.Colors.label)
                                    Spacer()
                                    Text(group.cityIDs.count == 1 ? "1 place" : "\(group.cityIDs.count) places")
                                        .font(TZDesign.Typography.caption)
                                        .foregroundStyle(TZDesign.Colors.labelTertiary)
                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(TZDesign.Colors.labelTertiary)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        .onDelete { offsets in
                            for offset in offsets {
                                appData.deleteGroup(id: appData.groups[offset].id)
                            }
                        }
                    } footer: {
                        Text("Swipe left on a group to delete it.")
                            .font(TZDesign.Typography.footnote)
                    }
                }
            }
            .tzFormStyle()
            .navigationTitle("Groups")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        showCreateGroup = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("New group")
                }
            }
            .sheet(isPresented: $showCreateGroup) {
                GroupFormSheet(groupToEdit: nil)
            }
            .sheet(item: $groupToEdit) { group in
                GroupFormSheet(groupToEdit: group)
            }
        }
    }
}

struct GroupFormSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appData: AppDataStore
    var groupToEdit: CityGroup?
    
    @State private var name: String = ""
    @State private var emoji: String = ""
    @State private var selectedCityIDs: Set<UUID> = []
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TZFieldRow(placeholder: "Name, e.g. Work", text: $name,
                               systemImage: "folder.fill", tint: TZDesign.Illustration.mint)
                    TZFieldRow(placeholder: "Emoji (optional)", text: $emoji,
                               systemImage: "face.smiling", tint: TZDesign.Illustration.butter)
                } header: {
                    TZSectionHeader(title: "Group")
                }

                Section {
                    ForEach(appData.cities) { city in
                        TZCheckRow(
                            leading: city.emoji ?? CountryService.shared.flag(for: city.timeZoneId),
                            title: (city.personName ?? "").isEmpty ? city.name : "\(city.personName!) · \(city.name)",
                            isOn: selectedCityIDs.contains(city.id)
                        ) {
                            if selectedCityIDs.contains(city.id) {
                                selectedCityIDs.remove(city.id)
                            } else {
                                selectedCityIDs.insert(city.id)
                            }
                        }
                    }
                } header: {
                    TZSectionHeader(title: "Who's in it")
                }
            }
            .tzFormStyle()
            .navigationTitle(groupToEdit == nil ? "New group" : "Edit group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let finalEmoji = emoji.trimmingCharacters(in: .whitespacesAndNewlines)
                        let newGroup = CityGroup(
                            id: groupToEdit?.id ?? UUID(),
                            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                            emoji: finalEmoji.isEmpty ? nil : finalEmoji,
                            cityIDs: Array(selectedCityIDs)
                        )
                        if groupToEdit != nil {
                            appData.updateGroup(newGroup)
                        } else {
                            appData.addGroup(newGroup)
                        }
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if let group = groupToEdit {
                    name = group.name
                    emoji = group.emoji ?? ""
                    selectedCityIDs = Set(group.cityIDs)
                }
            }
        }
    }
}
