import Foundation
import Observation
import SwiftData

struct FieldChangePreview: Identifiable, Equatable, Sendable {
    let field: EconomyField
    let previousValue: Double
    let proposedValue: Double

    var id: String { field.id }
    var delta: Double { proposedValue - previousValue }
}

@Observable
@MainActor
final class ValueEditorViewModel {
    var cashInput: String = ""
    var bankInput: String = ""
    var incomeInput: String = ""
    var expensesInput: String = ""
    var searchQuery: String = ""
    var editNote: String = ""

    var currentSnapshot: EconomySnapshot = .defaultTestSnapshot
    var fieldErrors: [EconomyField: String] = [:]
    var statusMessage: String?
    var errorMessage: String?
    var isSaving: Bool = false

    private(set) var undoStack: [EconomySnapshot] = []

    var canUndo: Bool {
        !undoStack.isEmpty
    }

    var editableFields: [EconomyField] {
        [.cash, .bank, .income, .expenses]
    }

    func input(for field: EconomyField) -> String {
        switch field {
        case .cash: return cashInput
        case .bank: return bankInput
        case .income: return incomeInput
        case .expenses: return expensesInput
        case .totalAssets: return CurrencyFormatter.formatEditable(proposedTotalAssets)
        }
    }

    func setInput(_ newValue: String, for field: EconomyField) {
        switch field {
        case .cash: cashInput = newValue
        case .bank: bankInput = newValue
        case .income: incomeInput = newValue
        case .expenses: expensesInput = newValue
        case .totalAssets: return
        }
        validateField(field)
    }

    var proposedCash: Double {
        NumericValidator.validate(cashInput).value ?? currentSnapshot.cash
    }

    var proposedBank: Double {
        NumericValidator.validate(bankInput).value ?? currentSnapshot.bank
    }

    var proposedIncome: Double {
        NumericValidator.validate(incomeInput).value ?? currentSnapshot.income
    }

    var proposedExpenses: Double {
        NumericValidator.validate(expensesInput).value ?? currentSnapshot.expenses
    }

    var proposedTotalAssets: Double {
        proposedCash + proposedBank
    }

    var hasValidationErrors: Bool {
        !fieldErrors.isEmpty
    }

    var pendingChanges: [FieldChangePreview] {
        var changes: [FieldChangePreview] = []
        for field in editableFields {
            guard let parsed = NumericValidator.validate(input(for: field)).value else { continue }
            let previous = currentSnapshot.value(for: field)
            if abs(parsed - previous) > 0.0001 {
                changes.append(FieldChangePreview(field: field, previousValue: previous, proposedValue: parsed))
            }
        }
        return changes
    }

    var hasPendingChanges: Bool {
        !pendingChanges.isEmpty
    }

    var filteredFields: [EconomyField] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else {
            return EconomyField.allCases
        }
        return EconomyField.allCases.filter { field in
            let currentFormatted = CurrencyFormatter.formatEditable(currentSnapshot.value(for: field))
            let groupedFormatted = CurrencyFormatter.format(currentSnapshot.value(for: field)).lowercased()
            return field.displayName.lowercased().contains(query)
                || field.jsonKey.lowercased().contains(query)
                || currentFormatted.contains(query)
                || groupedFormatted.contains(query)
                || field.subtitle.lowercased().contains(query)
        }
    }

    func load(from context: ModelContext) {
        do {
            let dataset = try PersistenceController.ensureSeedDataset(in: context)
            loadCurrentValues(from: dataset)
            errorMessage = nil
        } catch {
            errorMessage = "Failed to load local test dataset: \(error.localizedDescription)"
        }
    }

    func loadCurrentValues(from dataset: EconomyDataset) {
        let snapshot = dataset.toSnapshot()
        currentSnapshot = snapshot
        cashInput = CurrencyFormatter.formatEditable(snapshot.cash)
        bankInput = CurrencyFormatter.formatEditable(snapshot.bank)
        incomeInput = CurrencyFormatter.formatEditable(snapshot.income)
        expensesInput = CurrencyFormatter.formatEditable(snapshot.expenses)
        fieldErrors.removeAll()
    }

    func validateField(_ field: EconomyField) {
        guard field.isEditable else { return }
        switch NumericValidator.validate(input(for: field)) {
        case .valid:
            fieldErrors.removeValue(forKey: field)
        case .invalid(let message):
            fieldErrors[field] = message
        }
    }

    @discardableResult
    func validateAll() -> Bool {
        fieldErrors.removeAll()
        for field in editableFields {
            validateField(field)
        }
        return fieldErrors.isEmpty
    }

    func adjustField(_ field: EconomyField, by delta: Double) {
        guard field.isEditable else { return }
        let baseValue = NumericValidator.validate(input(for: field)).value ?? currentSnapshot.value(for: field)
        let nextValue = max(0, baseValue + delta)
        setInput(CurrencyFormatter.formatEditable(nextValue), for: field)
    }

    func revertPendingInputs() {
        cashInput = CurrencyFormatter.formatEditable(currentSnapshot.cash)
        bankInput = CurrencyFormatter.formatEditable(currentSnapshot.bank)
        incomeInput = CurrencyFormatter.formatEditable(currentSnapshot.income)
        expensesInput = CurrencyFormatter.formatEditable(currentSnapshot.expenses)
        fieldErrors.removeAll()
        statusMessage = "Reverted unapplied edits."
        errorMessage = nil
    }

    @discardableResult
    func applyChanges(in context: ModelContext) -> Bool {
        statusMessage = nil
        errorMessage = nil

        guard validateAll() else {
            errorMessage = "Fix validation errors before applying changes."
            return false
        }

        let changes = pendingChanges
        guard !changes.isEmpty else {
            statusMessage = "No value changes detected."
            return false
        }

        isSaving = true
        defer { isSaving = false }

        do {
            let dataset = try PersistenceController.ensureSeedDataset(in: context)
            let previousSnapshot = dataset.toSnapshot()
            let trimmedNote = editNote.trimmingCharacters(in: .whitespacesAndNewlines)

            for change in changes {
                dataset.setValue(change.proposedValue, for: change.field)
                let record = ModificationRecord(
                    timestamp: Date(),
                    fieldName: change.field.displayName,
                    fieldKey: change.field.jsonKey,
                    previousValue: change.previousValue,
                    newValue: change.proposedValue,
                    datasetName: dataset.name,
                    note: trimmedNote.isEmpty ? "Edited in Value Editor (local test data)" : trimmedNote,
                    actionType: "edit"
                )
                context.insert(record)
            }

            dataset.updatedAt = Date()
            try context.save()

            undoStack.append(previousSnapshot)
            editNote = ""
            loadCurrentValues(from: dataset)
            statusMessage = "Applied \(changes.count) change(s) to local test dataset."
            return true
        } catch {
            errorMessage = "Could not persist changes: \(error.localizedDescription)"
            return false
        }
    }

    @discardableResult
    func applySingleField(_ field: EconomyField, value: Double, note: String = "", in context: ModelContext) -> Bool {
        guard field.isEditable else {
            errorMessage = "Total Assets is calculated automatically and cannot be edited directly."
            return false
        }
        guard NumericValidator.validateDomainValue(value, allowNegative: false) else {
            fieldErrors[field] = "Invalid numeric value."
            errorMessage = "Invalid numeric value for \(field.displayName)."
            return false
        }

        setInput(CurrencyFormatter.formatEditable(value), for: field)
        if !note.isEmpty {
            editNote = note
        }
        return applyChanges(in: context)
    }

    @discardableResult
    func undoLastChange(in context: ModelContext) -> Bool {
        statusMessage = nil
        errorMessage = nil

        guard let previousSnapshot = undoStack.popLast() else {
            statusMessage = "Nothing to undo."
            return false
        }

        do {
            let dataset = try PersistenceController.ensureSeedDataset(in: context)
            let beforeUndo = dataset.toSnapshot()

            for field in editableFields {
                let oldVal = beforeUndo.value(for: field)
                let restoredVal = previousSnapshot.value(for: field)
                if abs(oldVal - restoredVal) > 0.0001 {
                    let record = ModificationRecord(
                        timestamp: Date(),
                        fieldName: field.displayName,
                        fieldKey: field.jsonKey,
                        previousValue: oldVal,
                        newValue: restoredVal,
                        datasetName: dataset.name,
                        note: "Undo last edit in Value Editor",
                        actionType: "undo"
                    )
                    context.insert(record)
                }
            }

            dataset.apply(snapshot: previousSnapshot)
            try context.save()
            loadCurrentValues(from: dataset)
            statusMessage = "Last modification undone."
            return true
        } catch {
            undoStack.append(previousSnapshot)
            errorMessage = "Failed to undo modification: \(error.localizedDescription)"
            return false
        }
    }
}
