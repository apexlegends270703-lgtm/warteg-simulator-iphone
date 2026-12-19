import Foundation
import SwiftData

enum BackupError: LocalizedError, Equatable {
    case integrityCheckFailed
    case invalidJSON(String)
    case invalidNumericPayload(String)

    var errorDescription: String? {
        switch self {
        case .integrityCheckFailed:
            return "Backup integrity check failed (SHA-256 mismatch). Restore aborted to prevent corrupted data."
        case .invalidJSON(let detail):
            return "JSON payload could not be decoded: \(detail)"
        case .invalidNumericPayload(let field):
            return "Imported JSON contains an invalid numeric value for '\(field)'."
        }
    }
}

enum BackupService {
    static func encodeSnapshotJSON(_ snapshot: EconomySnapshot) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(snapshot)
    }

    static func decodeSnapshotJSON(_ data: Data) throws -> EconomySnapshot {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let snapshot: EconomySnapshot
        do {
            snapshot = try decoder.decode(EconomySnapshot.self, from: data)
        } catch {
            throw BackupError.invalidJSON(error.localizedDescription)
        }

        // Validate domain constraints on all required numeric fields.
        for field in [EconomyField.cash, .bank, .income, .expenses] {
            let value = snapshot.value(for: field)
            guard NumericValidator.validateDomainValue(value, allowNegative: false) else {
                throw BackupError.invalidNumericPayload(field.jsonKey)
            }
        }
        return snapshot
    }

    @MainActor
    static func createBackup(
        for dataset: EconomyDataset,
        label: String? = nil,
        in context: ModelContext
    ) throws -> BackupRecord {
        let snapshot = dataset.toSnapshot()
        let jsonData = try encodeSnapshotJSON(snapshot)
        let digest = CryptoIntegrityService.sha256Hex(for: jsonData)
        let cleanedLabel = label?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let finalLabel = cleanedLabel.isEmpty
            ? "Backup • \(CurrencyFormatter.formatTimestamp(Date()))"
            : cleanedLabel

        let backup = BackupRecord(
            label: finalLabel,
            createdAt: Date(),
            payloadJSON: jsonData,
            sha256Digest: digest,
            datasetName: dataset.name,
            cashSnapshot: dataset.cash,
            bankSnapshot: dataset.bank,
            isTestData: dataset.isTestData
        )
        context.insert(backup)
        try context.save()
        return backup
    }

    static func verifyBackupIntegrity(_ backup: BackupRecord) -> Bool {
        CryptoIntegrityService.verify(data: backup.payloadJSON, expectedHexDigest: backup.sha256Digest)
    }

    @MainActor
    @discardableResult
    static func restoreBackup(
        _ backup: BackupRecord,
        into dataset: EconomyDataset,
        in context: ModelContext
    ) throws -> EconomySnapshot {
        guard verifyBackupIntegrity(backup) else {
            throw BackupError.integrityCheckFailed
        }

        let restoredSnapshot = try decodeSnapshotJSON(backup.payloadJSON)
        let previousSnapshot = dataset.toSnapshot()

        for field in [EconomyField.cash, .bank, .income, .expenses] {
            let oldVal = previousSnapshot.value(for: field)
            let newVal = restoredSnapshot.value(for: field)
            if abs(oldVal - newVal) > 0.0001 {
                let record = ModificationRecord(
                    timestamp: Date(),
                    fieldName: field.displayName,
                    fieldKey: field.jsonKey,
                    previousValue: oldVal,
                    newValue: newVal,
                    datasetName: restoredSnapshot.name,
                    note: "Restored from backup: \(backup.label)",
                    actionType: "restore"
                )
                context.insert(record)
            }
        }

        dataset.apply(snapshot: restoredSnapshot)
        try context.save()
        return restoredSnapshot
    }

    @MainActor
    @discardableResult
    static func importSnapshot(
        from data: Data,
        into dataset: EconomyDataset,
        sourceFileName: String,
        in context: ModelContext
    ) throws -> EconomySnapshot {
        var importedSnapshot = try decodeSnapshotJSON(data)
        if importedSnapshot.sourceLabel == "User-Authorized JSON Import" {
            importedSnapshot.sourceLabel = sourceFileName
        }

        let previousSnapshot = dataset.toSnapshot()
        for field in [EconomyField.cash, .bank, .income, .expenses] {
            let oldVal = previousSnapshot.value(for: field)
            let newVal = importedSnapshot.value(for: field)
            if abs(oldVal - newVal) > 0.0001 {
                let record = ModificationRecord(
                    timestamp: Date(),
                    fieldName: field.displayName,
                    fieldKey: field.jsonKey,
                    previousValue: oldVal,
                    newValue: newVal,
                    datasetName: importedSnapshot.name,
                    note: "Imported JSON file: \(sourceFileName)",
                    actionType: "import"
                )
                context.insert(record)
            }
        }

        dataset.apply(snapshot: importedSnapshot)
        try context.save()
        return importedSnapshot
    }

    @MainActor
    static func deleteBackup(_ backup: BackupRecord, in context: ModelContext) throws {
        context.delete(backup)
        try context.save()
    }
}
