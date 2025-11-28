//
//  AppPickerView.swift
//  DockBit
//
//  Created by Jude Kim on 2025-11-27
//

import SwiftUI

struct AppPickerView: View {
    @Binding var bit: Bit
    @Environment(\.dismiss) var dismiss

    @State private var availableApps: [DockApp] = []
    @State private var searchText = ""
    @State private var selectedApps: Set<UUID> = []

    var filteredApps: [DockApp] {
        let appsNotInBit = availableApps.filter { app in
            !bit.apps.contains(where: { $0.bundleIdentifier == app.bundleIdentifier })
        }

        if searchText.isEmpty {
            return appsNotInBit
        }
        return appsNotInBit.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Add Apps")
                    .font(.title2)
                    .fontWeight(.bold)

                Spacer()
            }
            .padding()

            Divider()

            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Search apps", text: $searchText)
                    .textFieldStyle(.plain)
            }
            .padding(8)
            .background(Color(nsColor: .controlBackgroundColor))
            .cornerRadius(6)
            .padding()

            if availableApps.isEmpty {
                VStack(spacing: 16) {
                    ProgressView()
                    Text("Loading applications...")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if filteredApps.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "app.dashed")
                        .font(.system(size: 48))
                        .foregroundStyle(.secondary)
                    Text(searchText.isEmpty ? "All apps added" : "No apps found")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(filteredApps) { app in
                    AppPickerRow(app: app, isSelected: selectedApps.contains(app.id))
                        .onTapGesture {
                            toggleApp(app)
                        }
                }
            }

            Divider()

            HStack {
                Text("\(selectedApps.count) selected")
                    .foregroundStyle(.secondary)

                Spacer()

                Button("Add Selected") {
                    addSelectedApps()
                }
                .disabled(selectedApps.isEmpty)
            }
            .padding()
        }
        .frame(width: 600, height: 500)
        .onAppear {
            loadApps()
        }
    }

    private func loadApps() {
        DispatchQueue.global(qos: .userInitiated).async {
            let apps = DockManager.shared.getInstalledApplications()
            DispatchQueue.main.async {
                self.availableApps = apps
            }
        }
    }

    private func toggleApp(_ app: DockApp) {
        if selectedApps.contains(app.id) {
            selectedApps.remove(app.id)
        } else {
            selectedApps.insert(app.id)
        }
    }

    private func addSelectedApps() {
        let appsToAdd = availableApps.filter { selectedApps.contains($0.id) }
        bit.apps.append(contentsOf: appsToAdd)
        BitStorage.shared.updateBit(bit)
        selectedApps.removeAll()
        dismiss()
    }
}

struct AppPickerRow: View {
    let app: DockApp
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 12) {
            AppIconView(appPath: app.path)
                .frame(width: 32, height: 32)

            Text(app.name)
                .font(.body)

            Spacer()

            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.blue)
            } else {
                Image(systemName: "circle")
                    .foregroundStyle(.secondary)
            }
        }
        .contentShape(Rectangle())
    }
}
