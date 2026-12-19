import Foundation
import Observation

enum InspectorTabMode: String, CaseIterable, Identifiable, Sendable {
    case keyValue = "Key-Value"
    case structure = "Structure"
    case numericSearch = "Numbers"
    case compare = "Compare"

    var id: String { rawValue }
}

@Observable
@MainActor
final class GameInspectorViewModel {
    var currentInspection: InspectedDatasetResult?
    var baselineInspection: InspectedDatasetResult?
    var selectedMode: InspectorTabMode = .keyValue
    var keySearchQuery: String = ""
    var numericSearchQuery: String = ""
    var minNumericFilter: String = ""
    var maxNumericFilter: String = ""
    var isLoading: Bool = false
    var errorMessage: String?
    var statusMessage: String?

    var filteredKeyValueEntries: [KeyValueEntry] {
        guard let currentInspection else { return [] }
        let query = keySearchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return currentInspection.entries }
        return currentInspection.entries.filter { entry in
            entry.path.lowercased().contains(query)
                || entry.key.lowercased().contains(query)
                || entry.rawValue.lowercased().contains(query)
        }
    }

    var filteredNumericEntries: [KeyValueEntry] {
        guard let currentInspection else { return [] }
        let query = numericSearchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let minVal = NumericValidator.validate(minNumericFilter, allowNegative: true).value
        let maxVal = NumericValidator.validate(maxNumericFilter, allowNegative: true).value

        return currentInspection.numericEntries.filter { entry in
            guard let num = entry.numericValue else { return false }
            if let minVal, num < minVal { return false }
            if let maxVal, num > maxVal { return false }
            if !query.isEmpty {
                let rawMatches = entry.rawValue.lowercased().contains(query)
                let pathMatches = entry.path.lowercased().contains(query)
                let formattedMatches = CurrencyFormatter.format(num).lowercased().contains(query)
                return rawMatches || pathMatches || formattedMatches
            }
            return true
        }
    }

    var comparisonDiffs: [ComparisonDiffItem] {
        guard let baseline = baselineInspection, let current = currentInspection else {
            return []
        }
        return Self.compare(before: baseline, after: current)
    }

    func importFile(from url: URL) {
        isLoading = true
        errorMessage = nil
        statusMessage = nil

        let didStartAccess = url.startAccessingSecurityScopedResource()
        defer {
            if didStartAccess {
                url.stopAccessingSecurityScopedResource()
            }
            isLoading = false
        }

        do {
            let ext = url.pathExtension.lowercased()
            let parsed: InspectedDatasetResult
            switch ext {
            case "json":
                let data = try Data(contentsOf: url)
                parsed = try JSONInspectorParser.parse(data: data, fileName: url.lastPathComponent, isSampleData: false)
            case "csv":
                let data = try Data(contentsOf: url)
                parsed = try CSVInspectorParser.parse(data: data, fileName: url.lastPathComponent, isSampleData: false)
            case "sqlite", "sqlite3", "db":
                parsed = try SQLiteInspectorParser.parse(fileURL: url, isSampleData: false)
            default:
                throw InspectorError.unsupportedFormat(ext.isEmpty ? "unknown" : ext)
            }

            currentInspection = parsed
            statusMessage = "Loaded \(parsed.format.rawValue) file: \(parsed.fileName)"
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadBundledSampleJSON() {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let fallbackJSON = """
        {
          "datasetLabel": "Warteg Economy Test Dataset",
          "isTestData": true,
          "cash": 5000,
          "bank": 25000,
          "income": 1000,
          "expenses": 500,
          "total_assets": 30000,
          "categories": {
            "revenue": { "rice_plates": 650, "beverages": 200, "takeaway_orders": 150 },
            "costs": { "ingredients": 300, "utilities": 120, "packaging": 80 }
          }
        }
        """

        do {
            let data: Data
            if let url = Bundle.main.url(forResource: "sample_warteg_economy", withExtension: "json"),
               let loaded = try? Data(contentsOf: url) {
                data = loaded
            } else {
                data = Data(fallbackJSON.utf8)
            }

            currentInspection = try JSONInspectorParser.parse(
                data: data,
                fileName: "sample_warteg_economy.json (TEST DATA)",
                isSampleData: true
            )
            statusMessage = "Loaded bundled sample JSON (test data)."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadBundledSampleCSV() {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let fallbackCSV = """
        day,category,cash,bank,income,expenses,notes
        1,TEST_DATA_BASELINE,5000,25000,1000,500,"Initial authorized local test baseline"
        2,TEST_DATA_SIMULATION,5500,25000,1150,650,"Simulated lunch rush study"
        3,TEST_DATA_SIMULATION,6100,25500,1300,700,"Simulated beverage add-on scenario"
        """

        do {
            let data: Data
            if let url = Bundle.main.url(forResource: "sample_warteg_ledger", withExtension: "csv"),
               let loaded = try? Data(contentsOf: url) {
                data = loaded
            } else {
                data = Data(fallbackCSV.utf8)
            }

            currentInspection = try CSVInspectorParser.parse(
                data: data,
                fileName: "sample_warteg_ledger.csv (TEST DATA)",
                isSampleData: true
            )
            statusMessage = "Loaded bundled sample CSV (test data)."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func captureBaseline() {
        guard let currentInspection else { return }
        baselineInspection = currentInspection
        statusMessage = "Captured baseline from \(currentInspection.fileName) for comparison."
    }

    func compareWithLocalDataset(_ dataset: EconomyDataset) {
        let snapshot = dataset.toSnapshot()
        guard let jsonData = try? BackupService.encodeSnapshotJSON(snapshot),
              let localResult = try? JSONInspectorParser.parse(
                data: jsonData,
                fileName: "Active Local Dataset (TEST DATA)",
                isSampleData: dataset.isTestData
              ) else {
            errorMessage = "Could not serialize local dataset for comparison."
            return
        }

        if currentInspection == nil {
            currentInspection = localResult
        } else {
            baselineInspection = localResult
            selectedMode = .compare
            statusMessage = "Comparing against active local dataset."
        }
    }

    func clearInspection() {
        currentInspection = nil
        baselineInspection = nil
        statusMessage = nil
        errorMessage = nil
    }

    static func compare(
        before: InspectedDatasetResult,
        after: InspectedDatasetResult
    ) -> [ComparisonDiffItem] {
        var beforeMap: [String: String] = [:]
        for entry in before.entries {
            beforeMap[entry.path] = entry.rawValue
        }

        var afterMap: [String: String] = [:]
        for entry in after.entries {
            afterMap[entry.path] = entry.rawValue
        }

        let allPaths = Set(beforeMap.keys).union(afterMap.keys).sorted()
        return allPaths.map { path in
            let oldVal = beforeMap[path]
            let newVal = afterMap[path]
            let kind: DiffKind
            if oldVal == nil && newVal != nil {
                kind = .added
            } else if oldVal != nil && newVal == nil {
                kind = .removed
            } else if oldVal != newVal {
                kind = .modified
            } else {
                kind = .unchanged
            }
            return ComparisonDiffItem(path: path, beforeValue: oldVal, afterValue: newVal, kind: kind)
        }
    }
}
