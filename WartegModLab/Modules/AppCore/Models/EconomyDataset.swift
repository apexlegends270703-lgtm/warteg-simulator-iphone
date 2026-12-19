import Foundation
import SwiftData

enum EconomyField: String, CaseIterable, Identifiable, Codable, Sendable {
    case cash
    case bank
    case income
    case expenses
    case totalAssets = "total_assets"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .cash: return "Cash"
        case .bank: return "Bank"
        case .income: return "Income"
        case .expenses: return "Expenses"
        case .totalAssets: return "Total Assets"
        }
    }

    var jsonKey: String { rawValue }

    var isEditable: Bool {
        self != .totalAssets
    }

    var systemImage: String {
        switch self {
        case .cash: return "banknote.fill"
        case .bank: return "building.columns.fill"
        case .income: return "arrow.down.left.circle.fill"
        case .expenses: return "arrow.up.right.circle.fill"
        case .totalAssets: return "chart.pie.fill"
        }
    }

    var subtitle: String {
        switch self {
        case .cash: return "Liquid on-hand balance"
        case .bank: return "Deposited bank reserve"
        case .income: return "Periodic inflow metric"
        case .expenses: return "Periodic outflow metric"
        case .totalAssets: return "Computed automatically (cash + bank)"
        }
    }
}

struct EconomySnapshot: Codable, Equatable, Sendable {
    var id: UUID
    var name: String
    var cash: Double
    var bank: Double
    var income: Double
    var expenses: Double
    var isTestData: Bool
    var sourceLabel: String
    var updatedAt: Date

    var totalAssets: Double {
        cash + bank
    }

    var netCashFlow: Double {
        income - expenses
    }

    static let defaultTestSnapshot = EconomySnapshot(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000000001") ?? UUID(),
        name: "Warteg Economy (Test Data)",
        cash: 5000,
        bank: 25000,
        income: 1000,
        expenses: 500,
        isTestData: true,
        sourceLabel: "Authorized Local Test Data",
        updatedAt: Date()
    )

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case cash
        case bank
        case income
        case expenses
        case totalAssets = "total_assets"
        case isTestData
        case sourceLabel
        case updatedAt
    }

    init(
        id: UUID = UUID(),
        name: String = "Warteg Economy (Test Data)",
        cash: Double,
        bank: Double,
        income: Double,
        expenses: Double,
        isTestData: Bool = true,
        sourceLabel: String = "Authorized Local Test Data",
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.cash = cash
        self.bank = bank
        self.income = income
        self.expenses = expenses
        self.isTestData = isTestData
        self.sourceLabel = sourceLabel
        self.updatedAt = updatedAt
    }

    /// Supports both full exported EconomySnapshot JSON and minimal payloads such as:
    /// `{ "cash": 5000, "bank": 25000, "income": 1000, "expenses": 500 }`
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.name = try container.decodeIfPresent(String.self, forKey: .name) ?? "Imported Dataset"
        self.cash = try container.decode(Double.self, forKey: .cash)
        self.bank = try container.decode(Double.self, forKey: .bank)
        self.income = try container.decode(Double.self, forKey: .income)
        self.expenses = try container.decode(Double.self, forKey: .expenses)
        self.isTestData = try container.decodeIfPresent(Bool.self, forKey: .isTestData) ?? true
        self.sourceLabel = try container.decodeIfPresent(String.self, forKey: .sourceLabel) ?? "User-Authorized JSON Import"
        self.updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(cash, forKey: .cash)
        try container.encode(bank, forKey: .bank)
        try container.encode(income, forKey: .income)
        try container.encode(expenses, forKey: .expenses)
        try container.encode(totalAssets, forKey: .totalAssets)
        try container.encode(isTestData, forKey: .isTestData)
        try container.encode(sourceLabel, forKey: .sourceLabel)
        try container.encode(updatedAt, forKey: .updatedAt)
    }

    func value(for field: EconomyField) -> Double {
        switch field {
        case .cash: return cash
        case .bank: return bank
        case .income: return income
        case .expenses: return expenses
        case .totalAssets: return totalAssets
        }
    }
}

@Model
final class EconomyDataset {
    var id: UUID
    var name: String
    var cash: Double
    var bank: Double
    var income: Double
    var expenses: Double
    var isTestData: Bool
    var sourceLabel: String
    var createdAt: Date
    var updatedAt: Date

    var totalAssets: Double {
        cash + bank
    }

    var netCashFlow: Double {
        income - expenses
    }

    init(
        id: UUID = UUID(),
        name: String,
        cash: Double,
        bank: Double,
        income: Double,
        expenses: Double,
        isTestData: Bool = true,
        sourceLabel: String = "Authorized Local Test Data",
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.cash = cash
        self.bank = bank
        self.income = income
        self.expenses = expenses
        self.isTestData = isTestData
        self.sourceLabel = sourceLabel
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    func toSnapshot() -> EconomySnapshot {
        EconomySnapshot(
            id: id,
            name: name,
            cash: cash,
            bank: bank,
            income: income,
            expenses: expenses,
            isTestData: isTestData,
            sourceLabel: sourceLabel,
            updatedAt: updatedAt
        )
    }

    func apply(snapshot: EconomySnapshot) {
        self.name = snapshot.name
        self.cash = snapshot.cash
        self.bank = snapshot.bank
        self.income = snapshot.income
        self.expenses = snapshot.expenses
        self.isTestData = snapshot.isTestData
        self.sourceLabel = snapshot.sourceLabel
        self.updatedAt = Date()
    }

    func value(for field: EconomyField) -> Double {
        switch field {
        case .cash: return cash
        case .bank: return bank
        case .income: return income
        case .expenses: return expenses
        case .totalAssets: return totalAssets
        }
    }

    func setValue(_ value: Double, for field: EconomyField) {
        switch field {
        case .cash: cash = value
        case .bank: bank = value
        case .income: income = value
        case .expenses: expenses = value
        case .totalAssets: return
        }
        updatedAt = Date()
    }
}
