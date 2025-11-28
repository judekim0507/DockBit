//
//  HotkeyRecorderView.swift
//  DockBit
//
//  Created by Jude Kim on 2025-11-27
//

import AppKit
import SwiftUI

struct HotkeyRecorderView: View {
    @Binding var hotkey: KeyboardShortcut?
    @State private var isRecording = false

    var body: some View {
        HStack {
            Text("Hotkey:")
                .font(.headline)

            Spacer()

            HotkeyRecorderButton(
                hotkey: $hotkey,
                isRecording: $isRecording
            )

            if hotkey != nil {
                Button(action: {
                    hotkey = nil
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Clear hotkey")
            }
        }
    }
}

struct HotkeyRecorderButton: NSViewRepresentable {
    @Binding var hotkey: KeyboardShortcut?
    @Binding var isRecording: Bool

    func makeNSView(context: Context) -> NSButton {
        let button = NSButton()
        button.bezelStyle = .rounded
        button.target = context.coordinator
        button.action = #selector(Coordinator.buttonClicked)
        button.setContentHuggingPriority(.defaultHigh, for: .horizontal)
        updateButton(button)
        return button
    }

    func updateNSView(_ nsView: NSButton, context: Context) {
        updateButton(nsView)
        context.coordinator.parent = self
    }

    private func updateButton(_ button: NSButton) {
        if isRecording {
            button.title = "Press keys..."
            button.keyEquivalent = ""
        } else if let hotkey = hotkey {
            button.title = hotkey.displayString
            button.keyEquivalent = ""
        } else {
            button.title = "Record Shortcut"
            button.keyEquivalent = ""
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject {
        var parent: HotkeyRecorderButton
        private var monitor: Any?

        init(_ parent: HotkeyRecorderButton) {
            self.parent = parent
        }

        @objc func buttonClicked() {
            if parent.isRecording {
                stopRecording()
            } else {
                startRecording()
            }
        }

        private func startRecording() {
            parent.isRecording = true

            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
                let keyCode = Int(event.keyCode)
                let flags = event.modifierFlags

                var modifiers: [String] = []
                if flags.contains(.command) { modifiers.append("command") }
                if flags.contains(.option) { modifiers.append("option") }
                if flags.contains(.control) { modifiers.append("control") }
                if flags.contains(.shift) { modifiers.append("shift") }

                // Require at least one modifier
                guard !modifiers.isEmpty else {
                    return nil
                }

                // Convert keycode to string
                if let key = self.keyCodeToString(keyCode) {
                    let shortcut = KeyboardShortcut(key: key, modifiers: modifiers)
                    DispatchQueue.main.async {
                        self.parent.hotkey = shortcut
                        self.stopRecording()
                    }
                }

                return nil
            }
        }

        private func stopRecording() {
            if let monitor = monitor {
                NSEvent.removeMonitor(monitor)
                self.monitor = nil
            }
            parent.isRecording = false
        }

        private func keyCodeToString(_ keyCode: Int) -> String? {
            let keyMap: [Int: String] = [
                0: "a", 1: "s", 2: "d", 3: "f", 4: "h", 5: "g", 6: "z", 7: "x", 8: "c", 9: "v",
                11: "b", 12: "q", 13: "w", 14: "e", 15: "r", 16: "y", 17: "t",
                31: "o", 32: "u", 34: "i", 35: "p",
                37: "l", 38: "j", 40: "k",
                45: "n", 46: "m",
                18: "1", 19: "2", 20: "3", 21: "4", 23: "5", 22: "6", 26: "7", 28: "8", 25: "9",
                29: "0",
                126: "↑", 125: "↓", 123: "←", 124: "→",
                36: "return", 49: "space", 51: "delete", 53: "escape",
                122: "f1", 120: "f2", 99: "f3", 118: "f4", 96: "f5", 97: "f6", 98: "f7", 100: "f8",
                101: "f9", 109: "f10", 103: "f11", 111: "f12",
            ]
            return keyMap[keyCode]
        }
    }
}
