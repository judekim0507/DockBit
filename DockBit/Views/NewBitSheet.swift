//
//  NewBitSheet.swift
//  DockBit
//
//  Created by Jude Kim on 2025-11-27
//

import SwiftUI

struct NewBitSheet: View {
    @Binding var isPresented: Bool
    @State private var bitName = ""
    @State private var createFromCurrent = false

    var body: some View {
        VStack(spacing: 20) {
            Text("Create New Bit")
                .font(.title2)
                .fontWeight(.bold)

            VStack(alignment: .leading, spacing: 8) {
                Text("Bit Name")
                    .font(.headline)
                TextField("e.g., Study, Work, Gaming", text: $bitName)
                    .textFieldStyle(.roundedBorder)
            }

            Toggle("Copy apps from current Dock", isOn: $createFromCurrent)

            HStack {
                Button("Cancel") {
                    isPresented = false
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button("Create") {
                    createBit()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(bitName.isEmpty)
            }
        }
        .padding()
        .frame(width: 400)
    }

    private func createBit() {
        let newBit: Bit
        if createFromCurrent {
            newBit = BitStorage.shared.createBitFromCurrentDock(name: bitName)
        } else {
            newBit = Bit(name: bitName)
        }
        BitStorage.shared.addBit(newBit)
        isPresented = false
    }
}

struct EditBitNameSheet: View {
    @Binding var bit: Bit
    @Binding var isPresented: Bool
    @State private var bitName = ""

    var body: some View {
        VStack(spacing: 20) {
            Text("Edit Bit Name")
                .font(.title2)
                .fontWeight(.bold)

            VStack(alignment: .leading, spacing: 8) {
                Text("Bit Name")
                    .font(.headline)
                TextField("Bit name", text: $bitName)
                    .textFieldStyle(.roundedBorder)
            }

            HStack {
                Button("Cancel") {
                    isPresented = false
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button("Save") {
                    saveBit()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(bitName.isEmpty)
            }
        }
        .padding()
        .frame(width: 400)
        .onAppear {
            bitName = bit.name
        }
    }

    private func saveBit() {
        bit.name = bitName
        BitStorage.shared.updateBit(bit)
        isPresented = false
    }
}
