//
//  ApplyBitIntent.swift
//  DockBit
//
//  Created by Jude Kim on 2025-11-27
//

import AppIntents
import Foundation

struct ApplyBitIntent: AppIntent {
    static var title: LocalizedStringResource = "Apply Dock Bit"
    static var description = IntentDescription(
        "Apply a Dock configuration (Bit) to change your Dock apps")

    @Parameter(title: "Bit Name")
    var bitName: String

    func perform() async throws -> some IntentResult {
        let bits = BitStorage.shared.bits

        guard let bit = bits.first(where: { $0.name.lowercased() == bitName.lowercased() }) else {
            throw ApplyBitError.bitNotFound
        }

        do {
            try DockManager.shared.applyBit(bit)
            return .result(value: "Successfully applied \(bit.name)")
        } catch {
            throw ApplyBitError.failedToApply
        }
    }

    static var parameterSummary: some ParameterSummary {
        Summary("Apply \(\.$bitName)")
    }
}

enum ApplyBitError: Error, LocalizedError {
    case bitNotFound
    case failedToApply

    var errorDescription: String? {
        switch self {
        case .bitNotFound:
            return "Bit not found. Please check the name and try again."
        case .failedToApply:
            return "Failed to apply the Bit. Please try again."
        }
    }
}

struct ListBitsIntent: AppIntent {
    static var title: LocalizedStringResource = "List Dock Bits"
    static var description = IntentDescription("Get a list of all your Dock Bits")

    func perform() async throws -> some IntentResult & ReturnsValue<[String]> {
        let bits = BitStorage.shared.bits
        let bitNames = bits.map { $0.name }
        return .result(value: bitNames)
    }
}
