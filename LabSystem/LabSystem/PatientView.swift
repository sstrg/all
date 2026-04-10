import SwiftUI

struct PatientView: View {
    @EnvironmentObject var appState: AppState
    @State private var orders: [LabOrder] = []
    
    var body: some View {
        VStack {
            HStack {
                Text("Welcome, \(appState.currentUser?.fullName ?? "Patient")")
                    .font(.title)
                Spacer()
                Button("Logout") {
                    appState.isLoggedIn = false
                    appState.currentUser = nil
                }
            }
            .padding()
            
            Text("My Analysis Results")
                .font(.title2)
            
            List(orders) { order in
                VStack(alignment: .leading) {
                    Text("Analysis: \(order.analysisType)")
                    Text("Doctor: \(order.otherName)")
                    Text("Date: \(order.orderDate)")
                    Text("Status: \(order.status)")
                        .foregroundColor(order.status == "ready" ? .green : .orange)
                    
                    if order.status == "ready" {
                        Text("Result: \(order.resultData ?? "N/A")")
                            .padding(.top, 5)
                    }
                }
                .padding(5)
            }
        }
        .onAppear {
            loadOrders()
        }
    }
    
    func loadOrders() {
        if let user = appState.currentUser {
            orders = DatabaseManager.shared.getOrders(forUserId: user.id, role: "patient")
        }
    }
}
