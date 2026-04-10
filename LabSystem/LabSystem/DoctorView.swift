import SwiftUI

struct DoctorView: View {
    @EnvironmentObject var appState: AppState
    @State private var orders: [LabOrder] = []
    @State private var showingNewOrder = false
    @State private var selectedOrder: LabOrder?
    
    var body: some View {
        VStack {
            HStack {
                Text("Welcome, \(appState.currentUser?.fullName ?? "Doctor")")
                    .font(.title)
                Spacer()
                Button("Logout") {
                    appState.isLoggedIn = false
                    appState.currentUser = nil
                }
            }
            .padding()
            
            Button("New Analysis Order") {
                showingNewOrder = true
            }
            .padding()
            
            List(orders) { order in
                VStack(alignment: .leading) {
                    Text("Patient: \(order.otherName)")
                    Text("Analysis: \(order.analysisType)")
                    Text("Date: \(order.orderDate)")
                    Text("Status: \(order.status)")
                        .foregroundColor(order.status == "ready" ? .green : .orange)
                    
                    if order.status == "in_progress" {
                        Button("Enter Result") {
                            selectedOrder = order
                        }
                    } else if order.status == "ready" {
                        Text("Result: \(order.resultData ?? "N/A")")
                    }
                }
                .padding(5)
            }
        }
        .sheet(isPresented: $showingNewOrder) {
            NewOrderView()
        }
        .sheet(item: $selectedOrder) { order in
            EnterResultView(order: order)
        }
        .onAppear {
            loadOrders()
        }
    }
    
    func loadOrders() {
        if let user = appState.currentUser {
            orders = DatabaseManager.shared.getOrders(forUserId: user.id, role: "doctor")
        }
    }
}
