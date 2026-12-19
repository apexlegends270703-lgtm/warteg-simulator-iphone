import Foundation
import SwiftData

@Model
final class ModificationRecord {
    var id: UUID
    var timestamp: Date
    var fieldName: String
    var fieldKey: String
    var previousValue: Double
    var newValue: Double
    var datasetName: String
    var note: String
    var actionType: String

    var delta: Double {
        newValue - previousValue
    }

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        fieldName: String,
        fieldKey: String,
        previousValue: Double,
        newValue: Double,
        datasetName: String,
        note: String = "",
        actionType: String = "edit"
    ) {
        self.id = id
        self.timestamp = timestamp
        self.fieldName = fieldName
        self.fieldKey = fieldKey
        self.previousValue = previousValue
        self.newValue = newValue
        self.datasetName = datasetName
        self.note = note
        self.actionType = actionType
    }
}
