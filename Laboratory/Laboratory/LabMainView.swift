import SwiftUI
import AppKit

struct LabMainView: View {
    let userId: Int
    let userRole: String
    let userName: String
    
    @State private var pendingOrders: [LabOrder] = []
    @State private var completedOrders: [LabOrder] = []
    @State private var selectedOrderId: Int?
    @State private var resultText = ""
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var alertTitle = ""
    @State private var refreshTimer: Timer?
    @State private var selectedTab = 0
    @State private var searchText = ""
    @State private var selectedCompletedOrder: LabOrder?
    
    var isLabTechnician: Bool { userRole == "lab_technician" }
    var isDoctor: Bool { userRole == "doctor" }
    
    var filteredPendingOrders: [LabOrder] {
        var orders = pendingOrders
        if isDoctor {
            orders = orders.filter { $0.doctorId == userId }
        }
        if !searchText.isEmpty {
            orders = orders.filter {
                $0.patientName.localizedCaseInsensitiveContains(searchText) ||
                $0.analysisType.localizedCaseInsensitiveContains(searchText)
            }
        }
        return orders
    }
    
    var filteredCompletedOrders: [LabOrder] {
        var orders = completedOrders
        if isDoctor {
            orders = orders.filter { $0.doctorId == userId }
        }
        if !searchText.isEmpty {
            orders = orders.filter {
                $0.patientName.localizedCaseInsensitiveContains(searchText) ||
                $0.analysisType.localizedCaseInsensitiveContains(searchText)
            }
        }
        return orders
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Верхняя панель
            HStack {
                Image(systemName: "microscope.circle.fill")
                    .font(.system(size: 36))
                    .foregroundColor(.blue)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Лабораторная система")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    Text("\(isLabTechnician ? "Лаборант" : "Врач"): \(userName)")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                
                Spacer()
                
                HStack(spacing: 20) {
                    VStack(spacing: 2) {
                        Text("\(filteredPendingOrders.count)").font(.title2).fontWeight(.bold).foregroundColor(.orange)
                        Text("В работе").font(.caption2).foregroundColor(.gray)
                    }
                    VStack(spacing: 2) {
                        Text("\(filteredCompletedOrders.count)").font(.title2).fontWeight(.bold).foregroundColor(.green)
                        Text("Готово").font(.caption2).foregroundColor(.gray)
                    }
                }
                
                Divider().frame(height: 30)
                
                Button(action: refreshAll) {
                    Image(systemName: "arrow.clockwise")
                    Text("Обновить")
                }
                .buttonStyle(.bordered)
            }
            .padding()
            .background(Color.gray.opacity(0.05))
            
            Divider()
            
            // Поиск
            HStack {
                Image(systemName: "magnifyingglass").foregroundColor(.gray)
                TextField("Поиск по пациенту или анализу...", text: $searchText)
                    .textFieldStyle(.plain)
            }
            .padding(8)
            .background(Color.gray.opacity(0.1))
            .cornerRadius(8)
            .padding(.horizontal)
            .padding(.top, 10)
            
            // Табы
            Picker("", selection: $selectedTab) {
                Text("В работе (\(filteredPendingOrders.count))").tag(0)
                Text("Готово (\(filteredCompletedOrders.count))").tag(1)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.vertical, 10)
            
            // Основное содержание
            HSplitView {
                // Список заказов
                if selectedTab == 0 {
                    List(filteredPendingOrders) { order in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(order.patientName).font(.headline)
                                Spacer()
                                Text("В процессе")
                                    .font(.caption2)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Color.orange.opacity(0.2))
                                    .foregroundColor(.orange)
                                    .cornerRadius(8)
                            }
                            Text(order.analysisType).font(.caption).foregroundColor(.blue)
                            Text("Назначил: \(order.doctorName)").font(.caption2).foregroundColor(.gray)
                            Text(order.createdAt).font(.caption2).foregroundColor(.gray)
                        }
                        .padding(.vertical, 6)
                        .background(selectedOrderId == order.id ? Color.blue.opacity(0.1) : Color.clear)
                        .onTapGesture {
                            selectedOrderId = order.id
                            selectedCompletedOrder = nil
                        }
                    }
                    .listStyle(.sidebar)
                    .frame(minWidth: 300)
                } else {
                    List(filteredCompletedOrders) { order in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(order.patientName).font(.headline)
                                Spacer()
                                Text("Готово")
                                    .font(.caption2)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Color.green.opacity(0.2))
                                    .foregroundColor(.green)
                                    .cornerRadius(8)
                            }
                            Text(order.analysisType).font(.caption).foregroundColor(.green)
                            Text(order.completedAt ?? "").font(.caption2).foregroundColor(.gray)
                        }
                        .padding(.vertical, 6)
                        .background(selectedCompletedOrder?.id == order.id ? Color.blue.opacity(0.1) : Color.clear)
                        .onTapGesture {
                            selectedCompletedOrder = order
                            selectedOrderId = nil
                        }
                    }
                    .listStyle(.sidebar)
                    .frame(minWidth: 300)
                }
                
                // Детали и ввод результата
                if selectedTab == 0 {
                    if let orderId = selectedOrderId,
                       let order = filteredPendingOrders.first(where: { $0.id == orderId }) {
                        
                        ScrollView {
                            VStack(alignment: .leading, spacing: 20) {
                                // Информация о заказе
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack {
                                        Image(systemName: "person.circle.fill").font(.title).foregroundColor(.blue)
                                        VStack(alignment: .leading) {
                                            Text(order.patientName).font(.largeTitle).fontWeight(.bold)
                                            Text("Пациент").font(.caption).foregroundColor(.gray)
                                        }
                                    }
                                    Divider()
                                    HStack {
                                        Image(systemName: "stethoscope").frame(width: 24).foregroundColor(.blue)
                                        Text("Тип анализа:").fontWeight(.semibold).frame(width: 100, alignment: .leading)
                                        Text(order.analysisType)
                                        Spacer()
                                    }
                                    HStack {
                                        Image(systemName: "person.fill").frame(width: 24).foregroundColor(.blue)
                                        Text("Назначил:").fontWeight(.semibold).frame(width: 100, alignment: .leading)
                                        Text(order.doctorName)
                                        Spacer()
                                    }
                                    HStack {
                                        Image(systemName: "calendar").frame(width: 24).foregroundColor(.blue)
                                        Text("Дата:").fontWeight(.semibold).frame(width: 100, alignment: .leading)
                                        Text(order.createdAt)
                                        Spacer()
                                    }
                                }
                                .padding()
                                .background(Color.gray.opacity(0.05))
                                .cornerRadius(12)
                                
                                if isLabTechnician {
                                    // Ввод результата (только для лаборанта)
                                    VStack(alignment: .leading, spacing: 15) {
                                        Text("Результат анализа")
                                            .font(.title2)
                                            .fontWeight(.semibold)
                                        
                                        TextEditor(text: $resultText)
                                            .font(.body)
                                            .frame(minHeight: 200)
                                            .padding(10)
                                            .background(Color.white)
                                            .cornerRadius(8)
                                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.3), lineWidth: 1))
                                        
                                        HStack {
                                            Button(action: { saveResult(orderId: order.id) }) {
                                                Text("Сохранить и отправить")
                                                    .frame(maxWidth: .infinity)
                                            }
                                            .buttonStyle(.borderedProminent)
                                            .disabled(resultText.isEmpty)
                                            
                                            Button(action: { resultText = "" }) {
                                                Text("Очистить")
                                                    .frame(maxWidth: .infinity)
                                            }
                                            .buttonStyle(.bordered)
                                        }
                                    }
                                    .padding()
                                    .background(Color.gray.opacity(0.05))
                                    .cornerRadius(12)
                                } else {
                                    // Для врача - только просмотр
                                    VStack(alignment: .leading, spacing: 15) {
                                        Label("Информация", systemImage: "info.circle")
                                            .font(.title2)
                                            .fontWeight(.semibold)
                                        
                                        HStack {
                                            Image(systemName: "clock")
                                            Text("Анализ ожидает выполнения в лаборатории")
                                            Spacer()
                                        }
                                        .font(.caption)
                                        .foregroundColor(.orange)
                                        .padding()
                                        .background(Color.orange.opacity(0.1))
                                        .cornerRadius(8)
                                    }
                                    .padding()
                                    .background(Color.gray.opacity(0.05))
                                    .cornerRadius(12)
                                }
                            }
                            .padding()
                        }
                    } else {
                        VStack(spacing: 20) {
                            Image(systemName: "clipboard").font(.system(size: 80)).foregroundColor(.gray.opacity(0.5))
                            Text("Выберите анализ").font(.title2).foregroundColor(.gray)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                } else {
                    if let order = selectedCompletedOrder {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 20) {
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack {
                                        Image(systemName: "person.circle.fill").font(.title).foregroundColor(.green)
                                        VStack(alignment: .leading) {
                                            Text(order.patientName).font(.largeTitle).fontWeight(.bold)
                                            Text("Пациент").font(.caption).foregroundColor(.gray)
                                        }
                                    }
                                    Divider()
                                    HStack {
                                        Image(systemName: "stethoscope").frame(width: 24).foregroundColor(.blue)
                                        Text("Тип анализа:").fontWeight(.semibold).frame(width: 100, alignment: .leading)
                                        Text(order.analysisType)
                                        Spacer()
                                    }
                                    HStack {
                                        Image(systemName: "person.fill").frame(width: 24).foregroundColor(.blue)
                                        Text("Назначил:").fontWeight(.semibold).frame(width: 100, alignment: .leading)
                                        Text(order.doctorName)
                                        Spacer()
                                    }
                                    HStack {
                                        Image(systemName: "calendar").frame(width: 24).foregroundColor(.blue)
                                        Text("Выполнен:").fontWeight(.semibold).frame(width: 100, alignment: .leading)
                                        Text(order.completedAt ?? "")
                                        Spacer()
                                    }
                                }
                                .padding()
                                .background(Color.gray.opacity(0.05))
                                .cornerRadius(12)
                                
                                VStack(alignment: .leading, spacing: 15) {
                                    Text("Результат анализа")
                                        .font(.title2)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.green)
                                    
                                    Text(order.result ?? "Результат не указан")
                                        .font(.body)
                                        .padding()
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(Color.green.opacity(0.05))
                                        .cornerRadius(8)
                                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.green.opacity(0.3), lineWidth: 1))
                                }
                                .padding()
                                .background(Color.gray.opacity(0.05))
                                .cornerRadius(12)
                            }
                            .padding()
                        }
                    } else {
                        VStack(spacing: 20) {
                            Image(systemName: "doc.text.magnifyingglass").font(.system(size: 80)).foregroundColor(.gray.opacity(0.5))
                            Text("Выберите готовый анализ").font(.title2).foregroundColor(.gray)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
        }
        .onAppear {
            refreshAll()
            startAutoRefresh()
        }
        .onDisappear {
            stopAutoRefresh()
        }
        .alert(alertTitle, isPresented: $showingAlert) {
            Button("OK") { }
        } message: {
            Text(alertMessage)
        }
    }
    
    func refreshAll() {
        pendingOrders = DatabaseManager.shared.fetchPendingLabOrdersDetailed()
        completedOrders = DatabaseManager.shared.fetchCompletedLabOrdersDetailed()
    }
    
    func startAutoRefresh() {
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 10.0, repeats: true) { _ in
            refreshAll()
        }
    }
    
    func stopAutoRefresh() {
        refreshTimer?.invalidate()
        refreshTimer = nil
    }
    
    func saveResult(orderId: Int) {
        guard !resultText.isEmpty else {
            alertTitle = "Ошибка"
            alertMessage = "Введите результат анализа"
            showingAlert = true
            return
        }
        
        if DatabaseManager.shared.updateLabResult(orderId: orderId, result: resultText) {
            resultText = ""
            selectedOrderId = nil
            refreshAll()
            alertTitle = "Успешно!"
            alertMessage = "Результат сохранён и отправлен"
            showingAlert = true
        } else {
            alertTitle = "Ошибка"
            alertMessage = "Не удалось сохранить результат"
            showingAlert = true
        }
    }
}
