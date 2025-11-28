//
//  DockBitApp.swift
//  DockBit
//
//  Created by Jude Kim on 2025-11-27.
//

import SwiftUI

@main
struct DockBitApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // Menu bar app - no scenes needed
        WindowGroup {
            EmptyView()
        }
        .commands {
            CommandGroup(replacing: .newItem) { }
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var settingsWindow: NSWindow?
    private var eventMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Create the status item (menu bar icon)
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "rectangle.stack.fill", accessibilityDescription: "DockBit")
            button.action = #selector(togglePopover)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        // Create the popover with the main content
        popover = NSPopover()
        popover.contentSize = NSSize(width: 700, height: 500)
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: ContentView())

        // Add event monitor to close popover when clicking outside
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            if self?.popover.isShown == true {
                self?.popover.performClose(nil)
            }
        }

        // Start hotkey monitoring
        HotkeyManager.shared.startMonitoring()
    }

    @objc func togglePopover(_ sender: AnyObject?) {
        guard let button = statusItem.button else { return }

        // Check if it was a right-click
        if let event = NSApp.currentEvent, event.type == .rightMouseUp {
            showMenu()
            return
        }

        if popover.isShown {
            popover.performClose(sender)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    func showMenu() {
        let menu = NSMenu()

        // Add "Open DockBit" option
        menu.addItem(NSMenuItem(title: "Open DockBit", action: #selector(openMainWindow), keyEquivalent: ""))

        menu.addItem(NSMenuItem.separator())

        // Add quick access to Bits
        let bits = BitStorage.shared.bits
        if !bits.isEmpty {
            let bitsMenuItem = NSMenuItem(title: "Apply Bit", action: nil, keyEquivalent: "")
            let bitsSubmenu = NSMenu()

            for bit in bits {
                let bitItem = NSMenuItem(
                    title: bit.name + (bit.hotkey != nil ? " (\(bit.hotkey!.displayString))" : ""),
                    action: #selector(applyBitFromMenu(_:)),
                    keyEquivalent: ""
                )
                bitItem.representedObject = bit
                bitsSubmenu.addItem(bitItem)
            }

            bitsMenuItem.submenu = bitsSubmenu
            menu.addItem(bitsMenuItem)
            menu.addItem(NSMenuItem.separator())
        }

        menu.addItem(NSMenuItem.separator())

        // Add support/donate
        menu.addItem(NSMenuItem(title: "Support DockBit", action: #selector(openDonations), keyEquivalent: ""))

        // Add about
        menu.addItem(NSMenuItem(title: "About DockBit", action: #selector(openAbout), keyEquivalent: ""))

        menu.addItem(NSMenuItem.separator())

        // Add quit
        menu.addItem(NSMenuItem(title: "Quit DockBit", action: #selector(quit), keyEquivalent: "q"))

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc func openMainWindow() {
        if let button = statusItem.button {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    @objc func applyBitFromMenu(_ sender: NSMenuItem) {
        guard let bit = sender.representedObject as? Bit else { return }

        do {
            try DockManager.shared.applyBit(bit)
            showNotification(title: "Bit Applied", message: "Successfully applied \(bit.name)")
        } catch {
            showNotification(title: "Error", message: "Failed to apply \(bit.name)")
        }
    }

    @objc func openDonations() {
        if let url = URL(string: "https://buymeacoffee.com/yourusername") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc func openAbout() {
        NSApp.orderFrontStandardAboutPanel(nil)
    }

    @objc func quit() {
        NSApplication.shared.terminate(nil)
    }

    func showNotification(title: String, message: String) {
        let notification = NSUserNotification()
        notification.title = title
        notification.informativeText = message
        notification.soundName = NSUserNotificationDefaultSoundName
        NSUserNotificationCenter.default.deliver(notification)
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let eventMonitor = eventMonitor {
            NSEvent.removeMonitor(eventMonitor)
        }
        HotkeyManager.shared.stopMonitoring()
    }
}
