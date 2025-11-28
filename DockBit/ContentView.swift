//
//  ContentView.swift
//  DockBit
//
//  Created by Jude Kim on 2025-11-27.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var bitStorage = BitStorage.shared
    @State private var selectedBit: Bit?
    @State private var showingNewBitSheet = false
    @State private var showingEditSheet = false
    @State private var newBitName = ""

    var body: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("DockBit")
                        .font(.system(.title2, design: .rounded))
                        .fontWeight(.bold)
                    Spacer()
                }
                .padding()
                .background(Color(nsColor: .controlBackgroundColor))

                Divider()

                List(selection: $selectedBit) {
                    ForEach(bitStorage.bits) { bit in
                        BitRow(bit: bit)
                            .tag(bit)
                            .contextMenu {
                                Button("Edit") {
                                    selectedBit = bit
                                    showingEditSheet = true
                                }
                                Button("Delete", role: .destructive) {
                                    deleteBit(bit)
                                }
                            }
                    }
                }
                .listStyle(.sidebar)

                Divider()

                HStack {
                    Button(action: {
                        showingNewBitSheet = true
                    }) {
                        Image(systemName: "plus")
                    }
                    .buttonStyle(.borderless)
                    .help("Create new Bit")

                    Spacer()
                }
                .padding(8)
            }
        } detail: {
            if let bit = selectedBit {
                BitDetailView(bit: binding(for: bit))
            } else {
                VStack(spacing: 16) {
                    Image(systemName: "rectangle.stack")
                        .font(.system(size: 48))
                        .foregroundStyle(.secondary)
                    Text("Select a Bit")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                    Text("Choose a Bit from the sidebar to view and edit its apps")
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .sheet(isPresented: $showingNewBitSheet) {
            NewBitSheet(isPresented: $showingNewBitSheet)
        }
        .sheet(isPresented: $showingEditSheet) {
            if let bit = selectedBit {
                EditBitNameSheet(bit: binding(for: bit), isPresented: $showingEditSheet)
            }
        }
        .frame(minWidth: 700, minHeight: 500)
    }

    private func binding(for bit: Bit) -> Binding<Bit> {
        guard let index = bitStorage.bits.firstIndex(where: { $0.id == bit.id }) else {
            fatalError("Bit not found")
        }
        return $bitStorage.bits[index]
    }

    private func deleteBit(_ bit: Bit) {
        if selectedBit?.id == bit.id {
            selectedBit = nil
        }
        bitStorage.deleteBit(bit)
    }
}

struct BitRow: View {
    let bit: Bit

    var body: some View {
        HStack {
            Image(systemName: "square.stack.3d.up.fill")
                .foregroundStyle(.blue)
            VStack(alignment: .leading) {
                Text(bit.name)
                    .font(.headline)
                Text("\(bit.apps.count) apps")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    ContentView()
}
