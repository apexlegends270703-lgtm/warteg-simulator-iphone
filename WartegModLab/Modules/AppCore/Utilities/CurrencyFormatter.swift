import Foundation

enum CurrencyFormatter {
    static func format(_ value: Double, decimals: Int = 0) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.usesGroupingSeparator = true
        let hasFraction = abs(value.truncatingRemainder(dividingBy: 1)) > 0.0001
        formatter.minimumFractionDigits = hasFraction ? max(decimals, 2) : decimals
        formatter.maximumFractionDigits = max(decimals, 2)
        return formatter.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value)
    }

    static func formatEditable(_ value: Double) -> String {
        let hasFraction = abs(value.truncatingRemainder(dividingBy: 1)) > 0.0001
        if hasFraction {
            return String(format: "%.2f", value)
        }
        return String(format: "%.0f", value)
    }

    static func formatDelta(_ delta: Double) -> String {
        if abs(delta) < 0.0001 {
            return "0"
        }
        let prefix = delta > 0 ? "+" : "-"
        return "\(prefix)\(format(abs(delta)))"
    }

    static func formatCompact(_ value: Double) -> String {
        let absVal = abs(value)
        let sign = value < 0 ? "-" : ""
        if absVal >= 1_000_000_000 {
            return "\(sign)\(String(format: "%.2fB", absVal / 1_000_000_000))"
        } else if absVal >= 1_000_000 {
            return "\(sign)\(String(format: "%.2fM", absVal / 1_000_000))"
        } else if absVal >= 1_000 {
            return "\(sign)\(String(format: "%.1fK", absVal / 1_000))"
        }
        return format(value)
    }

    static func formatTimestamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    static func formatPercent(_ ratio: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .percent
        formatter.maximumFractionDigits = 1
        formatter.minimumFractionDigits = 0
        return formatter.string(from: NSNumber(value: ratio)) ?? "0%"
    }
}
