//
//  HotkeyManager.swift
//  DockBit
//
//  Created by Jude Kim on 2025-11-27
//

import AppKit
import Carbon
import Combine
import Foundation

class HotkeyManager: ObservableObject {
    static let shared = HotkeyManager()

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    func startMonitoring() {
        // Request accessibility permissions
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        let accessEnabled = AXIsProcessTrustedWithOptions(options as CFDictionary)

        if !accessEnabled {
            print("DockBit: Accessibility permissions not granted")
            return
        }

        // Create event tap
        let eventMask = (1 << CGEventType.keyDown.rawValue)
        guard
            let eventTap = CGEvent.tapCreate(
                tap: .cgSessionEventTap,
                place: .headInsertEventTap,
                options: .defaultTap,
                eventsOfInterest: CGEventMask(eventMask),
                callback: { (proxy, type, event, refcon) -> Unmanaged<CGEvent>? in
                    let manager = Unmanaged<HotkeyManager>.fromOpaque(refcon!).takeUnretainedValue()
                    return manager.handleKeyEvent(proxy: proxy, type: type, event: event)
                },
                userInfo: Unmanaged.passUnretained(self).toOpaque()
            )
        else {
            print("DockBit: Failed to create event tap")
            return
        }

        self.eventTap = eventTap

        let runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, eventTap, 0)
        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: eventTap, enable: true)

        self.runLoopSource = runLoopSource

        print("DockBit: Hotkey monitoring started")
    }

    func stopMonitoring() {
        if let eventTap = eventTap {
            CGEvent.tapEnable(tap: eventTap, enable: false)
        }
        if let runLoopSource = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
        }
        print("DockBit: Hotkey monitoring stopped")
    }

    private func handleKeyEvent(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent)
        -> Unmanaged<CGEvent>?
    {
        guard type == .keyDown else {
            return Unmanaged.passRetained(event)
        }

        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        let flags = event.flags

        // Build modifiers array
        var modifiers: [String] = []
        if flags.contains(.maskCommand) { modifiers.append("command") }
        if flags.contains(.maskAlternate) { modifiers.append("option") }
        if flags.contains(.maskControl) { modifiers.append("control") }
        if flags.contains(.maskShift) { modifiers.append("shift") }

        // Convert keycode to character
        guard let key = keyCodeToString(Int(keyCode)) else {
            return Unmanaged.passRetained(event)
        }

        // Check if any Bit has this hotkey
        let bits = BitStorage.shared.bits
        for bit in bits {
            if let hotkey = bit.hotkey,
                hotkey.key.lowercased() == key.lowercased(),
                Set(hotkey.modifiers) == Set(modifiers)
            {

                print("DockBit: Hotkey triggered for Bit: \(bit.name)")

                // Apply the Bit
                DispatchQueue.main.async {
                    do {
                        try DockManager.shared.applyBit(bit)
                    } catch {
                        print("DockBit: Failed to apply bit: \(error)")
                    }
                }

                // Consume the event (don't pass it through)
                return nil
            }
        }

        return Unmanaged.passRetained(event)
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
