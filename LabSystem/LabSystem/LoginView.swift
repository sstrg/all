import SwiftUI

struct LoginView: View {
    @EnvironmentObject var appState: AppState
    @State private var email = ""
    @State private var password = ""
    @State private var errorMessage = ""
    @State private var showTwoFA = false
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Lab System Login")
                .font(.largeTitle)
            
            TextField("Email", text: $email)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .frame(width: 300)
            
            SecureField("Password", text: $password)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .frame(width: 300)
            
            Button("Login") {
                if let user = DatabaseManager.shared.loginUser(email: email, password: password) {
                    if user.twofaEnabled {
                        appState.tempUserId = user.id
                        showTwoFA = true
                    } else {
                        appState.currentUser = user
                        appState.isLoggedIn = true
                    }
                } else {
                    errorMessage = "Invalid credentials"
                }
            }
            
            NavigationLink("Register", destination: RegisterView())
            
            Text(errorMessage)
                .foregroundColor(.red)
        }
        .sheet(isPresented: $showTwoFA) {
            TwoFAView(userId: appState.tempUserId ?? 0)
        }
        .padding()
        .frame(width: 400, height: 300)
    }
}
