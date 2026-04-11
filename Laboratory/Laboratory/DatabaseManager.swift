import Foundation
import PostgresClientKit
import CryptoKit

class DatabaseManager {
    static let shared = DatabaseManager()
    private var connection: PostgresConnection?
    
    // Настройки подключения к PostgreSQL (те же, что и в DoctorWorkstation)
    // ⚠️ ЗАМЕНИТЕ НА ВАШИ РЕАЛЬНЫЕ ДАННЫЕ СЕРВЕРА
    private let host = "your-server-ip.com"     // IP вашего сервера
    private let port = 5432
    private let database = "med"
    private let user = "postgres"
    private let password = "your_password"       // Ваш пароль
    
    private let useSSL = false                   // Для локальной сети отключаем SSL
    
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
        configuration.ssl = useSSL ? .require : .disable
        configuration.connectionTimeout = 15
        configuration.automaticReconnection = true
        
        do {
            connection = try PostgresConnection(configuration: configuration)
            print("✅ Лабораторная система: подключение к PostgreSQL установлено")
            print("📡 Сервер: \(host):\(port)")
            print("🗄️ База данных: \(database)")
        } catch {
            print("❌ Ошибка подключения к PostgreSQL: \(error)")
            print("\n⚠️ ПРОВЕРЬТЕ:")
            print("   1. Доступен ли сервер по адресу: \(host)")
            print("   2. Открыт ли порт \(port) на сервере")
            print("   3. Правильные ли логин/пароль")
            print("   4. Настроен ли удаленный доступ в pg_hba.conf")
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
        print("🔍 Лабораторная система: аутентификация \(email)")
        
        let query = """
            SELECT id, role, COALESCE(twofa_secret, '') as twofa_secret 
            FROM users 
            WHERE email = '\(email)' AND password_hash = '\(passwordHash)'
        """
        
        if let results = executeQuery(query), let row = results.first {
            let id = Int(row["id"] as? String ?? "0") ?? 0
            let role = row["role"] as? String ?? ""
            let secret = row["twofa_secret"] as? String ?? ""
            print("✅ Успешная аутентификация: \(email), роль: \(role)")
            return (id, role, secret)
        }
        
        print("❌ Ошибка аутентификации: \(email)")
        return nil
    }
    
    // MARK: - Получение информации о пользователе
    
    func getUserInfo(byId userId: Int) -> (fullName: String, email: String, role: String)? {
        let query = "SELECT full_name, email, role FROM users WHERE id = \(userId)"
        
        if let results = executeQuery(query), let row = results.first {
            return (
                row["full_name"] as? String ?? "",
                row["email"] as? String ?? "",
                row["role"] as? String ?? ""
            )
        }
        return nil
    }
    
    // MARK: - Лабораторные заказы
    
    func fetchPendingLabOrdersDetailed() -> [LabOrder] {
        var orders: [LabOrder] = []
        let query = """
            SELECT lo.id, lo.patient_id, lo.doctor_id, lo.analysis_type, 
                   lo.status, lo.result, lo.created_at::TEXT as created_at, 
                   lo.completed_at::TEXT as completed_at,
                   u.full_name as patient_name, d.full_name as doctor_name
            FROM lab_orders lo 
            JOIN users u ON lo.patient_id = u.id 
            JOIN users d ON lo.doctor_id = d.id
            WHERE lo.status = 'pending'
            ORDER BY lo.created_at DESC
        """
        
        if let results = executeQuery(query) {
            for row in results {
                orders.append(LabOrder(
                    id: Int(row["id"] as? String ?? "0") ?? 0,
                    patientId: Int(row["patient_id"] as? String ?? "0") ?? 0,
                    patientName: row["patient_name"] as? String ?? "",
                    doctorId: Int(row["doctor_id"] as? String ?? "0") ?? 0,
                    doctorName: row["doctor_name"] as? String ?? "",
                    analysisType: row["analysis_type"] as? String ?? "",
                    status: row["status"] as? String ?? "",
                    result: row["result"] as? String,
                    createdAt: row["created_at"] as? String ?? "",
                    completedAt: row["completed_at"] as? String
                ))
            }
        }
        print("📋 Загружено pending заказов: \(orders.count)")
        return orders
    }
    
    func fetchCompletedLabOrdersDetailed() -> [LabOrder] {
        var orders: [LabOrder] = []
        let query = """
            SELECT lo.id, lo.patient_id, lo.doctor_id, lo.analysis_type, 
                   lo.status, lo.result, lo.created_at::TEXT as created_at, 
                   lo.completed_at::TEXT as completed_at,
                   u.full_name as patient_name, d.full_name as doctor_name
            FROM lab_orders lo 
            JOIN users u ON lo.patient_id = u.id 
            JOIN users d ON lo.doctor_id = d.id
            WHERE lo.status = 'ready'
            ORDER BY lo.completed_at DESC
        """
        
        if let results = executeQuery(query) {
            for row in results {
                orders.append(LabOrder(
                    id: Int(row["id"] as? String ?? "0") ?? 0,
                    patientId: Int(row["patient_id"] as? String ?? "0") ?? 0,
                    patientName: row["patient_name"] as? String ?? "",
                    doctorId: Int(row["doctor_id"] as? String ?? "0") ?? 0,
                    doctorName: row["doctor_name"] as? String ?? "",
                    analysisType: row["analysis_type"] as? String ?? "",
                    status: row["status"] as? String ?? "",
                    result: row["result"] as? String,
                    createdAt: row["created_at"] as? String ?? "",
                    completedAt: row["completed_at"] as? String
                ))
            }
        }
        print("📋 Загружено completed заказов: \(orders.count)")
        return orders
    }
    
    func updateLabResult(orderId: Int, result: String) -> Bool {
        let escapedResult = result.replacingOccurrences(of: "'", with: "''")
        let success = executeNonQuery("""
            UPDATE lab_orders 
            SET result = '\(escapedResult)', 
                status = 'ready',
                completed_at = CURRENT_TIMESTAMP
            WHERE id = \(orderId)
        """)
        
        if success {
            print("✅ Результат анализа #\(orderId) сохранен")
        } else {
            print("❌ Ошибка сохранения результата #\(orderId)")
        }
        
        return success
    }
    
    // MARK: - Для врачебной функциональности (если нужно)
    
    func orderLabAnalysis(patientId: Int, doctorId: Int, analysisType: String) {
        let escapedType = analysisType.replacingOccurrences(of: "'", with: "''")
        _ = executeNonQuery("""
            INSERT INTO lab_orders (patient_id, doctor_id, analysis_type, status, created_at)
            VALUES (\(patientId), \(doctorId), '\(escapedType)', 'pending', CURRENT_TIMESTAMP)
        """)
        print("✅ Новый анализ назначен: \(analysisType)")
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
}

struct LabOrder: Identifiable, Hashable {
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
    
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
    static func == (lhs: LabOrder, rhs: LabOrder) -> Bool { lhs.id == rhs.id }
}
