import SwiftUI

struct RegisterView: View {
    @Environment(\.dismiss) var dismiss
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var fullName = ""
    @State private var role = "patient"
    @State private var errorMessage = ""
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Register")
                .font(.largeTitle)
            
            TextField("Full Name", text: $fullName)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .frame(width: 300)
            
            TextField("Email", text: $email)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .frame(width: 300)
            
            SecureField("Password", text: $password)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .frame(width: 300)
            
            SecureField("Confirm Password", text: $confirmPassword)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .frame(width: 300)
            
            Picker("Role", selection: $role) {
                Text("Patient").tag("patient")
                Text("Doctor").tag("doctor")
            }
            .pickerStyle(SegmentedPickerStyle())
            .frame(width: 300)
            
            Button("Register") {
                if password != confirmPassword {
                    errorMessage = "Passwords don't match"
                } else if DatabaseManager.shared.registerUser(email: email, password: password, role: role, fullName: fullName) {
                    dismiss()
                } else {
                    errorMessage = "Registration failed"
                }
            }
            
            Text(errorMessage)
                .foregroundColor(.red)
            
            Button("Back to Login") {
                dismiss()
            }
        }
        .padding()
        .frame(width: 400, height: 500)
    }
}
