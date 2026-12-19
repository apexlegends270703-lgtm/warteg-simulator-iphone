import Foundation
import Observation
import SwiftData

@Observable
@MainActor
final class BackupManagerViewModel {
    var backups: [BackupRecord] = []
    var integrityStatusByID: [UUID: Bool] = [:]
    var customBackupLabel: String = ""
    var exportDocument: JSONExportDocument?
    var statusMessage: String?
    var errorMessage: String?

    func load(from context: ModelContext) {
        do {
            let descriptor = FetchDescriptor<BackupRecord>(
                sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
            )
            backups = try context.fetch(descriptor)
            verifyAll()
            errorMessage = nil
        } catch {
            errorMessage = "Failed to load backups: \(error.localizedDescription)"
        }
    }

    func createBackup(in context: ModelContext) {
        statusMessage = nil
        errorMessage = nil
        do {
            let dataset = try PersistenceController.ensureSeedDataset(in: context)
            let backup = try BackupService.createBackup(
                for: dataset,
                label: customBackupLabel,
                in: context
            )
            customBackupLabel = ""
            statusMessage = "Created backup '\(backup.label)' (SHA-256: \(backup.shortDigest)…)."
            load(from: context)
        } catch {
            errorMessage = "Could not create backup: \(error.localizedDescription)"
        }
    }

    func verifyAll() {
        var map: [UUID: Bool] = [:]
        for backup in backups {
            map[backup.id] = BackupService.verifyBackupIntegrity(backup)
        }
        integrityStatusByID = map
    }

    func restore(_ backup: BackupRecord, in context: ModelContext) {
        statusMessage = nil
        errorMessage = nil
        do {
            let dataset = try PersistenceController.ensureSeedDataset(in: context)
            _ = try BackupService.restoreBackup(backup, into: dataset, in: context)
            statusMessage = "Restored dataset from '\(backup.label)'."
            load(from: context)
        } catch {
            errorMessage = error.localizedDescription
            verifyAll()
        }
    }

    func delete(_ backup: BackupRecord, in context: ModelContext) {
        statusMessage = nil
        errorMessage = nil
        do {
            let name = backup.label
            try BackupService.deleteBackup(backup, in: context)
            statusMessage = "Deleted backup '\(name)'."
            load(from: context)
        } catch {
            errorMessage = "Failed to delete backup: \(error.localizedDescription)"
        }
    }

    func prepareExportDocument(from context: ModelContext) -> JSONExportDocument? {
        statusMessage = nil
        errorMessage = nil
        do {
            let dataset = try PersistenceController.ensureSeedDataset(in: context)
            let jsonData = try BackupService.encodeSnapshotJSON(dataset.toSnapshot())
            let doc = JSONExportDocument(data: jsonData)
            exportDocument = doc
            return doc
        } catch {
            errorMessage = "Failed to prepare JSON export: \(error.localizedDescription)"
            return nil
        }
    }

    func importJSON(from url: URL, in context: ModelContext) {
        statusMessage = nil
        errorMessage = nil
        let didStartAccess = url.startAccessingSecurityScopedResource()
        defer {
            if didStartAccess {
                url.stopAccessingSecurityScopedResource()
            }
        }

        do {
            let data = try Data(contentsOf: url)
            let dataset = try PersistenceController.ensureSeedDataset(in: context)
            _ = try BackupService.importSnapshot(
                from: data,
                into: dataset,
                sourceFileName: url.lastPathComponent,
                in: context
            )
            statusMessage = "Imported JSON dataset from '\(url.lastPathComponent)'."
            load(from: context)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
