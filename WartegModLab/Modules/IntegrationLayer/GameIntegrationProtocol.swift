import Foundation

enum IntegrationSourceKind: String, CaseIterable, Identifiable, Sendable {
    case officialGameExport = "Official Game Export"
    case officialDeveloperAPI = "Official Developer API"
    case userAuthorizedExport = "User-Authorized Data Export"
    case manualObservation = "Manual Research Observations"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .officialGameExport: return "square.and.arrow.up.on.square"
        case .officialDeveloperAPI: return "network"
        case .userAuthorizedExport: return "doc.badge.plus"
        case .manualObservation: return "pencil.and.list.clipboard"
        }
    }
}

enum IntegrationAvailability: Equatable, Sendable {
    case available(detail: String)
    case unavailable(reason: String)

    var isAvailable: Bool {
        if case .available = self { return true }
        return false
    }

    var badgeText: String {
        isAvailable ? "AVAILABLE" : "UNAVAILABLE"
    }

    var message: String {
        switch self {
        case .available(let detail): return detail
        case .unavailable(let reason): return reason
        }
    }
}

struct IntegrationChannelStatus: Identifiable, Equatable, Sendable {
    let id: String
    let kind: IntegrationSourceKind
    let availability: IntegrationAvailability
    let description: String

    init(kind: IntegrationSourceKind, availability: IntegrationAvailability, description: String) {
        self.id = kind.rawValue
        self.kind = kind
        self.availability = availability
        self.description = description
    }
}

protocol GameDataIntegrationProvider: Sendable {
    var targetApplicationName: String { get }
    var directIntegrationStatusMessage: String { get }
    var isDirectIntegrationAvailable: Bool { get }
    func evaluateChannels() -> [IntegrationChannelStatus]
}
