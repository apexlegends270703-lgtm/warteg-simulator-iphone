import Foundation
import SwiftData

enum PersistenceController {
    static let schema = Schema([
        EconomyDataset.self,
        ModificationRecord.self,
        BackupRecord.self
    ])

    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    @MainActor
    @discardableResult
    static func ensureSeedDataset(in context: ModelContext) throws -> EconomyDataset {
        let descriptor = FetchDescriptor<EconomyDataset>(
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )
        if let existing = try context.fetch(descriptor).first {
            return existing
        }

        let seed = EconomySnapshot.defaultTestSnapshot
        let dataset = EconomyDataset(
            id: seed.id,
            name: seed.name,
            cash: seed.cash,
            bank: seed.bank,
            income: seed.income,
            expenses: seed.expenses,
            isTestData: true,
            sourceLabel: seed.sourceLabel,
            createdAt: Date(),
            updatedAt: Date()
        )
        context.insert(dataset)
        try context.save()
        return dataset
    }
}
