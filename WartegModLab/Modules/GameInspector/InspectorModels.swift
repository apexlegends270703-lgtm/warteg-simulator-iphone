import Foundation
import UniformTypeIdentifiers

enum InspectedFileFormat: String, Codable, CaseIterable, Sendable {
    case json = "JSON"
    case csv = "CSV"
    case sqlite = "SQLite"
}

enum InspectorError: LocalizedError, Equatable {
    case unsupportedFormat(String)
    case invalidJSON(String)
    case invalidCSV(String)
    case sqliteOpenFailed(String)
    case sqliteQueryFailed(String)
    case accessDenied

    var errorDescription: String? {
        switch self {
        case .unsupportedFormat(let ext):
            return "Unsupported file format '\(ext)'. Choose a JSON, CSV, or SQLite database file."
        case .invalidJSON(let detail):
            return "Unable to parse JSON file: \(detail)"
        case .invalidCSV(let detail):
            return "Unable to parse CSV file: \(detail)"
        case .sqliteOpenFailed(let detail):
            return "Unable to open SQLite database in read-only mode: \(detail)"
        case .sqliteQueryFailed(let detail):
            return "SQLite inspection query failed: \(detail)"
        case .accessDenied:
            return "Permission denied for the selected file."
        }
    }
}

struct InspectorNode: Identifiable, Hashable, Sendable {
    let id: String
    let key: String
    let valuePreview: String
    let numericValue: Double?
    let typeLabel: String
    let children: [InspectorNode]?

    var isContainer: Bool {
        guard let children else { return false }
        return !children.isEmpty
    }
}

struct KeyValueEntry: Identifiable, Equatable, Sendable {
    let id: String
    let path: String
    let key: String
    let rawValue: String
    let numericValue: Double?
    let typeLabel: String
}

struct SQLiteTableSummary: Identifiable, Equatable, Sendable {
    let id: String
    let tableName: String
    let columns: [String]
    let rowCount: Int
    let sampleRows: [[String: String]]

    init(tableName: String, columns: [String], rowCount: Int, sampleRows: [[String: String]]) {
        self.id = tableName
        self.tableName = tableName
        self.columns = columns
        self.rowCount = rowCount
        self.sampleRows = sampleRows
    }
}

enum DiffKind: String, Sendable {
    case added = "ADDED"
    case removed = "REMOVED"
    case modified = "MODIFIED"
    case unchanged = "SAME"
}

struct ComparisonDiffItem: Identifiable, Equatable, Sendable {
    let id: String
    let path: String
    let beforeValue: String?
    let afterValue: String?
    let kind: DiffKind

    init(path: String, beforeValue: String?, afterValue: String?, kind: DiffKind) {
        self.id = path
        self.path = path
        self.beforeValue = beforeValue
        self.afterValue = afterValue
        self.kind = kind
    }
}

struct InspectedDatasetResult: Equatable, Sendable {
    let fileName: String
    let format: InspectedFileFormat
    let loadedAt: Date
    let fileSizeBytes: Int
    let sha256Digest: String
    let rootNodes: [InspectorNode]
    let entries: [KeyValueEntry]
    let sqliteTables: [SQLiteTableSummary]
    let isSampleData: Bool

    var shortDigest: String {
        String(sha256Digest.prefix(12))
    }

    var numericEntries: [KeyValueEntry] {
        entries.filter { $0.numericValue != nil }
    }
}

extension UTType {
    static var sqliteDatabase: UTType {
        UTType(filenameExtension: "sqlite") ?? .data
    }

    static var sqlite3Database: UTType {
        UTType(filenameExtension: "sqlite3") ?? .data
    }

    static var genericDatabase: UTType {
        UTType(filenameExtension: "db") ?? .data
    }
}
