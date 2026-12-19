import SwiftData
import XCTest
@testable import WartegModLab

@MainActor
final class PersistenceAndHistoryTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext!

    override func setUpWithError() throws {
        container = try PersistenceController.makeContainer(inMemory: true)
        context = container.mainContext
        try PersistenceController.ensureSeedDataset(in: context)
    }

    override func tearDownWithError() throws {
        container = nil
        context = nil
    }

    func testEditsPersistAndLogModificationHistory() throws {
        let vm = ValueEditorViewModel()
        vm.load(from: context)

        vm.setInput("9500", for: .cash)
        vm.editNote = "Lunch research scenario"
        XCTAssertTrue(vm.applyChanges(in: context))

        let fetchedDatasets = try context.fetch(FetchDescriptor<EconomyDataset>())
        XCTAssertEqual(fetchedDatasets.count, 1)
        XCTAssertEqual(fetchedDatasets[0].cash, 9500, accuracy: 0.001)

        let records = try context.fetch(FetchDescriptor<ModificationRecord>())
        XCTAssertEqual(records.count, 1)
        XCTAssertEqual(records[0].fieldKey, "cash")
        XCTAssertEqual(records[0].previousValue, 5000, accuracy: 0.001)
        XCTAssertEqual(records[0].newValue, 9500, accuracy: 0.001)
        XCTAssertEqual(records[0].delta, 4500, accuracy: 0.001)
        XCTAssertEqual(records[0].actionType, "edit")
        XCTAssertEqual(records[0].note, "Lunch research scenario")
    }

    func testUndoRestoresPreviousValuesAndRecordsUndoEntry() throws {
        let vm = ValueEditorViewModel()
        vm.load(from: context)

        XCTAssertTrue(vm.applySingleField(.bank, value: 50000, in: context))
        XCTAssertTrue(vm.canUndo)

        XCTAssertTrue(vm.undoLastChange(in: context))

        let dataset = try PersistenceController.ensureSeedDataset(in: context)
        XCTAssertEqual(dataset.bank, 25000, accuracy: 0.001)

        let records = try context.fetch(FetchDescriptor<ModificationRecord>(
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        ))
        XCTAssertEqual(records.count, 2)
        XCTAssertEqual(records.first?.actionType, "undo")
        XCTAssertEqual(records.first?.newValue ?? -1, 25000, accuracy: 0.001)
    }

    func testDataAnalyzerComputesReportAndProjection() {
        let snapshot = EconomySnapshot(cash: 5000, bank: 25000, income: 1000, expenses: 500)
        let report = DataAnalyzerService.analyze(snapshot)
        XCTAssertEqual(report.totalAssets, 30000, accuracy: 0.001)
        XCTAssertEqual(report.netFlow, 500, accuracy: 0.001)
        XCTAssertNil(report.runwayPeriods)

        let projection = DataAnalyzerService.simulateProjection(from: snapshot, periods: 10)
        XCTAssertEqual(projection.count, 11)
        XCTAssertEqual(projection.last?.projectedAssets ?? 0, 35000, accuracy: 0.001)
    }
}
