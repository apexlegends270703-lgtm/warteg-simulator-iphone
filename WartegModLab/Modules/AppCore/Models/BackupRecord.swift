import Foundation
import SwiftData

@Model
final class BackupRecord {
    var id: UUID
    var label: String
    var createdAt: Date
    var payloadJSON: Data
    var sha256Digest: String
    var datasetName: String
    var cashSnapshot: Double
    var bankSnapshot: Double
    var isTestData: Bool

    var totalAssetsSnapshot: Double {
        cashSnapshot + bankSnapshot
    }

    var shortDigest: String {
        String(sha256Digest.prefix(12))
    }

    init(
        id: UUID = UUID(),
        label: String,
        createdAt: Date = Date(),
        payloadJSON: Data,
        sha256Digest: String,
        datasetName: String,
        cashSnapshot: Double,
        bankSnapshot: Double,
        isTestData: Bool = true
    ) {
        self.id = id
        self.label = label
        self.createdAt = createdAt
        self.payloadJSON = payloadJSON
        self.sha256Digest = sha256Digest
        self.datasetName = datasetName
        self.cashSnapshot = cashSnapshot
        self.bankSnapshot = bankSnapshot
        self.isTestData = isTestData
    }
}
