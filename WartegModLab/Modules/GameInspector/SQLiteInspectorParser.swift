import Foundation
import SQLite3

enum SQLiteInspectorParser {
    private static let maxSampleRowsPerTable = 100

    static func parse(
        fileURL: URL,
        fileData: Data? = nil,
        isSampleData: Bool = false
    ) throws -> InspectedDatasetResult {
        var db: OpaquePointer?
        let openFlags = SQLITE_OPEN_READONLY
        guard sqlite3_open_v2(fileURL.path, &db, openFlags, nil) == SQLITE_OK, let database = db else {
            let message = db.map { String(cString: sqlite3_errmsg($0)) } ?? "Unknown SQLite error"
            if let db { sqlite3_close(db) }
            throw InspectorError.sqliteOpenFailed(message)
        }
        defer { sqlite3_close(database) }

        let tableNames = try fetchTableNames(from: database)
        var tableSummaries: [SQLiteTableSummary] = []
        var rootNodes: [InspectorNode] = []
        var entries: [KeyValueEntry] = []

        for tableName in tableNames {
            let columns = try fetchColumns(for: tableName, from: database)
            let rowCount = try fetchRowCount(for: tableName, from: database)
            let rows = try fetchSampleRows(for: tableName, columns: columns, from: database, limit: maxSampleRowsPerTable)

            tableSummaries.append(SQLiteTableSummary(
                tableName: tableName,
                columns: columns,
                rowCount: rowCount,
                sampleRows: rows
            ))

            var rowNodes: [InspectorNode] = []
            for (rowIndex, rowDict) in rows.enumerated() {
                let rowNumber = rowIndex + 1
                var cellNodes: [InspectorNode] = []
                for column in columns {
                    let rawVal = rowDict[column] ?? "NULL"
                    let numeric = Double(rawVal)
                    let isNumeric = rawVal != "NULL" && numeric != nil && numeric?.isFinite == true
                    let typeLabel = rawVal == "NULL" ? "Null" : (isNumeric ? "Number" : "Text")
                    let path = "\(tableName).row[\(rowNumber)].\(column)"

                    entries.append(KeyValueEntry(
                        id: path,
                        path: path,
                        key: column,
                        rawValue: rawVal,
                        numericValue: isNumeric ? numeric : nil,
                        typeLabel: typeLabel
                    ))
                    cellNodes.append(InspectorNode(
                        id: path,
                        key: column,
                        valuePreview: isNumeric ? CurrencyFormatter.format(numeric!) : rawVal,
                        numericValue: isNumeric ? numeric : nil,
                        typeLabel: typeLabel,
                        children: nil
                    ))
                }
                rowNodes.append(InspectorNode(
                    id: "\(tableName).row[\(rowNumber)]",
                    key: "Row \(rowNumber)",
                    valuePreview: "\(columns.count) cols",
                    numericValue: nil,
                    typeLabel: "Row",
                    children: cellNodes
                ))
            }

            rootNodes.append(InspectorNode(
                id: "table.\(tableName)",
                key: tableName,
                valuePreview: "\(rowCount) rows • \(columns.count) cols",
                numericValue: nil,
                typeLabel: "Table",
                children: rowNodes
            ))
        }

        let rawBytes = (try? fileData ?? Data(contentsOf: fileURL)) ?? Data()
        return InspectedDatasetResult(
            fileName: fileURL.lastPathComponent,
            format: .sqlite,
            loadedAt: Date(),
            fileSizeBytes: rawBytes.count,
            sha256Digest: CryptoIntegrityService.sha256Hex(for: rawBytes),
            rootNodes: rootNodes,
            entries: entries,
            sqliteTables: tableSummaries,
            isSampleData: isSampleData
        )
    }

    private static func escapeIdentifier(_ name: String) -> String {
        let escaped = name.replacingOccurrences(of: "\"", with: "\"\"")
        return "\"\(escaped)\""
    }

    private static func fetchTableNames(from db: OpaquePointer) throws -> [String] {
        let sql = "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name;"
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            throw InspectorError.sqliteQueryFailed(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(statement) }

        var names: [String] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            if let cText = sqlite3_column_text(statement, 0) {
                names.append(String(cString: cText))
            }
        }
        return names
    }

    private static func fetchColumns(for tableName: String, from db: OpaquePointer) throws -> [String] {
        let sql = "PRAGMA table_info(\(escapeIdentifier(tableName)));"
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            throw InspectorError.sqliteQueryFailed(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(statement) }

        var columns: [String] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            if let cText = sqlite3_column_text(statement, 1) {
                columns.append(String(cString: cText))
            }
        }
        return columns
    }

    private static func fetchRowCount(for tableName: String, from db: OpaquePointer) throws -> Int {
        let sql = "SELECT COUNT(*) FROM \(escapeIdentifier(tableName));"
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            throw InspectorError.sqliteQueryFailed(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(statement) }

        if sqlite3_step(statement) == SQLITE_ROW {
            return Int(sqlite3_column_int64(statement, 0))
        }
        return 0
    }

    private static func fetchSampleRows(
        for tableName: String,
        columns: [String],
        from db: OpaquePointer,
        limit: Int
    ) throws -> [[String: String]] {
        let sql = "SELECT * FROM \(escapeIdentifier(tableName)) LIMIT \(limit);"
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            throw InspectorError.sqliteQueryFailed(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(statement) }

        var results: [[String: String]] = []
        let columnCount = Int(sqlite3_column_count(statement))

        while sqlite3_step(statement) == SQLITE_ROW {
            var row: [String: String] = [:]
            for idx in 0..<min(columnCount, columns.count) {
                let colType = sqlite3_column_type(statement, Int32(idx))
                let value: String
                switch colType {
                case SQLITE_INTEGER:
                    value = String(sqlite3_column_int64(statement, Int32(idx)))
                case SQLITE_FLOAT:
                    value = CurrencyFormatter.formatEditable(sqlite3_column_double(statement, Int32(idx)))
                case SQLITE_TEXT:
                    if let cStr = sqlite3_column_text(statement, Int32(idx)) {
                        value = String(cString: cStr)
                    } else {
                        value = ""
                    }
                case SQLITE_BLOB:
                    let byteCount = sqlite3_column_bytes(statement, Int32(idx))
                    value = "<BLOB \(byteCount) bytes>"
                default:
                    value = "NULL"
                }
                row[columns[idx]] = value
            }
            results.append(row)
        }
        return results
    }
}
