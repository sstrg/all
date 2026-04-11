import Foundation
import CryptoKit
import AppKit

class OTPGenerator {
    
    // Метод generateTOTP больше не используется, но оставим на всякий случай
    static func generateTOTP(secret: String) -> String {
        let time = Int(Date().timeIntervalSince1970) / 30
        let code = (time % 1000000).description
        let sixDigitCode = String(repeating: "0", count: max(0, 6 - code.count)) + code
        return String(sixDigitCode.suffix(6))
    }
    
    // Метод sendCodeToEmail больше не используется
    static func sendCodeToEmail(email: String, code: String) {
        print("📧 Код для \(email): \(code)")
    }
    
    static func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashed = SHA256.hash(data: inputData)
        return hashed.compactMap { String(format: "%02x", $0) }.joined()
    }
}
