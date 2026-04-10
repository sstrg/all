import SwiftUI

struct NewOrderView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    @State private var selectedPatientId = 0
    @State private var analysisType = ""
    @State private var patients: [(id: Int, name: String)] = []
    
    var body: some View {
        VStack(spacing: 20) {
            Text("New Analysis Order")
                .font(.title2)
            
            Picker("Patient", selection: $selectedPatientId) {
                ForEach(patients, id: \.id) { patient in
                    Text(patient.name).tag(patient.id)
                }
            }
            .frame(width: 250)
            
            TextField("Analysis Type", text: $analysisType)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .frame(width: 250)
            
            Button("Create Order") {
                if let doctor = appState.currentUser {
                    _ = DatabaseManager.shared.createOrder(patientId: selectedPatientId, doctorId: doctor.id, analysisType: analysisType)
                    dismiss()
                }
            }
            
            Button("Cancel") {
                dismiss()
            }
        }
        .padding()
        .onAppear {
            patients = DatabaseManager.shared.getPatients()
            if let first = patients.first {
                selectedPatientId = first.id
            }
        }
    }
}
