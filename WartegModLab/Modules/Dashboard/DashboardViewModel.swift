import Foundation
import Observation
import SwiftData

@Observable
@MainActor
final class DashboardViewModel {
    private let integrationProvider: GameDataIntegrationProvider

    var datasetName: String = "Warteg Economy (Test Data)"
    var cash: Double = 0
    var bank: Double = 0
    var income: Double = 0
    var expenses: Double = 0
    var isTestData: Bool = true
    var dataSourceStatus: DataSourceState = .authorizedTestDataset(name: "Warteg Economy (Test Data)")
    var lastModificationField: String?
    var lastModificationDelta: Double?
    var lastModificationDate: Date?
    var totalModifications: Int = 0
    var totalBackups: Int = 0
    var appHealthStatus: AppHealthStatus = .initial
    var integrationMessage: String = DefaultIntegrationService.unavailableMessage
    var isLoading: Bool = false
    var errorMessage: String?

    var totalAssets: Double {
        cash + bank
    }

    var netCashFlow: Double {
        income - expenses
    }

    var cashShare: Double {
        guard totalAssets > 0 else { return 0.5 }
        return min(max(cash / totalAssets, 0), 1)
    }

    var liquidityRatio: Double {
        guard expenses > 0 else { return totalAssets > 0 ? totalAssets : 0 }
        return cash / expenses
    }

    init(integrationProvider: GameDataIntegrationProvider = DefaultIntegrationService()) {
        self.integrationProvider = integrationProvider
        self.integrationMessage = integrationProvider.directIntegrationStatusMessage
    }

    func refresh(context: ModelContext) {
        isLoading = true
        errorMessage = nil

        do {
            let dataset = try PersistenceController.ensureSeedDataset(in: context)
            datasetName = dataset.name
            cash = dataset.cash
            bank = dataset.bank
            income = dataset.income
            expenses = dataset.expenses
            isTestData = dataset.isTestData
            dataSourceStatus = dataset.isTestData
                ? .authorizedTestDataset(name: dataset.name)
                : .importedUserExport(filename: dataset.sourceLabel)

            let historyDescriptor = FetchDescriptor<ModificationRecord>(
                sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
            )
            let records = try context.fetch(historyDescriptor)
            totalModifications = records.count
            if let latest = records.first {
                lastModificationField = latest.fieldName
                lastModificationDelta = latest.delta
                lastModificationDate = latest.timestamp
            } else {
                lastModificationField = nil
                lastModificationDelta = nil
                lastModificationDate = nil
            }

            let backups = try context.fetch(FetchDescriptor<BackupRecord>())
            totalBackups = backups.count
            let integritySummary = evaluateBackupIntegrity(backups)

            let healthLevel: HealthLevel
            if integritySummary.corruptedCount > 0 {
                healthLevel = .warning
            } else {
                healthLevel = .healthy
            }

            appHealthStatus = AppHealthStatus(
                level: healthLevel,
                storageStatus: "SwiftData active • \(totalModifications) audit records",
                backupIntegritySummary: integritySummary.message,
                sandboxModeLabel: integrationProvider.isDirectIntegrationAvailable
                    ? "Direct provider connected"
                    : "Sandbox compliant • Local dataset only",
                checkedAt: Date()
            )
            integrationMessage = integrationProvider.directIntegrationStatusMessage
        } catch {
            errorMessage = "Unable to load dashboard metrics: \(error.localizedDescription)"
            appHealthStatus = AppHealthStatus(
                level: .degraded,
                storageStatus: "SwiftData read error",
                backupIntegritySummary: "Verification skipped",
                sandboxModeLabel: "Sandbox compliant",
                checkedAt: Date()
            )
        }

        isLoading = false
    }

    private func evaluateBackupIntegrity(_ backups: [BackupRecord]) -> (corruptedCount: Int, message: String) {
        guard !backups.isEmpty else {
            return (0, "No local backups created yet")
        }
        var corrupted = 0
        for backup in backups {
            if !CryptoIntegrityService.verify(data: backup.payloadJSON, expectedHexDigest: backup.sha256Digest) {
                corrupted += 1
            }
        }
        if corrupted == 0 {
            return (0, "\(backups.count) backup(s) verified via SHA-256")
        } else {
            return (corrupted, "\(corrupted) of \(backups.count) backup(s) failed SHA-256 check")
        }
    }
}
