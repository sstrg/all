import SwiftUI
import AppKit

struct AddPatientView: View {
    @State private var fullName = ""
    @State private var email = ""
    @State private var phone = ""
    @State private var birthDate = Date()
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var alertTitle = ""
    @State private var registrationSuccess = false
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Добавление нового пациента")
                .font(.largeTitle)
                .padding(.bottom, 10)
            
            Text("Заполните информацию о пациенте")
                .font(.caption)
                .foregroundColor(.gray)
            
            VStack(spacing: 15) {
                GroupBox("Личная информация") {
                    VStack(spacing: 12) {
                        TextField("Полное имя *", text: $fullName)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                        
                        TextField("Email *", text: $email)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                        
                        TextField("Телефон", text: $phone)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                        
                        DatePicker("Дата рождения", selection: $birthDate, displayedComponents: .date)
                            .datePickerStyle(.compact)
                    }
                    .padding(.vertical, 10)
                }
                
                Text("Пациент сможет войти в мобильное приложение используя свой email и пароль, который он установит самостоятельно при первом входе")
                    .font(.caption2)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .frame(width: 400)
            
            HStack(spacing: 20) {
                Button("Отмена") {
                    dismiss()
                }
                .buttonStyle(.bordered)
                
                Button("Добавить пациента") {
                    addPatient()
                }
                .buttonStyle(.borderedProminent)
                .disabled(!isFormValid)
            }
            .padding(.top, 10)
        }
        .padding()
        .frame(width: 450, height: 450)
        .alert(alertTitle, isPresented: $showingAlert) {
            Button("OK") {
                if registrationSuccess {
                    dismiss()
                }
            }
        } message: {
            Text(alertMessage)
        }
    }
    
    var isFormValid: Bool {
        !fullName.isEmpty &&
        !email.isEmpty &&
        email.contains("@") &&
        email.contains(".")
    }
    
    func addPatient() {
        if !email.contains("@") || !email.contains(".") {
            alertTitle = "Ошибка"
            alertMessage = "Введите корректный email"
            showingAlert = true
            return
        }
        
        // Генерируем временный пароль (можно использовать email или что-то простое)
        // Пользователь сможет сменить его при первом входе
        let tempPassword = email.components(separatedBy: "@").first ?? "password"
        let passwordHash = OTPGenerator.sha256(tempPassword)
        
        if DatabaseManager.shared.registerUser(
            email: email,
            passwordHash: passwordHash,
            role: "patient",
            fullName: fullName
        ) {
            DatabaseManager.shared.savePatientInfo(
                email: email,
                phone: phone,
                birthDate: birthDate,
                address: "" // Адрес больше не используется
            )
            
            alertTitle = "Успешно! 🎉"
            alertMessage = "Пациент \(fullName) добавлен в систему\n\nВременный пароль: \(tempPassword)\n(рекомендуется сменить при первом входе)"
            registrationSuccess = true
            showingAlert = true
        } else {
            alertTitle = "Ошибка"
            alertMessage = "Пользователь с таким email уже существует"
            showingAlert = true
        }
    }
}
