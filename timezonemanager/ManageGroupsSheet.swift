import SwiftUI

struct ManageGroupsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var storeManager: StoreManager
    @ObservedObject var viewModel: TimezoneViewModel
    @State private var groupToEdit: CityGroup?
    @State private var showCreateGroup = false

    var body: some View {
        NavigationStack {
            List {
                if viewModel.groups.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "folder.badge.plus")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary)
                        Text("No Groups Yet")
                            .font(.headline)
                        Text("Create groups like 'Work' or 'Family' to organize your cities.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.vertical, 32)
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(viewModel.groups) { group in
                        Button {
                            groupToEdit = group
                        } label: {
                            HStack {
                                Text(group.emoji ?? "📁")
                                Text(group.name)
                                    .foregroundColor(.primary)
                                Spacer()
                                Text("\(group.cityIDs.count) cities")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .onDelete { offsets in
                        for offset in offsets {
                            viewModel.deleteGroup(id: viewModel.groups[offset].id)
                        }
                    }
                }
            }
            .navigationTitle("Manage Groups")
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
                }
            }
            .sheet(isPresented: $showCreateGroup) {
                GroupFormSheet(viewModel: viewModel, groupToEdit: nil)
            }
            .sheet(item: $groupToEdit) { group in
                GroupFormSheet(viewModel: viewModel, groupToEdit: group)
            }
        }
    }
}

struct GroupFormSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: TimezoneViewModel
    var groupToEdit: CityGroup?
    
    @State private var name: String = ""
    @State private var emoji: String = ""
    @State private var selectedCityIDs: Set<UUID> = []
    
    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Group Info")) {
                    TextField("Group Name (e.g. Work)", text: $name)
                    TextField("Emoji (optional)", text: $emoji)
                }
                
                Section(header: Text("Cities")) {
                    ForEach(viewModel.cities) { city in
                        Button {
                            if selectedCityIDs.contains(city.id) {
                                selectedCityIDs.remove(city.id)
                            } else {
                                selectedCityIDs.insert(city.id)
                            }
                        } label: {
                            HStack {
                                Text(city.emoji ?? CountryService.shared.flag(for: city.timeZoneId))
                                Text(city.name)
                                    .foregroundColor(.primary)
                                Spacer()
                                if selectedCityIDs.contains(city.id) {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle(groupToEdit == nil ? "New Group" : "Edit Group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let finalEmoji = emoji.trimmingCharacters(in: .whitespacesAndNewlines)
                        var newGroup = CityGroup(
                            id: groupToEdit?.id ?? UUID(),
                            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                            emoji: finalEmoji.isEmpty ? nil : finalEmoji,
                            cityIDs: Array(selectedCityIDs)
                        )
                        if groupToEdit != nil {
                            viewModel.updateGroup(newGroup)
                        } else {
                            viewModel.addGroup(newGroup)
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
