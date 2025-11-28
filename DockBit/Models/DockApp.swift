//
//  DockApp.swift
//  DockBit
//
//  Created by Jude Kim on 2025-11-27
//

import Foundation

struct DockApp: Identifiable, Codable, Hashable {
    let id: UUID
    let name: String
    let bundleIdentifier: String
    let path: String

    init(id: UUID = UUID(), name: String, bundleIdentifier: String, path: String) {
        self.id = id
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.path = path
    }
}
