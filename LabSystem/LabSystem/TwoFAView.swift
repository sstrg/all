import SwiftUI

struct TwoFAView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    let userId: Int
    @State private var code = ""
    @State private var error = ""
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Two-Factor Authentication")
                .font(.title2)
            
            Text("Enter your TOTP code")
            
            TextField("6-digit code", text: $code)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .frame(width: 200)
            
            Button("Verify") {
                // В реальном проекте проверяйте TOTP
                if code.count == 6 {
                    // Получите пользователя из БД и проверьте код
                    dismiss()
                    // Установите пользователя в appState
                    appState.isLoggedIn = true
                } else {
                    error = "Invalid code"
                }
            }
            
            Text(error)
                .foregroundColor(.red)
        }
        .padding()
    }
}
