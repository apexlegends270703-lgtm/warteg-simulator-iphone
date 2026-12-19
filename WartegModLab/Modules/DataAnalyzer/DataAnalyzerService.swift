import Foundation

struct ProjectionPoint: Identifiable, Equatable, Sendable {
    let period: Int
    let projectedAssets: Double
    let cumulativeNetFlow: Double

    var id: Int { period }
}

struct EconomyAnalysisReport: Equatable, Sendable {
    let totalAssets: Double
    let cashSharePercent: Double
    let bankSharePercent: Double
    let netFlow: Double
    let expenseToIncomeRatio: Double
    let runwayPeriods: Double?
    let healthNotes: [String]
}

enum DataAnalyzerService {
    static func analyze(_ snapshot: EconomySnapshot) -> EconomyAnalysisReport {
        let total = snapshot.cash + snapshot.bank
        let cashShare = total > 0 ? (snapshot.cash / total) * 100.0 : 0
        let bankShare = total > 0 ? (snapshot.bank / total) * 100.0 : 0
        let netFlow = snapshot.income - snapshot.expenses
        let expenseRatio = snapshot.income > 0 ? snapshot.expenses / snapshot.income : (snapshot.expenses > 0 ? 1.0 : 0.0)

        let runway: Double?
        if netFlow < 0 {
            runway = total > 0 ? total / abs(netFlow) : 0
        } else {
            runway = nil
        }

        var notes: [String] = []
        if netFlow > 0 {
            notes.append("Positive periodic net flow (+\(CurrencyFormatter.format(netFlow)) per period).")
        } else if netFlow == 0 {
            notes.append("Break-even state: income exactly equals expenses.")
        } else if let runway {
            notes.append("Negative net flow: reserves cover ~\(String(format: "%.1f", runway)) period(s).")
        }

        if bankShare >= 70 {
            notes.append("High bank reserve concentration (\(String(format: "%.0f", bankShare))% of total assets).")
        } else if cashShare >= 70 {
            notes.append("High liquid cash concentration (\(String(format: "%.0f", cashShare))% of total assets).")
        } else if total > 0 {
            notes.append("Balanced allocation between cash and bank reserves.")
        }

        return EconomyAnalysisReport(
            totalAssets: total,
            cashSharePercent: cashShare,
            bankSharePercent: bankShare,
            netFlow: netFlow,
            expenseToIncomeRatio: expenseRatio,
            runwayPeriods: runway,
            healthNotes: notes
        )
    }

    static func simulateProjection(from snapshot: EconomySnapshot, periods: Int) -> [ProjectionPoint] {
        let safePeriods = max(1, min(periods, 365))
        let netFlow = snapshot.income - snapshot.expenses
        var points: [ProjectionPoint] = []
        points.reserveCapacity(safePeriods + 1)

        for period in 0...safePeriods {
            let cumulative = netFlow * Double(period)
            let projected = max(0, snapshot.totalAssets + cumulative)
            points.append(ProjectionPoint(
                period: period,
                projectedAssets: projected,
                cumulativeNetFlow: cumulative
            ))
        }
        return points
    }
}
