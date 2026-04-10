import SwiftUI

@main
struct LabSystemApp: App {
    @StateObject private var appState = AppState()  // StateObject, не ObservedObject
    
    var body: some Scene {
        WindowGroup {
            if appState.isLoggedIn {
                if appState.currentUser?.role == "doctor" {
                    DoctorView()
                        .environmentObject(appState)
                } else {
                    PatientView()
                        .environmentObject(appState)
                }
            } else {
                LoginView()
                    .environmentObject(appState)
            }
        }
    }
}

// ВОТ ЭТО ГЛАВНОЕ - class + ObservableObject
class AppState: ObservableObject {
    @Published var isLoggedIn = false
    @Published var currentUser: User?
    @Published var needsTwoFA = false
    @Published var tempUserId: Int?
}
