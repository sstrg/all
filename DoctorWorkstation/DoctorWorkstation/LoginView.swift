import SwiftUI
import AppKit

struct LoginView: View {
    @State private var email = ""
    @State private var password = ""
    @State private var userId: Int?
    @State private var userRole: String?
    @State private var loginError = ""
    @State private var showRegister = false
    @State private var isLoggingIn = false
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Медицинская система")
                .font(.largeTitle)
                .padding(.bottom, 20)
            
            Text("Вход для медицинского персонала")
                .font(.title2)
                .foregroundColor(.gray)
            
            VStack(spacing: 15) {
                TextField("Email", text: $email)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .frame(width: 300)
                    .onSubmit {
                        if !password.isEmpty {
                            login()
                        }
                    }
                
                SecureField("Пароль", text: $password)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .frame(width: 300)
                    .onSubmit {
                        login()
                    }
                
                if !loginError.isEmpty {
                    Text(loginError)
                        .foregroundColor(.red)
                        .font(.caption)
                }
                
                HStack(spacing: 20) {
                    Button(action: login) {
                        if isLoggingIn {
                            ProgressView()
                                .progressViewStyle(.circular)
                                .scaleEffect(0.8)
                                .frame(width: 80)
                        } else {
                            Text("Войти")
                                .frame(width: 80)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(email.isEmpty || password.isEmpty || isLoggingIn)
                    
                    Button("Регистрация") {
                        showRegister = true
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.top, 5)
            }
        }
        .padding()
        .frame(width: 450, height: 350)
        .sheet(isPresented: $showRegister) {
            RegisterView()
        }
        .onAppear {
            resetLoginState()
        }
    }
    
    // MARK: - Functions
    
    func resetLoginState() {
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
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            let passwordHash = OTPGenerator.sha256(password)
            print("📧 Попытка входа: \(email)")
            
            if let user = DatabaseManager.shared.authenticateUser(email: email, passwordHash: passwordHash) {
                userId = user.id
                userRole = user.role
                
                isLoggingIn = false
                
                if let window = NSApplication.shared.windows.first {
                    if userRole == "doctor" {
                        window.contentView = NSHostingView(rootView: DoctorMainView(doctorId: userId!))
                    } else if userRole == "lab_technician" {
                        window.contentView = NSHostingView(rootView: LabMainView())
                    } else if userRole == "patient" {
                        // Для пациента пока показываем уведомление (можно добавить отдельный view)
                        let alert = NSAlert()
                        alert.messageText = "Информация"
                        alert.informativeText = "Пациентский доступ будет доступен в мобильном приложении"
                        alert.runModal()
                        resetLoginState()
                    } else {
                        let alert = NSAlert()
                        alert.messageText = "Ошибка"
                        alert.informativeText = "Роль '\(userRole ?? "unknown")' пока не поддерживается"
                        alert.runModal()
                        resetLoginState()
                    }
                    window.title = "Медицинская система - \(userRole ?? "")"
                }
            } else {
                loginError = "Неверный email или пароль"
                isLoggingIn = false
            }
        }
    }
}

#Preview {
    LoginView()
}
