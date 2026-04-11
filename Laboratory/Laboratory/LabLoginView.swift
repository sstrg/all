import SwiftUI
import AppKit

struct LabLoginView: View {
    @State private var email = ""
    @State private var password = ""
    @State private var loginError = ""
    @State private var isLoggingIn = false
    @State private var userId: Int?
    @State private var userRole: String?
    @State private var userName: String?
    
    var body: some View {
        VStack(spacing: 25) {
            // Логотип
            VStack(spacing: 15) {
                Image(systemName: "microscope.circle.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.blue)
                
                Text("Лабораторная система")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Text("Медицинская лаборатория")
                    .font(.title3)
                    .foregroundColor(.gray)
            }
            .padding(.bottom, 20)
            
            // Форма входа
            VStack(spacing: 15) {
                TextField("Email", text: $email)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .frame(width: 300)
                    .onSubmit { login() }
                
                SecureField("Пароль", text: $password)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .frame(width: 300)
                    .onSubmit { login() }
                
                if !loginError.isEmpty {
                    Text(loginError)
                        .foregroundColor(.red)
                        .font(.caption)
                        .multilineTextAlignment(.center)
                }
                
                Button(action: login) {
                    if isLoggingIn {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .scaleEffect(0.8)
                            .frame(width: 200)
                    } else {
                        Text("Войти в лабораторию")
                            .frame(width: 200)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(email.isEmpty || password.isEmpty || isLoggingIn)
                .padding(.top, 10)
            }
            
            // Информация
            VStack(spacing: 8) {
                Divider()
                    .frame(width: 300)
                
                Text("Доступ имеют:")
                    .font(.caption)
                    .foregroundColor(.gray)
                
                HStack(spacing: 20) {
                    Label("Врачи", systemImage: "stethoscope")
                        .font(.caption2)
                    Label("Лаборанты", systemImage: "microscope")
                        .font(.caption2)
                }
                .foregroundColor(.blue)
                
                Text("Пациенты не имеют доступа")
                    .font(.caption2)
                    .foregroundColor(.orange)
            }
            .padding(.top, 20)
        }
        .padding()
        .frame(width: 450, height: 520)
        .onAppear {
            resetForm()
        }
    }
    
    func resetForm() {
        email = ""
        password = ""
        loginError = ""
        isLoggingIn = false
    }
    
    func login() {
        guard !isLoggingIn else { return }
        guard !email.isEmpty, !password.isEmpty else {
            loginError = "Введите email и пароль"
            return
        }
        
        isLoggingIn = true
        loginError = ""
        
        let passwordHash = OTPGenerator.sha256(password)
        print("===================")
        print("📧 Вход в лабораторию: \(email)")
        print("🔐 Хэш пароля: \(passwordHash.prefix(20))...")
        print("===================")
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            if let user = DatabaseManager.shared.authenticateUser(email: email, passwordHash: passwordHash) {
                print("✅ Аутентификация успешна!")
                
                // Проверяем, имеет ли пользователь доступ к лабораторной системе
                if user.role == "doctor" || user.role == "lab_technician" {
                    // Получаем информацию о пользователе
                    if let userInfo = DatabaseManager.shared.getUserInfo(byId: user.id) {
                        userId = user.id
                        userRole = user.role
                        userName = userInfo.fullName
                        
                        isLoggingIn = false
                        
                        if let window = NSApplication.shared.windows.first {
                            window.contentView = NSHostingView(
                                rootView: LabMainView(
                                    userId: userId!,
                                    userRole: userRole!,
                                    userName: userName!
                                )
                            )
                            window.title = "Лабораторная система - \(userName!) (\(userRole == "doctor" ? "Врач" : "Лаборант"))"
                        }
                    } else {
                        loginError = "Ошибка получения данных пользователя"
                        isLoggingIn = false
                    }
                } else {
                    loginError = "Доступ запрещен. Только для врачей и лаборантов"
                    isLoggingIn = false
                }
            } else {
                print("❌ Аутентификация не удалась")
                loginError = "❌ Неверный email или пароль"
                isLoggingIn = false
            }
        }
    }
}

#Preview {
    LabLoginView()
}
