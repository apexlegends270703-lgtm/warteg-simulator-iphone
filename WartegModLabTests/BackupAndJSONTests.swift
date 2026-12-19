import SwiftData
import XCTest
@testable import WartegModLab

@MainActor
final class BackupAndJSONTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext!

    override func setUpWithError() throws {
        container = try PersistenceController.makeContainer(inMemory: true)
        context = container.mainContext
        try PersistenceController.ensureSeedDataset(in: context)
    }

    override func tearDownWithError() throws {
        container = nil
        context = nil
    }

    func testJSONExportAndFullImportRoundTrip() throws {
        let dataset = try PersistenceController.ensureSeedDataset(in: context)
        dataset.cash = 7777
        dataset.bank = 33333
        let jsonData = try BackupService.encodeSnapshotJSON(dataset.toSnapshot())

        let decoded = try BackupService.decodeSnapshotJSON(jsonData)
        XCTAssertEqual(decoded.cash, 7777, accuracy: 0.001)
        XCTAssertEqual(decoded.bank, 33333, accuracy: 0.001)
        XCTAssertEqual(decoded.totalAssets, 41110, accuracy: 0.001)

        // Verify raw JSON explicitly contains required `total_assets` key
        let object = try JSONSerialization.jsonObject(with: jsonData) as? [String: Any]
        XCTAssertEqual(object?["total_assets"] as? Double ?? 0, 41110, accuracy: 0.001)
    }

    func testMinimalSpecJSONImportWorks() throws {
        let minimalJSON = """
        {
          "cash": 5000,
          "bank": 25000,
          "income": 1000,
          "expenses": 500
        }
        """
        let dataset = try PersistenceController.ensureSeedDataset(in: context)
        let imported = try BackupService.importSnapshot(
            from: Data(minimalJSON.utf8),
            into: dataset,
            sourceFileName: "spec_sample.json",
            in: context
        )
        XCTAssertEqual(imported.cash, 5000, accuracy: 0.001)
        XCTAssertEqual(imported.bank, 25000, accuracy: 0.001)
        XCTAssertEqual(dataset.totalAssets, 30000, accuracy: 0.001)
    }

    func testInvalidJSONImportThrowsError() {
        let badJSON = Data("{ not valid json".utf8)
        XCTAssertThrowsError(try BackupService.decodeSnapshotJSON(badJSON))

        let negativeJSON = Data("""
        { "cash": -50, "bank": 100, "income": 10, "expenses": 5 }
        """.utf8)
        XCTAssertThrowsError(try BackupService.decodeSnapshotJSON(negativeJSON))
    }

    func testBackupCreateVerifyRestoreAndDelete() throws {
        let dataset = try PersistenceController.ensureSeedDataset(in: context)
        let backup = try BackupService.createBackup(for: dataset, label: "Baseline Backup", in: context)

        XCTAssertTrue(BackupService.verifyBackupIntegrity(backup))
        XCTAssertEqual(backup.sha256Digest.count, 64)

        // Mutate dataset, then restore backup
        dataset.cash = 99999
        dataset.bank = 100
        try context.save()

        try BackupService.restoreBackup(backup, into: dataset, in: context)
        XCTAssertEqual(dataset.cash, 5000, accuracy: 0.001)
        XCTAssertEqual(dataset.bank, 25000, accuracy: 0.001)

        // Delete backup
        try BackupService.deleteBackup(backup, in: context)
        let remaining = try context.fetch(FetchDescriptor<BackupRecord>())
        XCTAssertTrue(remaining.isEmpty)
    }

    func testCorruptedBackupFailsIntegrityCheckAndAbortsRestore() throws {
        let dataset = try PersistenceController.ensureSeedDataset(in: context)
        let backup = try BackupService.createBackup(for: dataset, label: "Tamper Test", in: context)

        // Tamper with payload
        backup.payloadJSON = Data("""
        { "cash": 999999, "bank": 999999, "income": 1, "expenses": 1 }
        """.utf8)

        XCTAssertFalse(BackupService.verifyBackupIntegrity(backup))
        XCTAssertThrowsError(try BackupService.restoreBackup(backup, into: dataset, in: context)) { error in
            XCTAssertEqual(error as? BackupError, .integrityCheckFailed)
        }
        XCTAssertEqual(dataset.cash, 5000, accuracy: 0.001)
    }
}
