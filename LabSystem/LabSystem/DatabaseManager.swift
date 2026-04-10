import SQLite3
import Foundation

class DatabaseManager {
    static let shared = DatabaseManager()
    private var db: OpaquePointer?
    
    private init() {
        setupDatabase()
    }
    
    func setupDatabase() {
        let fileURL = try! FileManager.default.url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: false)
            .appendingPathComponent("lab_system.sqlite")
        
        if sqlite3_open(fileURL.path, &db) != SQLITE_OK {
            print("Error opening database")
            return
        }
        
        let createUsersTable = """
        CREATE TABLE IF NOT EXISTS users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            email TEXT UNIQUE NOT NULL,
            password_hash TEXT NOT NULL,
            role TEXT CHECK(role IN ('doctor', 'patient')) NOT NULL,
            full_name TEXT NOT NULL,
            twofa_secret TEXT,
            twofa_enabled INTEGER DEFAULT 0
        );
        """
        
        let createOrdersTable = """
        CREATE TABLE IF NOT EXISTS lab_orders (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            patient_id INTEGER NOT NULL,
            doctor_id INTEGER NOT NULL,
            order_date DATETIME DEFAULT CURRENT_TIMESTAMP,
            analysis_type TEXT NOT NULL,
            status TEXT DEFAULT 'in_progress',
            result_data TEXT,
            result_date DATETIME,
            FOREIGN KEY(patient_id) REFERENCES users(id),
            FOREIGN KEY(doctor_id) REFERENCES users(id)
        );
        """
        
        sqlite3_exec(db, createUsersTable, nil, nil, nil)
        sqlite3_exec(db, createOrdersTable, nil, nil, nil)
        
        // Создаем тестового врача и пациента
        createTestData()
    }
    
    func createTestData() {
        let testDoctor = "INSERT OR IGNORE INTO users (email, password_hash, role, full_name) VALUES ('doctor@lab.com', 'hashed_pass_123', 'doctor', 'Dr. Smith');"
        let testPatient = "INSERT OR IIGNORE INTO users (email, password_hash, role, full_name) VALUES ('patient@example.com', 'hashed_pass_123', 'patient', 'John Doe');"
        
        sqlite3_exec(db, testDoctor, nil, nil, nil)
        sqlite3_exec(db, testPatient, nil, nil, nil)
    }
    
    func registerUser(email: String, password: String, role: String, fullName: String) -> Bool {
        let hash = String(password.hashValue) // В реальном проекте используйте BCrypt
        
        var insertStatement: OpaquePointer?
        let query = "INSERT INTO users (email, password_hash, role, full_name) VALUES (?, ?, ?, ?);"
        
        if sqlite3_prepare_v2(db, query, -1, &insertStatement, nil) == SQLITE_OK {
            sqlite3_bind_text(insertStatement, 1, (email as NSString).utf8String, -1, nil)
            sqlite3_bind_text(insertStatement, 2, (hash as NSString).utf8String, -1, nil)
            sqlite3_bind_text(insertStatement, 3, (role as NSString).utf8String, -1, nil)
            sqlite3_bind_text(insertStatement, 4, (fullName as NSString).utf8String, -1, nil)
            
            if sqlite3_step(insertStatement) == SQLITE_DONE {
                sqlite3_finalize(insertStatement)
                return true
            }
        }
        sqlite3_finalize(insertStatement)
        return false
    }
    
    func loginUser(email: String, password: String) -> User? {
        let hash = String(password.hashValue)
        var queryStatement: OpaquePointer?
        let query = "SELECT id, email, role, full_name, twofa_secret, twofa_enabled FROM users WHERE email = ? AND password_hash = ?;"
        
        if sqlite3_prepare_v2(db, query, -1, &queryStatement, nil) == SQLITE_OK {
            sqlite3_bind_text(queryStatement, 1, (email as NSString).utf8String, -1, nil)
            sqlite3_bind_text(queryStatement, 2, (hash as NSString).utf8String, -1, nil)
            
            if sqlite3_step(queryStatement) == SQLITE_ROW {
                let id = Int(sqlite3_column_int(queryStatement, 0))
                let email = String(cString: sqlite3_column_text(queryStatement, 1))
                let role = String(cString: sqlite3_column_text(queryStatement, 2))
                let fullName = String(cString: sqlite3_column_text(queryStatement, 3))
                let twofaSecret = sqlite3_column_text(queryStatement, 4).map { String(cString: $0) }
                let twofaEnabled = Int(sqlite3_column_int(queryStatement, 5)) == 1
                
                sqlite3_finalize(queryStatement)
                return User(id: id, email: email, role: role, fullName: fullName, twofaSecret: twofaSecret, twofaEnabled: twofaEnabled)
            }
        }
        sqlite3_finalize(queryStatement)
        return nil
    }
    
    func createOrder(patientId: Int, doctorId: Int, analysisType: String) -> Bool {
        var insertStatement: OpaquePointer?
        let query = "INSERT INTO lab_orders (patient_id, doctor_id, analysis_type, status) VALUES (?, ?, ?, 'in_progress');"
        
        if sqlite3_prepare_v2(db, query, -1, &insertStatement, nil) == SQLITE_OK {
            sqlite3_bind_int(insertStatement, 1, Int32(patientId))
            sqlite3_bind_int(insertStatement, 2, Int32(doctorId))
            sqlite3_bind_text(insertStatement, 3, (analysisType as NSString).utf8String, -1, nil)
            
            if sqlite3_step(insertStatement) == SQLITE_DONE {
                sqlite3_finalize(insertStatement)
                return true
            }
        }
        sqlite3_finalize(insertStatement)
        return false
    }
    
    func getOrders(forUserId userId: Int, role: String) -> [LabOrder] {
        var orders: [LabOrder] = []
        var queryStatement: OpaquePointer?
        
        let query: String
        if role == "doctor" {
            query = "SELECT lo.*, p.full_name as patient_name FROM lab_orders lo JOIN users p ON lo.patient_id = p.id WHERE lo.doctor_id = ? ORDER BY lo.order_date DESC;"
        } else {
            query = "SELECT lo.*, d.full_name as doctor_name FROM lab_orders lo JOIN users d ON lo.doctor_id = d.id WHERE lo.patient_id = ? ORDER BY lo.order_date DESC;"
        }
        
        if sqlite3_prepare_v2(db, query, -1, &queryStatement, nil) == SQLITE_OK {
            sqlite3_bind_int(queryStatement, 1, Int32(userId))
            
            while sqlite3_step(queryStatement) == SQLITE_ROW {
                let id = Int(sqlite3_column_int(queryStatement, 0))
                let patientId = Int(sqlite3_column_int(queryStatement, 1))
                let doctorId = Int(sqlite3_column_int(queryStatement, 2))
                let orderDate = String(cString: sqlite3_column_text(queryStatement, 3))
                let analysisType = String(cString: sqlite3_column_text(queryStatement, 4))
                let status = String(cString: sqlite3_column_text(queryStatement, 5))
                let resultData = sqlite3_column_text(queryStatement, 6).map { String(cString: $0) }
                let resultDate = sqlite3_column_text(queryStatement, 7).map { String(cString: $0) }
                let otherName = String(cString: sqlite3_column_text(queryStatement, 8))
                
                orders.append(LabOrder(
                    id: id, patientId: patientId, doctorId: doctorId,
                    orderDate: orderDate, analysisType: analysisType,
                    status: status, resultData: resultData, resultDate: resultDate,
                    otherName: otherName
                ))
            }
        }
        sqlite3_finalize(queryStatement)
        return orders
    }
    
    func updateOrderResult(orderId: Int, resultData: String) -> Bool {
        var updateStatement: OpaquePointer?
        let query = "UPDATE lab_orders SET result_data = ?, status = 'ready', result_date = CURRENT_TIMESTAMP WHERE id = ?;"
        
        if sqlite3_prepare_v2(db, query, -1, &updateStatement, nil) == SQLITE_OK {
            sqlite3_bind_text(updateStatement, 1, (resultData as NSString).utf8String, -1, nil)
            sqlite3_bind_int(updateStatement, 2, Int32(orderId))
            
            if sqlite3_step(updateStatement) == SQLITE_DONE {
                sqlite3_finalize(updateStatement)
                NotificationManager.shared.sendNotification(title: "Result Ready", body: "Analysis result is available")
                return true
            }
        }
        sqlite3_finalize(updateStatement)
        return false
    }
    
    func getPatients() -> [(id: Int, name: String)] {
        var patients: [(Int, String)] = []
        var queryStatement: OpaquePointer?
        let query = "SELECT id, full_name FROM users WHERE role = 'patient';"
        
        if sqlite3_prepare_v2(db, query, -1, &queryStatement, nil) == SQLITE_OK {
            while sqlite3_step(queryStatement) == SQLITE_ROW {
                let id = Int(sqlite3_column_int(queryStatement, 0))
                let name = String(cString: sqlite3_column_text(queryStatement, 1))
                patients.append((id, name))
            }
        }
        sqlite3_finalize(queryStatement)
        return patients
    }
}
