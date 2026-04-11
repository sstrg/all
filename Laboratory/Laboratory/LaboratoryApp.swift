import SwiftUI

@main
struct LaboratoryApp: App {
    var body: some Scene {
        WindowGroup {
            LabLoginView()
                .frame(minWidth: 500, minHeight: 400)
        }
        .windowResizability(.contentSize)
    }
}
