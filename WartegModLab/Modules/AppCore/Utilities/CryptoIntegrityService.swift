import CryptoKit
import Foundation

enum CryptoIntegrityService {
    static func sha256Hex(for data: Data) -> String {
        let digest = SHA256.hash(data: data)
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    static func verify(data: Data, expectedHexDigest: String) -> Bool {
        let normalizedExpected = expectedHexDigest.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalizedExpected.isEmpty else { return false }
        let computed = sha256Hex(for: data)
        return computed == normalizedExpected
    }
}
