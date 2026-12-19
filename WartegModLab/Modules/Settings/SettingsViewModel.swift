import Foundation
import Observation
import SwiftData

@Observable
@MainActor
final class SettingsViewModel {
    private let integrationProvider: GameDataIntegrationProvider

    var channels: [IntegrationChannelStatus] = []
    var integrationMessage: String = DefaultIntegrationService.unavailableMessage
    var targetAppName: String = "Original Warteg Simulator (App Store)"
    var statusMessage: String?
    var errorMessage: String?

    init(integrationProvider: GameDataIntegrationProvider = DefaultIntegrationService()) {
        self.integrationProvider = integrationProvider
        self.integrationMessage = integrationProvider.directIntegrationStatusMessage
        self.targetAppName = integrationProvider.targetApplicationName
        self.channels = integrationProvider.evaluateChannels()
    }

    var appVersion: String {
        let shortVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(shortVersion) (\(buildNumber))"
    }

    func resetTestDataset(in context: ModelContext) {
        statusMessage = nil
        errorMessage = nil
        do {
            let dataset = try PersistenceController.ensureSeedDataset(in: context)
            let previous = dataset.toSnapshot()
            let seed = EconomySnapshot.defaultTestSnapshot

            for field in [EconomyField.cash, .bank, .income, .expenses] {
                let oldVal = previous.value(for: field)
                let newVal = seed.value(for: field)
                if abs(oldVal - newVal) > 0.0001 {
                    context.insert(ModificationRecord(
                        timestamp: Date(),
                        fieldName: field.displayName,
                        fieldKey: field.jsonKey,
                        previousValue: oldVal,
                        newValue: newVal,
                        datasetName: seed.name,
                        note: "Reset local test dataset to baseline defaults",
                        actionType: "reset"
                    ))
                }
            }

            dataset.apply(snapshot: seed)
            try context.save()
            statusMessage = "Local test dataset reset to defaults (Cash: 5,000, Bank: 25,000)."
        } catch {
            errorMessage = "Failed to reset test dataset: \(error.localizedDescription)"
        }
    }

    func clearHistory(in context: ModelContext) {
        statusMessage = nil
        errorMessage = nil
        do {
            let records = try context.fetch(FetchDescriptor<ModificationRecord>())
            for record in records {
                context.delete(record)
            }
            try context.save()
            statusMessage = "Cleared \(records.count) modification history entry(ies)."
        } catch {
            errorMessage = "Failed to clear history: \(error.localizedDescription)"
        }
    }
}
