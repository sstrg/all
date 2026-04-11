import SwiftUI

@main
struct DoctorWorkstationApp: App {
    init() {
        print("🏥 Запуск медицинской системы с PostgreSQL")
        print("⚠️ Убедитесь, что PostgreSQL запущен и база данных создана")
        
        // Инициализируем DatabaseManager (он создаст подключение при первом обращении)
        _ = DatabaseManager.shared
    }
    
    var body: some Scene {
        WindowGroup {
            LoginView()
                .frame(minWidth: 450, minHeight: 350)
        }
        .windowResizability(.contentSize)
    }
}
