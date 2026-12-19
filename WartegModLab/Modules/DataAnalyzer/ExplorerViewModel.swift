import Foundation
import Observation
import SwiftData

@Observable
@MainActor
final class ExplorerViewModel {
    var snapshot: EconomySnapshot = .defaultTestSnapshot
    var selectedHorizon: Int = 30
    var report: EconomyAnalysisReport = DataAnalyzerService.analyze(.defaultTestSnapshot)
    var projectionPoints: [ProjectionPoint] = DataAnalyzerService.simulateProjection(from: .defaultTestSnapshot, periods: 30)
    var errorMessage: String?

    let availableHorizons = [7, 30, 90]

    func load(from context: ModelContext) {
        do {
            let dataset = try PersistenceController.ensureSeedDataset(in: context)
            snapshot = dataset.toSnapshot()
            recompute()
            errorMessage = nil
        } catch {
            errorMessage = "Unable to load explorer dataset: \(error.localizedDescription)"
        }
    }

    func updateHorizon(_ periods: Int) {
        selectedHorizon = periods
        recompute()
    }

    private func recompute() {
        report = DataAnalyzerService.analyze(snapshot)
        projectionPoints = DataAnalyzerService.simulateProjection(from: snapshot, periods: selectedHorizon)
    }
}
