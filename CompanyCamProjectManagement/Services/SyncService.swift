//
//  SyncService.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import Foundation
import Combine

@Observable
class SyncService {
    private let baseURL: String
    private let session: URLSession
    private var syncQueue: OperationQueue
    private var offlineQueue: [SyncOperation] = []
    private var isOnline: Bool = true

    // Real-time updates using WebSocket (simplified)
    private var webSocketTask: URLSessionWebSocketTask?
    private var subscribers: [UUID: (SyncEvent) -> Void] = [:]

    init(baseURL: String) {
        self.baseURL = baseURL

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30.0
        config.waitsForConnectivity = true
        self.session = URLSession(configuration: config)

        self.syncQueue = OperationQueue()
        self.syncQueue.maxConcurrentOperationCount = 3
        self.syncQueue.qualityOfService = .userInitiated

        startNetworkMonitoring()
    }

    // MARK: - Network Monitoring

    private func startNetworkMonitoring() {
        // In production, use NWPathMonitor from Network framework
        // Simplified version here
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name("NetworkStatusChanged"),
            object: nil,
            queue: .main
        ) { [weak self] notification in
            if let online = notification.userInfo?["isOnline"] as? Bool {
                self?.handleNetworkStatusChange(online)
            }
        }
    }

    private func handleNetworkStatusChange(_ online: Bool) {
        isOnline = online

        if online {
            // Process offline queue
            Task {
                await processOfflineQueue()
            }
        }
    }

    // MARK: - Sync Operations

    func syncChecklist(_ checklist: Checklist) async {
        let operation = SyncOperation(
            id: UUID(),
            type: .updateChecklist,
            data: try? JSONEncoder().encode(ChecklistSyncData(from: checklist)),
            timestamp: Date(),
            retryCount: 0
        )

        if isOnline {
            await performSync(operation)
        } else {
            queueOfflineOperation(operation)
        }
    }

    func deleteChecklist(checklistId: UUID) async {
        let operation = SyncOperation(
            id: UUID(),
            type: .deleteChecklist,
            data: try? JSONEncoder().encode(["checklistId": checklistId.uuidString]),
            timestamp: Date(),
            retryCount: 0
        )

        if isOnline {
            await performSync(operation)
        } else {
            queueOfflineOperation(operation)
        }
    }

    func syncTemplate(_ template: ChecklistTemplate) async {
        let operation = SyncOperation(
            id: UUID(),
            type: .updateTemplate,
            data: try? JSONEncoder().encode(TemplateSyncData(from: template)),
            timestamp: Date(),
            retryCount: 0
        )

        if isOnline {
            await performSync(operation)
        } else {
            queueOfflineOperation(operation)
        }
    }

    func deleteTemplate(templateId: UUID) async {
        let operation = SyncOperation(
            id: UUID(),
            type: .deleteTemplate,
            data: try? JSONEncoder().encode(["templateId": templateId.uuidString]),
            timestamp: Date(),
            retryCount: 0
        )

        if isOnline {
            await performSync(operation)
        } else {
            queueOfflineOperation(operation)
        }
    }

    // MARK: - Offline Queue Management

    private func queueOfflineOperation(_ operation: SyncOperation) {
        offlineQueue.append(operation)
        saveOfflineQueue()
    }

    private func processOfflineQueue() async {
        guard isOnline, !offlineQueue.isEmpty else { return }

        let operations = offlineQueue
        offlineQueue.removeAll()

        for operation in operations.sorted(by: { $0.timestamp < $1.timestamp }) {
            await performSync(operation)
        }

        saveOfflineQueue()
    }

    private func saveOfflineQueue() {
        // Save to UserDefaults or local storage
        if let data = try? JSONEncoder().encode(offlineQueue) {
            UserDefaults.standard.set(data, forKey: "offlineQueue")
        }
    }

    private func loadOfflineQueue() {
        if let data = UserDefaults.standard.data(forKey: "offlineQueue"),
           let queue = try? JSONDecoder().decode([SyncOperation].self, from: data) {
            offlineQueue = queue
        }
    }

    // MARK: - Sync Execution

    private func performSync(_ operation: SyncOperation) async {
        do {
            switch operation.type {
            case .updateChecklist:
                try await syncChecklistToBackend(operation)
            case .deleteChecklist:
                try await deleteChecklistFromBackend(operation)
            case .updateTemplate:
                try await syncTemplateToBackend(operation)
            case .deleteTemplate:
                try await deleteTemplateFromBackend(operation)
            }

            // Notify subscribers of successful sync
            notifySubscribers(.synced(operation.type))

        } catch {
            // Handle retry logic
            if operation.retryCount < 3 {
                var retryOperation = operation
                retryOperation.retryCount += 1

                // Exponential backoff
                let delay = pow(2.0, Double(operation.retryCount))
                try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))

                await performSync(retryOperation)
            } else {
                // Max retries exceeded, queue for later
                queueOfflineOperation(operation)
                notifySubscribers(.syncFailed(operation.type, error))
            }
        }
    }

    private func syncChecklistToBackend(_ operation: SyncOperation) async throws {
        guard let data = operation.data,
              let checklistData = try? JSONDecoder().decode(ChecklistSyncData.self, from: data) else {
            throw SyncError.invalidData
        }

        let endpoint = "\(baseURL)/api/checklists/\(checklistData.id)"
        guard let url = URL(string: endpoint) else {
            throw SyncError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "PUT"

        // Use Cognito token from AuthenticationService
        if let token = AuthenticationService.shared.getAccessToken() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = data

        let (_, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw SyncError.serverError
        }
    }

    private func deleteChecklistFromBackend(_ operation: SyncOperation) async throws {
        guard let data = operation.data,
              let json = try? JSONDecoder().decode([String: String].self, from: data),
              let checklistId = json["checklistId"] else {
            throw SyncError.invalidData
        }

        let endpoint = "\(baseURL)/api/checklists/\(checklistId)"
        guard let url = URL(string: endpoint) else {
            throw SyncError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"

        // Use Cognito token from AuthenticationService
        if let token = AuthenticationService.shared.getAccessToken() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let (_, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw SyncError.serverError
        }
    }

    private func syncTemplateToBackend(_ operation: SyncOperation) async throws {
        guard let data = operation.data,
              let templateData = try? JSONDecoder().decode(TemplateSyncData.self, from: data) else {
            throw SyncError.invalidData
        }

        let endpoint = "\(baseURL)/api/templates/\(templateData.id)"
        guard let url = URL(string: endpoint) else {
            throw SyncError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "PUT"

        // Use Cognito token from AuthenticationService
        if let token = AuthenticationService.shared.getAccessToken() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = data

        let (_, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw SyncError.serverError
        }
    }

    private func deleteTemplateFromBackend(_ operation: SyncOperation) async throws {
        guard let data = operation.data,
              let json = try? JSONDecoder().decode([String: String].self, from: data),
              let templateId = json["templateId"] else {
            throw SyncError.invalidData
        }

        let endpoint = "\(baseURL)/api/templates/\(templateId)"
        guard let url = URL(string: endpoint) else {
            throw SyncError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"

        // Use Cognito token from AuthenticationService
        if let token = AuthenticationService.shared.getAccessToken() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let (_, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw SyncError.serverError
        }
    }

    // MARK: - Real-time Updates

    func connectWebSocket() {
        let wsURL = baseURL.replacingOccurrences(of: "https://", with: "wss://") + "/ws"
        guard let url = URL(string: wsURL) else { return }

        webSocketTask = session.webSocketTask(with: url)
        webSocketTask?.resume()
        receiveWebSocketMessage()
    }

    func disconnectWebSocket() {
        webSocketTask?.cancel(with: .goingAway, reason: nil)
        webSocketTask = nil
    }

    private func receiveWebSocketMessage() {
        webSocketTask?.receive { [weak self] result in
            switch result {
            case .success(let message):
                self?.handleWebSocketMessage(message)
                self?.receiveWebSocketMessage() // Continue receiving
            case .failure(let error):
                print("WebSocket error: \(error)")
                // Implement reconnection logic
            }
        }
    }

    private func handleWebSocketMessage(_ message: URLSessionWebSocketTask.Message) {
        switch message {
        case .string(let text):
            if let data = text.data(using: .utf8),
               let event = try? JSONDecoder().decode(SyncEvent.self, from: data) {
                notifySubscribers(event)
            }
        case .data(let data):
            if let event = try? JSONDecoder().decode(SyncEvent.self, from: data) {
                notifySubscribers(event)
            }
        @unknown default:
            break
        }
    }

    // MARK: - Subscription Management

    func subscribe(id: UUID, handler: @escaping (SyncEvent) -> Void) {
        subscribers[id] = handler
    }

    func unsubscribe(id: UUID) {
        subscribers.removeValue(forKey: id)
    }

    private func notifySubscribers(_ event: SyncEvent) {
        for (_, handler) in subscribers {
            handler(event)
        }
    }

    // MARK: - Conflict Resolution

    func resolveConflict(
        local: Checklist,
        remote: ChecklistSyncData,
        strategy: ConflictResolutionStrategy
    ) -> Checklist {
        switch strategy {
        case .useLocal:
            return local
        case .useRemote:
            return remote.toChecklist()
        case .merge:
            return mergeChecklists(local: local, remote: remote)
        case .manual:
            // In production, this would prompt the user
            return local
        }
    }

    private func mergeChecklists(local: Checklist, remote: ChecklistSyncData) -> Checklist {
        // Simple merge strategy: use the most recent updates
        if local.updatedAt > remote.updatedAt {
            return local
        } else {
            return remote.toChecklist()
        }
    }
}

// MARK: - Supporting Types

struct SyncOperation: Codable {
    let id: UUID
    let type: SyncOperationType
    let data: Data?
    let timestamp: Date
    var retryCount: Int
}

enum SyncOperationType: String, Codable {
    case updateChecklist
    case deleteChecklist
    case updateTemplate
    case deleteTemplate
}

enum SyncEvent: Codable {
    case synced(SyncOperationType)
    case syncFailed(SyncOperationType, Error)
    case remoteUpdate(String) // Entity ID
    case conflictDetected(String) // Entity ID

    enum CodingKeys: String, CodingKey {
        case type, operationType, entityId, error
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)

        switch type {
        case "synced":
            let opType = try container.decode(SyncOperationType.self, forKey: .operationType)
            self = .synced(opType)
        case "syncFailed":
            let opType = try container.decode(SyncOperationType.self, forKey: .operationType)
            let errorMsg = try container.decode(String.self, forKey: .error)
            self = .syncFailed(opType, SyncError.customError(errorMsg))
        case "remoteUpdate":
            let entityId = try container.decode(String.self, forKey: .entityId)
            self = .remoteUpdate(entityId)
        case "conflictDetected":
            let entityId = try container.decode(String.self, forKey: .entityId)
            self = .conflictDetected(entityId)
        default:
            throw SyncError.invalidData
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .synced(let opType):
            try container.encode("synced", forKey: .type)
            try container.encode(opType, forKey: .operationType)
        case .syncFailed(let opType, let error):
            try container.encode("syncFailed", forKey: .type)
            try container.encode(opType, forKey: .operationType)
            try container.encode(error.localizedDescription, forKey: .error)
        case .remoteUpdate(let entityId):
            try container.encode("remoteUpdate", forKey: .type)
            try container.encode(entityId, forKey: .entityId)
        case .conflictDetected(let entityId):
            try container.encode("conflictDetected", forKey: .type)
            try container.encode(entityId, forKey: .entityId)
        }
    }
}

enum ConflictResolutionStrategy {
    case useLocal
    case useRemote
    case merge
    case manual
}

struct ChecklistSyncData: Codable {
    let id: String
    let projectId: String
    let title: String
    let description: String?
    let industry: String
    let items: [ChecklistItemSyncData]
    let updatedAt: Date

    init(from checklist: Checklist) {
        self.id = checklist.id.uuidString
        self.projectId = checklist.projectId
        self.title = checklist.title
        self.description = checklist.checklistDescription
        self.industry = checklist.industry.rawValue
        self.items = checklist.items.map { ChecklistItemSyncData(from: $0) }
        self.updatedAt = checklist.updatedAt
    }

    func toChecklist() -> Checklist {
        let checklist = Checklist(
            id: UUID(uuidString: id) ?? UUID(),
            projectId: projectId,
            title: title,
            description: description,
            industry: Industry(rawValue: industry) ?? .generalContracting,
            createdBy: "synced"
        )
        // Note: Items would need to be reconstructed
        return checklist
    }
}

struct ChecklistItemSyncData: Codable {
    let id: String
    let title: String
    let description: String?
    let isCompleted: Bool
    let order: Int

    init(from item: ChecklistItem) {
        self.id = item.id.uuidString
        self.title = item.title
        self.description = item.itemDescription
        self.isCompleted = item.isCompleted
        self.order = item.order
    }
}

struct TemplateSyncData: Codable {
    let id: String
    let name: String
    let description: String?
    let industry: String
    let updatedAt: Date

    init(from template: ChecklistTemplate) {
        self.id = template.id.uuidString
        self.name = template.name
        self.description = template.templateDescription
        self.industry = template.industry.rawValue
        self.updatedAt = template.updatedAt
    }
}

enum SyncError: LocalizedError {
    case invalidData
    case invalidURL
    case serverError
    case networkError
    case conflictDetected
    case customError(String)

    var errorDescription: String? {
        switch self {
        case .invalidData:
            return "Invalid sync data"
        case .invalidURL:
            return "Invalid URL"
        case .serverError:
            return "Server error"
        case .networkError:
            return "Network error"
        case .conflictDetected:
            return "Sync conflict detected"
        case .customError(let message):
            return message
        }
    }
}
