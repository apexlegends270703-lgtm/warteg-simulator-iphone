import SwiftData
import XCTest
@testable import WartegModLab

@MainActor
final class NumericValidationTests: XCTestCase {
    func testValidInputsPass() {
        XCTAssertEqual(NumericValidator.validate("5000"), .valid(5000))
        XCTAssertEqual(NumericValidator.validate("0"), .valid(0))
        XCTAssertEqual(NumericValidator.validate("1234.56"), .valid(1234.56))
        XCTAssertEqual(NumericValidator.validate("  25,000  "), .valid(25000))
        XCTAssertEqual(NumericValidator.validate("1_000_000"), .valid(1_000_000))
    }

    func testInvalidInputsAreRejected() {
        XCTAssertNotNil(NumericValidator.validate("").errorMessage)
        XCTAssertNotNil(NumericValidator.validate("   ").errorMessage)
        XCTAssertNotNil(NumericValidator.validate("abc").errorMessage)
        XCTAssertNotNil(NumericValidator.validate("12.34.56").errorMessage)
        XCTAssertNotNil(NumericValidator.validate("-100", allowNegative: false).errorMessage)
        XCTAssertNotNil(NumericValidator.validate("99999999999999").errorMessage)
        XCTAssertNotNil(NumericValidator.validate("12-34").errorMessage)
        XCTAssertNotNil(NumericValidator.validate("nan").errorMessage)
        XCTAssertNotNil(NumericValidator.validate("inf").errorMessage)
    }

    func testAllowNegativeFlag() {
        XCTAssertEqual(NumericValidator.validate("-500", allowNegative: true), .valid(-500))
    }

    func testValueEditorRejectsInvalidInputWithoutMutatingDataset() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let context = container.mainContext
        let dataset = try PersistenceController.ensureSeedDataset(in: context)

        let vm = ValueEditorViewModel()
        vm.load(from: context)
        vm.setInput("not-a-number", for: .cash)

        XCTAssertTrue(vm.hasValidationErrors)
        XCTAssertFalse(vm.applyChanges(in: context))
        XCTAssertEqual(dataset.cash, 5000, accuracy: 0.001)
    }
}
