import Foundation
import Observation
import SwiftData

enum HistoryFilterAction: String, CaseIterable, Identifiable, Sendable {
    case all = "All"
    case edit = "Edits"
    case undo = "Undo"
    case restore = "Restore"
    case imported = "Import"

    var id: String { rawValue }

    var actionTypeMatch: String? {
        switch self {
        case .all: return nil
        case .edit: return "edit"
        case .undo: return "undo"
        case .restore: return "restore"
        case .imported: return "import"
        }
    }
}

@Observable
@MainActor
final class HistoryViewModel {
    var records: [ModificationRecord] = []
    var searchQuery: String = ""
    var selectedFilter: HistoryFilterAction = .all
    var statusMessage: String?
    var errorMessage: String?

    var filteredRecords: [ModificationRecord] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return records.filter { record in
            if let match = selectedFilter.actionTypeMatch, record.actionType != match {
                return false
            }
            if !query.isEmpty {
                return record.fieldName.lowercased().contains(query)
                    || record.fieldKey.lowercased().contains(query)
                    || record.note.lowercased().contains(query)
                    || record.datasetName.lowercased().contains(query)
            }
            return true
        }
    }

    func load(from context: ModelContext) {
        do {
            let descriptor = FetchDescriptor<ModificationRecord>(
                sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
            )
            records = try context.fetch(descriptor)
            errorMessage = nil
        } catch {
            errorMessage = "Unable to load modification history: \(error.localizedDescription)"
        }
    }

    func revertRecord(_ record: ModificationRecord, in context: ModelContext) {
        guard let field = EconomyField(rawValue: record.fieldKey), field.isEditable else {
            errorMessage = "Field '\(record.fieldName)' cannot be reverted directly."
            return
        }

        do {
            let dataset = try PersistenceController.ensureSeedDataset(in: context)
            let currentVal = dataset.value(for: field)
            dataset.setValue(record.previousValue, for: field)

            let revertEntry = ModificationRecord(
                timestamp: Date(),
                fieldName: field.displayName,
                fieldKey: field.jsonKey,
                previousValue: currentVal,
                newValue: record.previousValue,
                datasetName: dataset.name,
                note: "Reverted from history entry",
                actionType: "undo"
            )
            context.insert(revertEntry)
            try context.save()
            statusMessage = "Reverted \(field.displayName) to \(CurrencyFormatter.format(record.previousValue))."
            load(from: context)
        } catch {
            errorMessage = "Failed to revert field: \(error.localizedDescription)"
        }
    }

    func clearAllHistory(in context: ModelContext) {
        do {
            for record in records {
                context.delete(record)
            }
            try context.save()
            statusMessage = "Cleared modification history."
            load(from: context)
        } catch {
            errorMessage = "Failed to clear history: \(error.localizedDescription)"
        }
    }
}
