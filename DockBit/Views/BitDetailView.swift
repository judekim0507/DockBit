//
//  BitDetailView.swift
//  DockBit
//
//  Created by Jude Kim on 2025-11-27
//

import SwiftUI
import UniformTypeIdentifiers

struct BitDetailView: View {
    @Binding var bit: Bit
    @State private var showingAppPicker = false
    @State private var showingAbout = false
    @State private var isApplying = false
    @State private var draggingApp: DockApp?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading) {
                    Text(bit.name)
                        .font(.title)
                        .fontWeight(.bold)
                    Text("\(bit.apps.count) apps in this Bit")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button(action: applyBit) {
                    HStack {
                        if isApplying {
                            ProgressView()
                                .scaleEffect(0.7)
                                .frame(width: 16, height: 16)
                        } else {
                            Image(systemName: "arrow.down.circle.fill")
                        }
                        Text("Apply")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(bit.apps.isEmpty || isApplying)
                .help("Apply this Bit to your Dock")
            }
            .padding()

            Divider()

            HotkeyRecorderView(
                hotkey: Binding(
                    get: { bit.hotkey },
                    set: { newHotkey in
                        bit.hotkey = newHotkey
                        BitStorage.shared.updateBit(bit)
                    }
                )
            )
            .padding(.horizontal)
            .padding(.vertical, 12)

            Divider()

            if bit.apps.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "app.dashed")
                        .font(.system(size: 48))
                        .foregroundStyle(.secondary)
                    Text("No apps yet")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                    Text("Add apps to this Bit to get started")
                        .foregroundStyle(.tertiary)

                    Button(action: { showingAppPicker = true }) {
                        Label("Add Apps", systemImage: "plus")
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVGrid(
                        columns: [
                            GridItem(.adaptive(minimum: 100, maximum: 120))
                        ], spacing: 16
                    ) {
                        ForEach(bit.apps) { app in
                            AppGridItem(app: app) {
                                removeApp(app)
                            }
                            .opacity(draggingApp?.id == app.id ? 0.0 : 1.0)
                            .onDrag(
                                {
                                    draggingApp = app
                                    return NSItemProvider(object: app.id.uuidString as NSString)
                                },
                                preview: {
                                    AppIconView(appPath: app.path)
                                        .frame(width: 64, height: 64)
                                }
                            )
                            .onDrop(
                                of: [.text],
                                delegate: AppDropDelegate(
                                    app: app,
                                    apps: $bit.apps,
                                    draggingApp: $draggingApp,
                                    onDrop: {
                                        BitStorage.shared.updateBit(bit)
                                        // Delay clearing draggingApp to allow drop animation to complete
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                                            draggingApp = nil
                                        }
                                    }
                                ))
                        }
                    }
                    .padding()
                }

                Divider()

                HStack {
                    Button(action: { showingAppPicker = true }) {
                        Label("Add Apps", systemImage: "plus")
                    }

                    Spacer()

                    Button(action: { showingAbout = true }) {
                        Label("About", systemImage: "info.circle")
                    }
                }
                .padding()
            }
        }
        .sheet(isPresented: $showingAppPicker) {
            AppPickerView(bit: $bit)
        }
        .sheet(isPresented: $showingAbout) {
            AboutSheet()
        }
    }

    private func removeApp(_ app: DockApp) {
        bit.apps.removeAll { $0.id == app.id }
        BitStorage.shared.updateBit(bit)
    }

    private func applyBit() {
        isApplying = true
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try DockManager.shared.applyBit(bit)
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    isApplying = false
                }
            } catch {
                DispatchQueue.main.async {
                    isApplying = false
                }
                print("Error applying bit: \(error)")
            }
        }
    }
}

struct AppGridItem: View {
    let app: DockApp
    let onRemove: () -> Void

    @State private var isHovering = false

    var body: some View {
        VStack(spacing: 8) {
            ZStack(alignment: .topTrailing) {
                AppIconView(appPath: app.path)
                    .frame(width: 64, height: 64)

                if isHovering {
                    Button(action: onRemove) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(.white, .red)
                    }
                    .buttonStyle(.plain)
                    .offset(x: 8, y: -8)
                }
            }

            Text(app.name)
                .font(.caption)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(height: 30)
        }
        .frame(width: 100)
        .onHover { hovering in
            isHovering = hovering
        }
    }
}

struct AppIconView: View {
    let appPath: String

    var body: some View {
        let image = NSWorkspace.shared.icon(forFile: appPath)
        Image(nsImage: image)
            //    .resizable() // Removed resizable to keep original quality if possible, but aspect ratio fit is usually needed.
            // Actually, for the preview we want it to look exactly like the icon.
            // Let's keep it simple for now and just reuse the view but maybe ensure it's high quality.
            // The issue with low res might be due to the default drag image generation.
            // Providing a custom preview usually fixes this.
            .resizable()
            .aspectRatio(contentMode: .fit)
    }
}

struct AppDropDelegate: DropDelegate {
    let app: DockApp
    @Binding var apps: [DockApp]
    @Binding var draggingApp: DockApp?
    let onDrop: () -> Void

    func dropEntered(info: DropInfo) {
        guard let draggingApp = draggingApp,
            draggingApp.id != app.id,
            let from = apps.firstIndex(where: { $0.id == draggingApp.id }),
            let to = apps.firstIndex(where: { $0.id == app.id })
        else { return }

        if apps[to].id != draggingApp.id {
            withAnimation(.default) {
                apps.move(fromOffsets: IndexSet(integer: from), toOffset: to > from ? to + 1 : to)
            }
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal {
        return DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        // draggingApp = nil // Moved to onDrop closure with delay
        onDrop()
        return true
    }

    func validateDrop(info: DropInfo) -> Bool {
        return draggingApp != nil
    }
}
