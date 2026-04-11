import Foundation
import PostgresClientKit
import CryptoKit

class DatabaseManager {
    static let shared = DatabaseManager()
    private var connection: PostgresConnection?
    
    // Настройки подключения к серверной PostgreSQL
    // ⚠️ ЗАМЕНИТЕ ЭТИ ЗНАЧЕНИЯ НА ВАШИ РЕАЛЬНЫЕ ДАННЫЕ СЕРВЕРА
    private let host = "your-server-ip.com"     // IP или домен сервера
    private let port = 5432                      // Порт PostgreSQL (обычно 5432)
    private let database = "med"                 // Название БД
    private let user = "postgres"                // Пользователь БД
    private let password = "your_password"       // Пароль от БД
    
    // Для SSL подключения (рекомендуется для сервера)
    private let useSSL = true                    // Включить SSL для безопасности
    
    private init() {
        setupConnection()
    }
    
    private func setupConnection() {
        var configuration = PostgresClientKit.ConnectionConfiguration()
        configuration.host = host
        configuration.port = port
        configuration.database = database
        configuration.user = user
        configuration.credential = .scramSHA256(password: password)
        
        // Настройки для серверного подключения
        configuration.ssl = useSSL ? .require : .disable
        configuration.connectionTimeout = 15      // Таймаут подключения (секунды)
        configuration.automaticReconnection = true
        
        // Дополнительные параметры для стабильности
        configuration.socketFactory = .default
        
        do {
            connection = try PostgresConnection(configuration: configuration)
            print("✅ Подключение к серверу PostgreSQL установлено")
            print("📡 Сервер: \(host):\(port)")
            print("🗄️ База данных: \(database)")
            print("👤 Пользователь: \(user)")
            
            // Проверяем соединение
            testConnection()
            
        } catch {
            print("❌ Ошибка подключения к серверу PostgreSQL: \(error)")
            print("\n⚠️ ПРОВЕРЬТЕ:")
            print("   1. Доступен ли сервер по адресу: \(host)")
            print("   2. Открыт ли порт \(port) на сервере")
            print("   3. Правильные ли логин/пароль")
            print("   4. Настроен ли удаленный доступ в pg_hba.conf")
            print("   5. Не блокирует ли брандмауэр подключение")
        }
    }
    
    private func testConnection() {
        let testQuery = "SELECT version(), now() as server_time"
        if let results = executeQuery(testQuery) {
            print("✅ Сервер PostgreSQL доступен")
            if let row = results.first {
                if let version = row["version"] as? String {
                    print("📊 Версия: \(version.prefix(50))...")
                }
            }
        } else {
            print("⚠️ Проблема с выполнением тестового запроса")
        }
    }
    
    // MARK: - Основные методы работы с БД
    
    private func executeQuery(_ query: String) -> [[String: Any]]? {
        guard let connection = connection else {
            print("❌ Нет соединения с БД")
            return nil
        }
        
        do {
            let statement = try connection.prepareStatement(text: query)
            defer { try? statement.close() }
            
            let cursor = try statement.execute()
            defer { try? cursor.close() }
            
            var results: [[String: Any]] = []
            let columns = cursor.columns
            
            for row in cursor {
                var resultRow: [String: Any] = [:]
                for (index, column) in columns.enumerated() {
                    do {
                        let value = try row.columns[index].string()
                        resultRow[column.name] = value
                    } catch {
                        resultRow[column.name] = nil
                    }
                }
                results.append(resultRow)
            }
            return results
        } catch {
            print("❌ Ошибка выполнения запроса: \(error)")
            return nil
        }
    }
    
    private func executeNonQuery(_ query: String) -> Bool {
        guard let connection = connection else {
            print("❌ Нет соединения с БД")
            return false
        }
        
        do {
            let statement = try connection.prepareStatement(text: query)
            defer { try? statement.close() }
            
            let cursor = try statement.execute()
            defer { try? cursor.close() }
            
            return true
        } catch {
            print("❌ Ошибка выполнения запроса: \(error)")
            return false
        }
    }
    
    // MARK: - Аутентификация
    
    func authenticateUser(email: String, passwordHash: String) -> (id: Int, role: String, twofaSecret: String)? {
        let query = """
            SELECT id, role, COALESCE(twofa_secret, '') as twofa_secret 
            FROM users 
            WHERE email = '\(email)' AND password_hash = '\(passwordHash)'
        """
        
        if let results = executeQuery(query), let row = results.first {
            let id = Int(row["id"] as? String ?? "0") ?? 0
            let role = row["role"] as? String ?? ""
            let secret = row["twofa_secret"] as? String ?? ""
            return (id, role, secret)
        }
        return nil
    }
    
    // MARK: - Регистрация
    
    func registerUser(email: String, passwordHash: String, role: String, fullName: String) -> Bool {
        let checkQuery = "SELECT id FROM users WHERE email = '\(email)'"
        if let results = executeQuery(checkQuery), !results.isEmpty {
            return false
        }
        
        let insertQuery = """
            INSERT INTO users (email, password_hash, role, full_name, twofa_secret)
            VALUES ('\(email)', '\(passwordHash)', '\(role)', '\(fullName)', '')
        """
        return executeNonQuery(insertQuery)
    }
    
    func userExists(email: String) -> Bool {
        let query = "SELECT id FROM users WHERE email = '\(email)'"
        let results = executeQuery(query)
        return results?.isEmpty == false
    }
    
    // MARK: - Работа с пациентами
    
    func savePatientInfo(email: String, phone: String, birthDate: Date, address: String) {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        let birthDateString = dateFormatter.string(from: birthDate)
        
        let escapedAddress = address.replacingOccurrences(of: "'", with: "''")
        let escapedPhone = phone.replacingOccurrences(of: "'", with: "''")
        
        _ = executeNonQuery("""
            INSERT INTO patient_info (email, phone, birth_date, address)
            VALUES ('\(email)', '\(escapedPhone)', '\(birthDateString)', '\(escapedAddress)')
            ON CONFLICT(email) DO UPDATE SET
                phone = EXCLUDED.phone,
                birth_date = EXCLUDED.birth_date,
                address = EXCLUDED.address
        """)
    }
    
    func getAllPatients() -> [(id: Int, name: String, email: String)] {
        var patients: [(Int, String, String)] = []
        let query = "SELECT id, full_name, email FROM users WHERE role = 'patient' ORDER BY full_name"
        
        if let results = executeQuery(query) {
            for row in results {
                let id = Int(row["id"] as? String ?? "0") ?? 0
                let name = row["full_name"] as? String ?? ""
                let email = row["email"] as? String ?? ""
                patients.append((id, name, email))
            }
        }
        return patients
    }
    
    func getPatientInfo(patientId: Int) -> (name: String, email: String, phone: String, birthDate: String, address: String)? {
        let query = """
            SELECT u.full_name, u.email, 
                   COALESCE(p.phone, '') as phone, 
                   COALESCE(p.birth_date::TEXT, '') as birth_date, 
                   COALESCE(p.address, '') as address
            FROM users u
            LEFT JOIN patient_info p ON u.email = p.email
            WHERE u.id = \(patientId) AND u.role = 'patient'
        """
        
        if let results = executeQuery(query), let row = results.first {
            let name = row["full_name"] as? String ?? ""
            let email = row["email"] as? String ?? ""
            let phone = row["phone"] as? String ?? ""
            let birthDate = row["birth_date"] as? String ?? ""
            let address = row["address"] as? String ?? ""
            return (name, email, phone, birthDate, address)
        }
        return nil
    }
    
    func fetchPatients(forDoctorId doctorId: Int) -> [(id: Int, name: String)] {
        var patients: [(Int, String)] = []
        let query = """
            SELECT DISTINCT u.id, u.full_name 
            FROM users u 
            JOIN medical_records mr ON u.id = mr.patient_id 
            WHERE mr.doctor_id = \(doctorId)
        """
        
        if let results = executeQuery(query) {
            for row in results {
                let id = Int(row["id"] as? String ?? "0") ?? 0
                let name = row["full_name"] as? String ?? ""
                patients.append((id, name))
            }
        }
        return patients
    }
    
    // MARK: - Медицинские записи
    
    func addMedicalRecord(patientId: Int, doctorId: Int, diagnosis: String, treatment: String, prescription: String) {
        let escapedDiagnosis = diagnosis.replacingOccurrences(of: "'", with: "''")
        let escapedTreatment = treatment.replacingOccurrences(of: "'", with: "''")
        let escapedPrescription = prescription.replacingOccurrences(of: "'", with: "''")
        
        _ = executeNonQuery("""
            INSERT INTO medical_records (patient_id, doctor_id, diagnosis, treatment, prescription)
            VALUES (\(patientId), \(doctorId), '\(escapedDiagnosis)', '\(escapedTreatment)', '\(escapedPrescription)')
        """)
    }
    
    func getPatientHistory(patientId: Int) -> [(diagnosis: String, treatment: String, prescription: String, date: String)] {
        var records: [(String, String, String, String)] = []
        let query = """
            SELECT diagnosis, treatment, prescription, created_at::TEXT as created_at
            FROM medical_records 
            WHERE patient_id = \(patientId) 
            ORDER BY created_at DESC
        """
        
        if let results = executeQuery(query) {
            for row in results {
                let diagnosis = row["diagnosis"] as? String ?? ""
                let treatment = row["treatment"] as? String ?? ""
                let prescription = row["prescription"] as? String ?? ""
                let date = row["created_at"] as? String ?? ""
                records.append((diagnosis, treatment, prescription, date))
            }
        }
        return records
    }
    
    func deletePatient(patientId: Int) -> Bool {
        _ = executeNonQuery("BEGIN")
        let success = executeNonQuery("DELETE FROM users WHERE id = \(patientId) AND role = 'patient'")
        if success {
            _ = executeNonQuery("COMMIT")
            return true
        } else {
            _ = executeNonQuery("ROLLBACK")
            return false
        }
    }
    
    func updateMedicalRecord(recordId: Int, diagnosis: String, treatment: String, prescription: String) -> Bool {
        let escapedDiagnosis = diagnosis.replacingOccurrences(of: "'", with: "''")
        let escapedTreatment = treatment.replacingOccurrences(of: "'", with: "''")
        let escapedPrescription = prescription.replacingOccurrences(of: "'", with: "''")
        
        return executeNonQuery("""
            UPDATE medical_records 
            SET diagnosis = '\(escapedDiagnosis)', 
                treatment = '\(escapedTreatment)', 
                prescription = '\(escapedPrescription)'
            WHERE id = \(recordId)
        """)
    }
    
    func deleteMedicalRecord(recordId: Int) -> Bool {
        return executeNonQuery("DELETE FROM medical_records WHERE id = \(recordId)")
    }
    
    func getMedicalRecordId(patientId: Int, date: String) -> Int? {
        let query = """
            SELECT id FROM medical_records 
            WHERE patient_id = \(patientId) 
            AND created_at::TEXT = '\(date)'
        """
        
        if let results = executeQuery(query), let row = results.first {
            return Int(row["id"] as? String ?? "0") ?? 0
        }
        return nil
    }
    
    // MARK: - Лабораторные анализы
    
    func orderLabAnalysis(patientId: Int, doctorId: Int, analysisType: String) {
        let escapedType = analysisType.replacingOccurrences(of: "'", with: "''")
        _ = executeNonQuery("""
            INSERT INTO lab_orders (patient_id, doctor_id, analysis_type, status, created_at)
            VALUES (\(patientId), \(doctorId), '\(escapedType)', 'pending', CURRENT_TIMESTAMP)
        """)
        print("✅ Анализ назначен")
    }
    
    func fetchPendingLabOrders() -> [(id: Int, patientName: String, analysisType: String, createdAt: String, status: String)] {
        var orders: [(Int, String, String, String, String)] = []
        let query = """
            SELECT lo.id, u.full_name, lo.analysis_type, lo.created_at::TEXT as created_at, lo.status
            FROM lab_orders lo 
            JOIN users u ON lo.patient_id = u.id 
            WHERE lo.status = 'pending'
            ORDER BY lo.created_at DESC
        """
        
        if let results = executeQuery(query) {
            for row in results {
                let id = Int(row["id"] as? String ?? "0") ?? 0
                let name = row["full_name"] as? String ?? ""
                let type = row["analysis_type"] as? String ?? ""
                let createdAt = row["created_at"] as? String ?? ""
                let status = row["status"] as? String ?? ""
                orders.append((id, name, type, createdAt, status))
            }
        }
        return orders
    }
    
    func fetchCompletedLabOrders() -> [(id: Int, patientName: String, analysisType: String, completedAt: String, result: String)] {
        var orders: [(Int, String, String, String, String)] = []
        let query = """
            SELECT lo.id, u.full_name, lo.analysis_type, 
                   COALESCE(lo.completed_at::TEXT, lo.created_at::TEXT) as completed_at,
                   COALESCE(lo.result, '') as result
            FROM lab_orders lo 
            JOIN users u ON lo.patient_id = u.id 
            WHERE lo.status = 'ready'
            ORDER BY lo.completed_at DESC
        """
        
        if let results = executeQuery(query) {
            for row in results {
                let id = Int(row["id"] as? String ?? "0") ?? 0
                let name = row["full_name"] as? String ?? ""
                let type = row["analysis_type"] as? String ?? ""
                let completedAt = row["completed_at"] as? String ?? ""
                let result = row["result"] as? String ?? ""
                orders.append((id, name, type, completedAt, result))
            }
        }
        return orders
    }
    
    func updateLabResult(orderId: Int, result: String) -> Bool {
        let escapedResult = result.replacingOccurrences(of: "'", with: "''")
        return executeNonQuery("""
            UPDATE lab_orders 
            SET result = '\(escapedResult)', 
                status = 'ready',
                completed_at = CURRENT_TIMESTAMP
            WHERE id = \(orderId)
        """)
    }
    
    func getDatabasePath() -> String {
        return "postgresql://\(user)@\(host):\(port)/\(database)"
    }
    
    // MARK: - Вспомогательные методы
    
    func getUserInfo(byId userId: Int) -> (fullName: String, email: String, role: String)? {
        let query = "SELECT full_name, email, role FROM users WHERE id = \(userId)"
        
        if let results = executeQuery(query), let row = results.first {
            let fullName = row["full_name"] as? String ?? ""
            let email = row["email"] as? String ?? ""
            let role = row["role"] as? String ?? ""
            return (fullName, email, role)
        }
        return nil
    }
    
    func getUserEmail(byId userId: Int) -> String? {
        let query = "SELECT email FROM users WHERE id = \(userId)"
        if let results = executeQuery(query), let row = results.first {
            return row["email"] as? String
        }
        return nil
    }
    
    func getDoctorPendingOrdersCount(doctorId: Int) -> Int {
        let query = "SELECT COUNT(*) as count FROM lab_orders WHERE doctor_id = \(doctorId) AND status = 'pending'"
        if let results = executeQuery(query), let row = results.first,
           let countStr = row["count"] as? String,
           let count = Int(countStr) {
            return count
        }
        return 0
    }
    
    func getDoctorCompletedOrdersCount(doctorId: Int) -> Int {
        let query = "SELECT COUNT(*) as count FROM lab_orders WHERE doctor_id = \(doctorId) AND status = 'ready'"
        if let results = executeQuery(query), let row = results.first,
           let countStr = row["count"] as? String,
           let count = Int(countStr) {
            return count
        }
        return 0
    }
}

struct LabOrder {
    let id: Int
    let patientId: Int
    let patientName: String
    let doctorId: Int
    let doctorName: String
    let analysisType: String
    let status: String
    let result: String?
    let createdAt: String
    let completedAt: String?
}
