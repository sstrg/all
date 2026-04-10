struct LabOrder: Identifiable {
    let id: Int
    let patientId: Int
    let doctorId: Int
    let orderDate: String
    let analysisType: String
    let status: String // in_progress / ready
    let resultData: String?
    let resultDate: String?
    let otherName: String // patient name for doctor, doctor name for patient
}
