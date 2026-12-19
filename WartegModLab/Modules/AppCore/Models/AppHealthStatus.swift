import Foundation

enum HealthLevel: String, Sendable {
    case healthy
    case warning
    case degraded

    var label: String {
        switch self {
        case .healthy: return "Healthy"
        case .warning: return "Attention"
        case .degraded: return "Issue Detected"
        }
    }
}

struct AppHealthStatus: Equatable, Sendable {
    let level: HealthLevel
    let storageStatus: String
    let backupIntegritySummary: String
    let sandboxModeLabel: String
    let checkedAt: Date

    static let initial = AppHealthStatus(
        level: .healthy,
        storageStatus: "SwiftData ready",
        backupIntegritySummary: "No backups verified yet",
        sandboxModeLabel: "Sandbox compliant (read/write own container only)",
        checkedAt: Date()
    )
}

enum DataSourceState: Equatable, Sendable {
    case authorizedTestDataset(name: String)
    case importedUserExport(filename: String)
    case manualObservation

    var displayLabel: String {
        switch self {
        case .authorizedTestDataset(let name):
            return "Test Data • \(name)"
        case .importedUserExport(let filename):
            return "User Export • \(filename)"
        case .manualObservation:
            return "Manual Observation"
        }
    }

    var isTestData: Bool {
        if case .authorizedTestDataset = self { return true }
        return false
    }
}
