//
//  DockManager.swift
//  DockBit
//
//  Created by Jude Kim on 2025-11-27
//

import AppKit
import Combine
import Foundation

class DockManager: ObservableObject {
    static let shared = DockManager()

    private let dockPlistPath = NSHomeDirectory() + "/Library/Preferences/com.apple.dock.plist"

    func getInstalledApplications() -> [DockApp] {
        var apps: [DockApp] = []
        let fileManager = FileManager.default

        let applicationPaths = [
            "/Applications",
            NSHomeDirectory() + "/Applications",
        ]

        for appPath in applicationPaths {
            guard let contents = try? fileManager.contentsOfDirectory(atPath: appPath) else {
                continue
            }

            for item in contents where item.hasSuffix(".app") {
                let fullPath = appPath + "/" + item

                if let bundle = Bundle(path: fullPath),
                    let bundleIdentifier = bundle.bundleIdentifier
                {
                    let appName = item.replacingOccurrences(of: ".app", with: "")
                    let app = DockApp(
                        name: appName,
                        bundleIdentifier: bundleIdentifier,
                        path: fullPath
                    )
                    apps.append(app)
                }
            }
        }

        return apps.sorted { $0.name < $1.name }
    }

    func applyBit(_ bit: Bit) throws {
        print("DockBit: Starting to apply bit with \(bit.apps.count) apps")

        // Step 1: Read the entire dock preferences
        let readTask = Process()
        readTask.executableURL = URL(fileURLWithPath: "/usr/bin/defaults")
        readTask.arguments = ["export", "com.apple.dock", "-"]

        let readPipe = Pipe()
        readTask.standardOutput = readPipe

        do {
            try readTask.run()
            readTask.waitUntilExit()
        } catch {
            print("DockBit: Failed to read dock preferences: \(error)")
            throw DockError.failedToReadPlist
        }

        let readData = readPipe.fileHandleForReading.readDataToEndOfFile()

        guard
            var dockPrefs = try? PropertyListSerialization.propertyList(
                from: readData, options: [], format: nil) as? [String: Any]
        else {
            print("DockBit: Failed to parse dock preferences")
            throw DockError.failedToReadPlist
        }

        print("DockBit: Successfully read dock preferences")

        // Step 2: Build the new persistent-apps array
        var persistentApps: [[String: Any]] = []

        for app in bit.apps {
            // Convert path to file:// URL format
            var urlString = app.path
            if !urlString.hasPrefix("file://") {
                urlString = "file://" + urlString
            }
            if !urlString.hasSuffix("/") {
                urlString += "/"
            }

            let tileData: [String: Any] = [
                "tile-data": [
                    "file-data": [
                        "_CFURLString": urlString,
                        "_CFURLStringType": 15,
                    ]
                ],
                "tile-type": "file-tile",
            ]
            persistentApps.append(tileData)
        }

        // Update the dock preferences with new persistent-apps
        dockPrefs["persistent-apps"] = persistentApps
        print("DockBit: Updated persistent-apps array")

        // Step 3: Write back the modified preferences
        guard
            let plistData = try? PropertyListSerialization.data(
                fromPropertyList: dockPrefs, format: .xml, options: 0)
        else {
            print("DockBit: Failed to serialize preferences")
            throw DockError.failedToWritePlist
        }

        let writeTask = Process()
        writeTask.executableURL = URL(fileURLWithPath: "/usr/bin/defaults")
        writeTask.arguments = ["import", "com.apple.dock", "-"]

        let writePipe = Pipe()
        writeTask.standardInput = writePipe
        let errorPipe = Pipe()
        writeTask.standardError = errorPipe

        do {
            try writeTask.run()
            writePipe.fileHandleForWriting.write(plistData)
            try? writePipe.fileHandleForWriting.close()
            writeTask.waitUntilExit()
        } catch {
            print("DockBit: Failed to write dock preferences: \(error)")
            throw DockError.failedToWritePlist
        }

        if writeTask.terminationStatus != 0 {
            let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
            let errorString = String(data: errorData, encoding: .utf8) ?? "Unknown error"
            print("DockBit: Write failed with exit code \(writeTask.terminationStatus)")
            print("DockBit: Error: \(errorString)")
            throw DockError.failedToWritePlist
        }

        print("DockBit: Successfully wrote dock preferences")

        // Force sync preferences
        CFPreferencesAppSynchronize("com.apple.dock" as CFString)

        // Wait a bit for the system to flush the preferences
        Thread.sleep(forTimeInterval: 0.3)

        restartDock()
        print("DockBit: Restarted Dock")
    }

    func restartDock() {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/killall")
        task.arguments = ["Dock"]
        try? task.run()
        task.waitUntilExit()
    }

    func getCurrentDockApps() -> [DockApp] {
        // Step 1: Read the plist using defaults and pipe through plutil to convert to XML
        let script = """
            /usr/bin/defaults export com.apple.dock - | /usr/bin/plutil -extract persistent-apps xml1 -o - -
            """

        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/sh")
        task.arguments = ["-c", script]

        let pipe = Pipe()
        task.standardOutput = pipe
        let errorPipe = Pipe()
        task.standardError = errorPipe

        print("DockBit: Running command: \(script)")

        do {
            try task.run()
            task.waitUntilExit()
        } catch {
            print("DockBit: Failed to launch command: \(error)")
            return []
        }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()

        if task.terminationStatus != 0 {
            let errorString = String(data: errorData, encoding: .utf8) ?? "Unknown error"
            let outputString = String(data: data, encoding: .utf8) ?? ""
            print("DockBit: Command failed!")
            print("DockBit: Error: \(errorString)")
            print("DockBit: Output: \(outputString)")
            print("DockBit: Exit code: \(task.terminationStatus)")
            return []
        }

        print("DockBit: Successfully read \(data.count) bytes")

        // Try to parse as property list
        do {
            let plist = try PropertyListSerialization.propertyList(
                from: data, options: [], format: nil)
            print("DockBit: Parsed plist type: \(type(of: plist))")

            guard let persistentApps = plist as? [[String: Any]] else {
                print("DockBit: Plist is not an array of dictionaries. Type: \(type(of: plist))")
                if let str = String(data: data, encoding: .utf8) {
                    print("DockBit: Raw data: \(str.prefix(500))")
                }
                return []
            }

            print("DockBit: Found \(persistentApps.count) dock items")
            var apps: [DockApp] = []

            for (index, appData) in persistentApps.enumerated() {
                print("DockBit: Processing item \(index + 1)")

                guard let tileData = appData["tile-data"] as? [String: Any] else {
                    print("DockBit: No tile-data in item \(index + 1)")
                    continue
                }

                guard let fileData = tileData["file-data"] as? [String: Any] else {
                    print("DockBit: No file-data in item \(index + 1)")
                    continue
                }

                guard let urlString = fileData["_CFURLString"] as? String else {
                    print("DockBit: No _CFURLString in item \(index + 1)")
                    continue
                }

                var path: String = urlString

                // Convert file:// URL to path
                if let url = URL(string: urlString) {
                    path = url.path
                } else if urlString.hasPrefix("file://") {
                    path = urlString.replacingOccurrences(of: "file://", with: "")
                }

                // Remove trailing slash if present
                if path.hasSuffix("/") {
                    path = String(path.dropLast())
                }

                print("DockBit: Item \(index + 1) path: \(path)")

                if let bundle = Bundle(path: path),
                    let bundleIdentifier = bundle.bundleIdentifier
                {
                    let appName = (path as NSString).lastPathComponent.replacingOccurrences(
                        of: ".app", with: "")
                    let app = DockApp(
                        name: appName,
                        bundleIdentifier: bundleIdentifier,
                        path: path
                    )
                    apps.append(app)
                    print("DockBit: ✓ Added app: \(appName)")
                } else {
                    print("DockBit: ✗ Failed to load bundle at: \(path)")
                }
            }

            print("DockBit: Successfully added \(apps.count) apps")
            return apps

        } catch {
            print("DockBit: Failed to parse plist: \(error)")
            if let str = String(data: data, encoding: .utf8) {
                print("DockBit: Raw data: \(str.prefix(500))")
            }
            return []
        }
    }
}

enum DockError: Error {
    case failedToReadPlist
    case failedToWritePlist
}
