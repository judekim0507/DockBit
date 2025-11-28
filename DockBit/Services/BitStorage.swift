//
//  BitStorage.swift
//  DockBit
//
//  Created by Jude Kim on 2025-11-27
//

import Combine
import Foundation

class BitStorage: ObservableObject {
    static let shared = BitStorage()

    @Published var bits: [Bit] = []

    private let bitsKey = "saved_bits"

    init() {
        loadBits()
    }

    func loadBits() {
        guard let data = UserDefaults.standard.data(forKey: bitsKey),
            let decoded = try? JSONDecoder().decode([Bit].self, from: data)
        else {
            bits = []
            return
        }
        bits = decoded
    }

    func saveBits() {
        guard let encoded = try? JSONEncoder().encode(bits) else {
            return
        }
        UserDefaults.standard.set(encoded, forKey: bitsKey)
    }

    func addBit(_ bit: Bit) {
        bits.append(bit)
        saveBits()
    }

    func updateBit(_ bit: Bit) {
        if let index = bits.firstIndex(where: { $0.id == bit.id }) {
            bits[index] = bit
            saveBits()
        }
    }

    func deleteBit(_ bit: Bit) {
        bits.removeAll { $0.id == bit.id }
        saveBits()
    }

    func createBitFromCurrentDock(name: String) -> Bit {
        let currentApps = DockManager.shared.getCurrentDockApps()
        return Bit(name: name, apps: currentApps)
    }
}
