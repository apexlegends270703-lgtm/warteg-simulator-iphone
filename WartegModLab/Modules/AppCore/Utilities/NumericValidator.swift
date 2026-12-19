import Foundation

enum ValidationResult: Equatable, Sendable {
    case valid(Double)
    case invalid(String)

    var value: Double? {
        if case .valid(let number) = self { return number }
        return nil
    }

    var errorMessage: String? {
        if case .invalid(let message) = self { return message }
        return nil
    }
}

enum NumericValidator {
    static let maxSupportedValue: Double = 999_999_999_999.99

    static func validate(_ rawInput: String, allowNegative: Bool = false) -> ValidationResult {
        let trimmed = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return .invalid("Value cannot be empty.")
        }

        // Remove common visual grouping underscores or thousands commas when unambiguous.
        let sanitized = trimmed
            .replacingOccurrences(of: "_", with: "")
            .replacingOccurrences(of: ",", with: "")

        // Reject strings containing multiple decimal points, whitespace inside number, or non-numeric symbols.
        let allowedChars = CharacterSet(charactersIn: "0123456789.-+")
        guard sanitized.unicodeScalars.allSatisfy({ allowedChars.contains($0) }) else {
            return .invalid("Enter a valid number (digits and optional decimal point).")
        }

        let dotCount = sanitized.filter { $0 == "." }.count
        guard dotCount <= 1 else {
            return .invalid("Number cannot contain multiple decimal points.")
        }

        if let signIndex = sanitized.firstIndex(where: { $0 == "-" || $0 == "+" }), signIndex != sanitized.startIndex {
            return .invalid("Sign symbol must appear at the beginning.")
        }

        let signCount = sanitized.filter { $0 == "-" || $0 == "+" }.count
        guard signCount <= 1 else {
            return .invalid("Enter only one sign symbol.")
        }

        guard let number = Double(sanitized) else {
            return .invalid("Unable to parse numeric value.")
        }

        guard number.isFinite, !number.isNaN else {
            return .invalid("Value must be a finite number.")
        }

        if !allowNegative && number < 0 {
            return .invalid("Negative values are not allowed for this field.")
        }

        if abs(number) > maxSupportedValue {
            return .invalid("Value exceeds the maximum supported limit (\(CurrencyFormatter.format(maxSupportedValue))).")
        }

        // Normalize -0.0 to 0.0
        let normalized = number == 0 ? 0 : number
        return .valid(normalized)
    }

    static func validateDomainValue(_ value: Double, allowNegative: Bool = false) -> Bool {
        guard value.isFinite, !value.isNaN else { return false }
        if !allowNegative && value < 0 { return false }
        return abs(value) <= maxSupportedValue
    }
}
