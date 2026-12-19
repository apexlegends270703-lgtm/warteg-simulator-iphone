import Foundation

struct DefaultIntegrationService: GameDataIntegrationProvider, Sendable {
    static let unavailableMessage = "Direct game integration unavailable on this device."

    let targetApplicationName: String = "Original Warteg Simulator (App Store)"
    let isDirectIntegrationAvailable: Bool = false

    var directIntegrationStatusMessage: String {
        Self.unavailableMessage
    }

    func evaluateChannels() -> [IntegrationChannelStatus] {
        [
            IntegrationChannelStatus(
                kind: .officialGameExport,
                availability: .unavailable(
                    reason: "No official export connector detected for the target App Store app."
                ),
                description: "Reads game-exported files only when officially provided by the developer."
            ),
            IntegrationChannelStatus(
                kind: .officialDeveloperAPI,
                availability: .unavailable(
                    reason: "No public developer API endpoint is configured or authorized."
                ),
                description: "Connects to documented REST/GraphQL endpoints when offered officially."
            ),
            IntegrationChannelStatus(
                kind: .userAuthorizedExport,
                availability: .available(
                    detail: "Import JSON, CSV, or accessible SQLite files selected via Apple Document Picker."
                ),
                description: "Inspects only user-selected files granted through iOS security-scoped access."
            ),
            IntegrationChannelStatus(
                kind: .manualObservation,
                availability: .available(
                    detail: "Track and analyze authorized local test datasets inside Warteg Mod Lab."
                ),
                description: "Persisted locally using SwiftData with full modification history and backups."
            )
        ]
    }
}
