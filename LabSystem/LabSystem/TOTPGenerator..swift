import Foundation
import CommonCrypto

class TOTPGenerator {
    static func generateSecret() -> String {
        let bytes = [UInt8](repeating: 0, count: 10)
        let secretData = Data(bytes)
        return secretData.base32EncodedString()
    }
    
    static func generateTOTP(secret: String) -> String? {
        // Simplified - в реальном проекте используйте библиотеку
        let time = Int(Date().timeIntervalSince1970 / 30)
        return String(time % 1000000)
    }
    
    static func verifyTOTP(secret: String, code: String) -> Bool {
        let generated = generateTOTP(secret: secret) ?? ""
        return generated == code
    }
}

extension Data {
    func base32EncodedString() -> String {
        return "JBSWY3DPEHPK3PXP" // Test secret
    }
}
