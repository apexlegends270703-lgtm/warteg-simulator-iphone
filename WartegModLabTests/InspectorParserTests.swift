import SQLite3
import XCTest
@testable import WartegModLab

final class InspectorParserTests: XCTestCase {
    func testJSONInspectorParserBuildsTreeAndNumericEntries() throws {
        let json = """
        {
          "cash": 5000,
          "bank": 25000,
          "isTestData": true,
          "meta": { "income": 1000, "note": "sample" }
        }
        """
        let result = try JSONInspectorParser.parse(data: Data(json.utf8), fileName: "test.json", isSampleData: true)
        XCTAssertEqual(result.format, .json)
        XCTAssertEqual(result.numericEntries.count, 3)
        XCTAssertTrue(result.entries.contains { $0.path == "meta.income" && $0.numericValue == 1000 })
        XCTAssertTrue(result.entries.contains { $0.path == "isTestData" && $0.typeLabel == "Bool" })
    }

    func testCSVInspectorParserHandlesQuotedFields() throws {
        let csv = """
        day,cash,notes
        1,5000,"Baseline, test dataset"
        2,6250,"Second ""quoted"" entry"
        """
        let result = try CSVInspectorParser.parse(data: Data(csv.utf8), fileName: "ledger.csv", isSampleData: true)
        XCTAssertEqual(result.format, .csv)
        XCTAssertEqual(result.rootNodes.count, 2)
        XCTAssertTrue(result.entries.contains { $0.path == "row[1].notes" && $0.rawValue == "Baseline, test dataset" })
        XCTAssertTrue(result.entries.contains { $0.path == "row[2].cash" && $0.numericValue == 6250 })
    }

    func testSQLiteInspectorParserReadsAuthorizedDatabaseReadOnly() throws {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("warteg_test_\(UUID().uuidString).sqlite")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        var db: OpaquePointer?
        XCTAssertEqual(sqlite3_open(tempURL.path, &db), SQLITE_OK)
        XCTAssertNotNil(db)

        let setupSQL = """
        CREATE TABLE economy (id INTEGER PRIMARY KEY, cash REAL, bank REAL, label TEXT);
        INSERT INTO economy (id, cash, bank, label) VALUES (1, 5000, 25000, 'TEST_DATA');
        INSERT INTO economy (id, cash, bank, label) VALUES (2, 7500, 26000, 'SIMULATION');
        """
        XCTAssertEqual(sqlite3_exec(db, setupSQL, nil, nil, nil), SQLITE_OK)
        sqlite3_close(db)

        let result = try SQLiteInspectorParser.parse(fileURL: tempURL, isSampleData: true)
        XCTAssertEqual(result.format, .sqlite)
        XCTAssertEqual(result.sqliteTables.count, 1)
        XCTAssertEqual(result.sqliteTables[0].tableName, "economy")
        XCTAssertEqual(result.sqliteTables[0].rowCount, 2)
        XCTAssertTrue(result.entries.contains { $0.path == "economy.row[1].cash" && $0.numericValue == 5000 })
        XCTAssertTrue(result.entries.contains { $0.path == "economy.row[2].bank" && $0.numericValue == 26000 })
    }

    @MainActor
    func testBeforeAfterComparisonDetectsAddedRemovedModified() throws {
        let beforeJSON = Data("""
        { "cash": 5000, "bank": 25000, "oldKey": 1 }
        """.utf8)
        let afterJSON = Data("""
        { "cash": 8000, "bank": 25000, "newKey": 2 }
        """.utf8)

        let before = try JSONInspectorParser.parse(data: beforeJSON, fileName: "before.json")
        let after = try JSONInspectorParser.parse(data: afterJSON, fileName: "after.json")
        let diffs = GameInspectorViewModel.compare(before: before, after: after)

        XCTAssertEqual(diffs.first(where: { $0.path == "cash" })?.kind, .modified)
        XCTAssertEqual(diffs.first(where: { $0.path == "bank" })?.kind, .unchanged)
        XCTAssertEqual(diffs.first(where: { $0.path == "oldKey" })?.kind, .removed)
        XCTAssertEqual(diffs.first(where: { $0.path == "newKey" })?.kind, .added)
    }

    func testIntegrationServiceReportsUnavailableHonestly() {
        let service = DefaultIntegrationService()
        XCTAssertFalse(service.isDirectIntegrationAvailable)
        XCTAssertEqual(
            service.directIntegrationStatusMessage,
            "Direct game integration unavailable on this device."
        )
        XCTAssertEqual(service.evaluateChannels().count, 4)
    }
}
