import SwiftData
import XCTest
@testable import WartegModLab

@MainActor
final class EconomyEditingTests: XCTestCase {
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

    func testCashEditUpdatesCashIndependentlyAndRecalculatesTotalAssets() throws {
        let vm = ValueEditorViewModel()
        vm.load(from: context)

        let success = vm.applySingleField(.cash, value: 12500, in: context)
        XCTAssertTrue(success)

        let dataset = try PersistenceController.ensureSeedDataset(in: context)
        XCTAssertEqual(dataset.cash, 12500, accuracy: 0.001)
        XCTAssertEqual(dataset.bank, 25000, accuracy: 0.001)
        XCTAssertEqual(dataset.totalAssets, 37500, accuracy: 0.001)
    }

    func testBankEditUpdatesBankIndependentlyAndRecalculatesTotalAssets() throws {
        let vm = ValueEditorViewModel()
        vm.load(from: context)

        let success = vm.applySingleField(.bank, value: 40000, in: context)
        XCTAssertTrue(success)

        let dataset = try PersistenceController.ensureSeedDataset(in: context)
        XCTAssertEqual(dataset.cash, 5000, accuracy: 0.001)
        XCTAssertEqual(dataset.bank, 40000, accuracy: 0.001)
        XCTAssertEqual(dataset.totalAssets, 45000, accuracy: 0.001)
    }

    func testMultiFieldEditingAndPendingPreview() throws {
        let vm = ValueEditorViewModel()
        vm.load(from: context)

        vm.setInput("8000", for: .cash)
        vm.setInput("1500", for: .income)
        vm.setInput("750", for: .expenses)

        XCTAssertEqual(vm.pendingChanges.count, 3)
        XCTAssertEqual(vm.proposedTotalAssets, 33000, accuracy: 0.001)

        let applied = vm.applyChanges(in: context)
        XCTAssertTrue(applied)

        let dataset = try PersistenceController.ensureSeedDataset(in: context)
        XCTAssertEqual(dataset.cash, 8000, accuracy: 0.001)
        XCTAssertEqual(dataset.bank, 25000, accuracy: 0.001)
        XCTAssertEqual(dataset.income, 1500, accuracy: 0.001)
        XCTAssertEqual(dataset.expenses, 750, accuracy: 0.001)
        XCTAssertEqual(dataset.netCashFlow, 750, accuracy: 0.001)
    }

    func testSearchFilterMatchesFieldKeyAndValue() {
        let vm = ValueEditorViewModel()
        vm.load(from: context)

        vm.searchQuery = "25000"
        XCTAssertEqual(vm.filteredFields, [.bank])

        vm.searchQuery = "total_assets"
        XCTAssertEqual(vm.filteredFields, [.totalAssets])
    }
}
