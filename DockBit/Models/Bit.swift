//
//  Bit.swift
//  DockBit
//
//  Created by Jude Kim on 2025-11-27
//

import Foundation

struct KeyboardShortcut: Codable, Hashable {
    var key: String
    var modifiers: [String]

    var displayString: String {
        let modifierSymbols = modifiers.map { modifier -> String in
            switch modifier {
            case "command": return "⌘"
            case "option": return "⌥"
            case "control": return "⌃"
            case "shift": return "⇧"
            default: return modifier
            }
        }
        return (modifierSymbols + [key.uppercased()]).joined()
    }
}

struct Bit: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var apps: [DockApp]
    var hotkey: KeyboardShortcut?

    init(id: UUID = UUID(), name: String, apps: [DockApp] = [], hotkey: KeyboardShortcut? = nil) {
        self.id = id
        self.name = name
        self.apps = apps
        self.hotkey = hotkey
    }
}
