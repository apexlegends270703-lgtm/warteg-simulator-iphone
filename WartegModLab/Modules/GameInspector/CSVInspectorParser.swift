import Foundation

enum CSVInspectorParser {
    static func parse(
        data: Data,
        fileName: String,
        isSampleData: Bool = false
    ) throws -> InspectedDatasetResult {
        guard let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) else {
            throw InspectorError.invalidCSV("File is not readable as UTF-8 or Latin-1 text.")
        }

        let rows = parseCSVRows(text)
        guard let header = rows.first, !header.isEmpty else {
            throw InspectorError.invalidCSV("CSV file contains no header row.")
        }

        let dataRows = Array(rows.dropFirst()).filter { !$0.allSatisfy { $0.trimmingCharacters(in: .whitespaces).isEmpty } }
        var entries: [KeyValueEntry] = []
        var rootNodes: [InspectorNode] = []

        for (rowIndex, row) in dataRows.enumerated() {
            let rowNumber = rowIndex + 1
            var children: [InspectorNode] = []

            for (colIndex, colName) in header.enumerated() {
                let cleanKey = colName.trimmingCharacters(in: .whitespacesAndNewlines)
                let cellValue = colIndex < row.count ? row[colIndex].trimmingCharacters(in: .whitespacesAndNewlines) : ""
                let path = "row[\(rowNumber)].\(cleanKey)"
                let numeric = Double(cellValue.replacingOccurrences(of: ",", with: ""))
                let isNumeric = numeric != nil && numeric?.isFinite == true
                let typeLabel = isNumeric ? "Number" : "String"

                entries.append(KeyValueEntry(
                    id: path,
                    path: path,
                    key: cleanKey,
                    rawValue: cellValue,
                    numericValue: isNumeric ? numeric : nil,
                    typeLabel: typeLabel
                ))
                children.append(InspectorNode(
                    id: path,
                    key: cleanKey,
                    valuePreview: isNumeric ? CurrencyFormatter.format(numeric!) : cellValue,
                    numericValue: isNumeric ? numeric : nil,
                    typeLabel: typeLabel,
                    children: nil
                ))
            }

            rootNodes.append(InspectorNode(
                id: "row[\(rowNumber)]",
                key: "Row \(rowNumber)",
                valuePreview: "\(children.count) columns",
                numericValue: nil,
                typeLabel: "Row",
                children: children
            ))
        }

        return InspectedDatasetResult(
            fileName: fileName,
            format: .csv,
            loadedAt: Date(),
            fileSizeBytes: data.count,
            sha256Digest: CryptoIntegrityService.sha256Hex(for: data),
            rootNodes: rootNodes,
            entries: entries,
            sqliteTables: [],
            isSampleData: isSampleData
        )
    }

    /// RFC-4180 aware CSV line parser handling quoted fields, escaped quotes (`""`), and CRLF/LF newlines.
    static func parseCSVRows(_ content: String) -> [[String]] {
        var rows: [[String]] = []
        var currentRow: [String] = []
        var currentField = ""
        var insideQuotes = false

        let chars = Array(content)
        var i = 0
        while i < chars.count {
            let char = chars[i]
            if char == "\"" {
                if insideQuotes && i + 1 < chars.count && chars[i + 1] == "\"" {
                    currentField.append("\"")
                    i += 1
                } else {
                    insideQuotes.toggle()
                }
            } else if char == "," && !insideQuotes {
                currentRow.append(currentField)
                currentField = ""
            } else if (char == "\n" || char == "\r") && !insideQuotes {
                if char == "\r" && i + 1 < chars.count && chars[i + 1] == "\n" {
                    i += 1
                }
                currentRow.append(currentField)
                currentField = ""
                if !currentRow.allSatisfy({ $0.isEmpty }) {
                    rows.append(currentRow)
                }
                currentRow = []
            } else {
                currentField.append(char)
            }
            i += 1
        }

        if !currentField.isEmpty || !currentRow.isEmpty {
            currentRow.append(currentField)
            if !currentRow.allSatisfy({ $0.isEmpty }) {
                rows.append(currentRow)
            }
        }

        return rows
    }
}
