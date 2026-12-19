import Foundation

enum JSONInspectorParser {
    static func parse(
        data: Data,
        fileName: String,
        isSampleData: Bool = false
    ) throws -> InspectedDatasetResult {
        let jsonObject: Any
        do {
            jsonObject = try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
        } catch {
            throw InspectorError.invalidJSON(error.localizedDescription)
        }

        var flatEntries: [KeyValueEntry] = []
        let rootNode = buildNode(
            key: "root",
            path: "$",
            value: jsonObject,
            entries: &flatEntries
        )

        let rootNodes: [InspectorNode]
        if let children = rootNode.children, !children.isEmpty {
            rootNodes = children
        } else {
            rootNodes = [rootNode]
        }

        return InspectedDatasetResult(
            fileName: fileName,
            format: .json,
            loadedAt: Date(),
            fileSizeBytes: data.count,
            sha256Digest: CryptoIntegrityService.sha256Hex(for: data),
            rootNodes: rootNodes,
            entries: flatEntries,
            sqliteTables: [],
            isSampleData: isSampleData
        )
    }

    private static func buildNode(
        key: String,
        path: String,
        value: Any,
        entries: inout [KeyValueEntry]
    ) -> InspectorNode {
        if let dict = value as? [String: Any] {
            let sortedKeys = dict.keys.sorted()
            let children = sortedKeys.map { childKey in
                let childPath = path == "$" ? childKey : "\(path).\(childKey)"
                return buildNode(
                    key: childKey,
                    path: childPath,
                    value: dict[childKey] as Any,
                    entries: &entries
                )
            }
            return InspectorNode(
                id: path,
                key: key,
                valuePreview: "{\(sortedKeys.count) keys}",
                numericValue: nil,
                typeLabel: "Object",
                children: children
            )
        }

        if let array = value as? [Any] {
            let children = array.enumerated().map { index, element in
                let childPath = "\(path)[\(index)]"
                return buildNode(
                    key: "[\(index)]",
                    path: childPath,
                    value: element,
                    entries: &entries
                )
            }
            return InspectorNode(
                id: path,
                key: key,
                valuePreview: "[\(array.count) items]",
                numericValue: nil,
                typeLabel: "Array",
                children: children
            )
        }

        if let number = value as? NSNumber {
            if CFGetTypeID(number) == CFBooleanGetTypeID() {
                let boolString = number.boolValue ? "true" : "false"
                entries.append(KeyValueEntry(
                    id: path,
                    path: path,
                    key: key,
                    rawValue: boolString,
                    numericValue: nil,
                    typeLabel: "Bool"
                ))
                return InspectorNode(
                    id: path,
                    key: key,
                    valuePreview: boolString,
                    numericValue: nil,
                    typeLabel: "Bool",
                    children: nil
                )
            } else {
                let doubleValue = number.doubleValue
                let stringValue = CurrencyFormatter.formatEditable(doubleValue)
                entries.append(KeyValueEntry(
                    id: path,
                    path: path,
                    key: key,
                    rawValue: stringValue,
                    numericValue: doubleValue.isFinite ? doubleValue : nil,
                    typeLabel: "Number"
                ))
                return InspectorNode(
                    id: path,
                    key: key,
                    valuePreview: CurrencyFormatter.format(doubleValue),
                    numericValue: doubleValue.isFinite ? doubleValue : nil,
                    typeLabel: "Number",
                    children: nil
                )
            }
        }

        if let stringValue = value as? String {
            let parsedNumeric = Double(stringValue.trimmingCharacters(in: .whitespacesAndNewlines))
            entries.append(KeyValueEntry(
                id: path,
                path: path,
                key: key,
                rawValue: stringValue,
                numericValue: parsedNumeric?.isFinite == true ? parsedNumeric : nil,
                typeLabel: "String"
            ))
            return InspectorNode(
                id: path,
                key: key,
                valuePreview: "\"\(stringValue)\"",
                numericValue: parsedNumeric?.isFinite == true ? parsedNumeric : nil,
                typeLabel: "String",
                children: nil
            )
        }

        entries.append(KeyValueEntry(
            id: path,
            path: path,
            key: key,
            rawValue: "null",
            numericValue: nil,
            typeLabel: "Null"
        ))
        return InspectorNode(
            id: path,
            key: key,
            valuePreview: "null",
            numericValue: nil,
            typeLabel: "Null",
            children: nil
        )
    }
}
