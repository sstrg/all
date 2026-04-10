import SwiftUI

struct EnterResultView: View {
    let order: LabOrder
    @Environment(\.dismiss) var dismiss
    @State private var resultData = ""
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Enter Analysis Result")
                .font(.title2)
            
            Text("Analysis: \(order.analysisType)")
            Text("Patient: \(order.otherName)")
            
            TextEditor(text: $resultData)
                .frame(height: 200)
                .border(Color.gray)
            
            Button("Save Result") {
                _ = DatabaseManager.shared.updateOrderResult(orderId: order.id, resultData: resultData)
                dismiss()
            }
            
            Button("Cancel") {
                dismiss()
            }
        }
        .padding()
        .frame(width: 500, height: 400)
    }
}
