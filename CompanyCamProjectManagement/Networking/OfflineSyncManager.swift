//
//  OfflineSyncManager.swift
//  CompanyCamProjectManagement
//
//  Manages offline operations and synchronization
//

import Foundation
import CoreData

/// Manages offline queue and data synchronization
actor OfflineSyncManager {

    // MARK: - Properties

    static let shared = OfflineSyncManager()

    private let apiClient: APIClient
    private let persistenceController: PersistenceController
    private var isSyncing = false
    private var lastSyncDate: Date?

    // MARK: - Configuration

    struct Configuration {
        let syncInterval: TimeInterval
        let maxRetryAttempts: Int
        let batchSize: Int

        static let `default` = Configuration(
            syncInterval: 300, // 5 minutes
            maxRetryAttempts: 3,
            batchSize: 50
        )
    }

    private let config: Configuration

    // MARK: - Initialization

    private init(config: Configuration = .default) {
        self.config = config
        self.apiClient = APIClient.shared
        self.persistenceController = PersistenceController.shared
        self.lastSyncDate = UserDefaults.standard.object(forKey: "lastSyncDate") as? Date

        // Start background sync
        Task {
            await startPeriodicSync()
        }
    }

    // MARK: - Queue Operations

    /// Add an operation to the offline queue
    func queueOperation(_ operation: QueuedOperation) async throws {
        let context = persistenceController.container.viewContext

        let queuedOp = QueuedOperationEntity(context: context)
        queuedOp.id = operation.id
        queuedOp.type = operation.type.rawValue
        queuedOp.endpoint = operation.endpoint
        queuedOp.method = operation.method.rawValue
        queuedOp.data = operation.data
        queuedOp.retryCount = 0
        queuedOp.createdAt = Date()
        queuedOp.status = OperationStatus.pending.rawValue

        try context.save()
    }

    /// Process all pending operations
    func processPendingOperations() async throws {
        guard !isSyncing else { return }
        isSyncing = true

        defer { isSyncing = false }

        let context = persistenceController.container.viewContext
        let fetchRequest = NSFetchRequest<QueuedOperationEntity>(entityName: "QueuedOperationEntity")
        fetchRequest.predicate = NSPredicate(format: "status == %@", OperationStatus.pending.rawValue)
        fetchRequest.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: true)]
        fetchRequest.fetchLimit = config.batchSize

        let operations = try context.fetch(fetchRequest)

        for operation in operations {
            do {
                try await processOperation(operation)
                operation.status = OperationStatus.completed.rawValue
                operation.completedAt = Date()
            } catch {
                operation.retryCount += 1
                operation.lastError = error.localizedDescription

                if operation.retryCount >= config.maxRetryAttempts {
                    operation.status = OperationStatus.failed.rawValue
                } else {
                    // Keep as pending for retry
                    operation.status = OperationStatus.pending.rawValue
                }
            }

            try context.save()
        }
    }

    /// Clear completed operations
    func clearCompletedOperations() async throws {
        let context = persistenceController.container.viewContext
        let fetchRequest = NSFetchRequest<QueuedOperationEntity>(entityName: "QueuedOperationEntity")
        fetchRequest.predicate = NSPredicate(format: "status == %@", OperationStatus.completed.rawValue)

        let operations = try context.fetch(fetchRequest)
        for operation in operations {
            context.delete(operation)
        }

        try context.save()
    }

    // MARK: - Sync Operations

    /// Perform full synchronization
    func sync() async throws {
        guard !isSyncing else { return }

        do {
            // Process pending operations first
            try await processPendingOperations()

            // Sync projects
            try await syncProjects()

            // Sync photos
            try await syncPhotos()

            // Sync checklists
            try await syncChecklists()

            // Update last sync date
            lastSyncDate = Date()
            UserDefaults.standard.set(lastSyncDate, forKey: "lastSyncDate")

        } catch {
            print("Sync failed: \(error)")
            throw error
        }
    }

    /// Get sync status
    func getSyncStatus() async throws -> APISyncStatus {
        let context = persistenceController.container.viewContext

        let pendingRequest = NSFetchRequest<QueuedOperationEntity>(entityName: "QueuedOperationEntity")
        pendingRequest.predicate = NSPredicate(format: "status == %@", OperationStatus.pending.rawValue)
        let pendingCount = try context.count(for: pendingRequest)

        let conflictRequest = NSFetchRequest<ConflictEntity>(entityName: "ConflictEntity")
        let conflictCount = try context.count(for: conflictRequest)

        return APISyncStatus(
            lastSyncedAt: lastSyncDate,
            pendingUploads: pendingCount,
            pendingUpdates: pendingCount,
            conflictCount: conflictCount
        )
    }

    // MARK: - Conflict Resolution

    /// Get all conflicts
    func getConflicts() async throws -> [Conflict] {
        let context = persistenceController.container.viewContext
        let fetchRequest = NSFetchRequest<ConflictEntity>(entityName: "ConflictEntity")

        let entities = try context.fetch(fetchRequest)
        return entities.compactMap { entity -> Conflict? in
            guard let localData = entity.localData,
                  let serverData = entity.serverData else {
                return nil
            }

            return Conflict(
                id: entity.id ?? UUID().uuidString,
                resourceId: entity.resourceId ?? "",
                resourceType: ConflictResourceType(rawValue: entity.resourceType ?? "") ?? .project,
                localData: localData,
                serverData: serverData,
                detectedAt: entity.detectedAt ?? Date()
            )
        }
    }

    /// Resolve a conflict
    func resolveConflict(_ conflictId: String, resolution: ConflictResolution) async throws {
        let context = persistenceController.container.viewContext
        let fetchRequest = NSFetchRequest<ConflictEntity>(entityName: "ConflictEntity")
        fetchRequest.predicate = NSPredicate(format: "id == %@", conflictId)

        guard let conflict = try context.fetch(fetchRequest).first else {
            throw OfflineSyncError.conflictNotFound
        }

        let data: Data
        switch resolution {
        case .useLocal:
            data = conflict.localData ?? Data()
        case .useServer:
            data = conflict.serverData ?? Data()
        case .merge(let mergedData):
            data = mergedData
        }

        // Apply resolution
        try await applyConflictResolution(conflict, data: data)

        // Remove conflict
        context.delete(conflict)
        try context.save()
    }

    // MARK: - Private Methods

    private func startPeriodicSync() async {
        while true {
            do {
                try await Task.sleep(nanoseconds: UInt64(config.syncInterval * 1_000_000_000))
                try? await sync()
            } catch {
                // Continue syncing even if one iteration fails
                continue
            }
        }
    }

    private func processOperation(_ operation: QueuedOperationEntity) async throws {
        guard let endpoint = operation.endpoint,
              let methodString = operation.method,
              let method = HTTPMethod(rawValue: methodString),
              let data = operation.data else {
            throw OfflineSyncError.invalidOperation
        }

        // Reconstruct the request
        // This is simplified - in production, you'd need to properly reconstruct the endpoint enum
        _ = try await apiClient.request(
            APIEndpoint.projects, // Placeholder
            method: method,
            body: data as? Encodable
        ) as String // Placeholder type
    }

    private func syncProjects() async throws {
        let since = lastSyncDate ?? Date.distantPast
        let response: SyncResponse<APIProject> = try await apiClient.request(
            .syncProjects(since: since)
        )

        let context = persistenceController.container.viewContext

        // Update local projects
        // TODO: Implement conversion from APIProject to Project model
        // for apiProject in response.items {
        //     await updateLocalProject(apiProject, in: context)
        // }

        // Handle deletions
        // TODO: Implement project deletion
        // for deletedId in response.deletedIds {
        //     await deleteLocalProject(deletedId, in: context)
        // }

        try context.save()
    }

    private func syncPhotos() async throws {
        let since = lastSyncDate ?? Date.distantPast
        let response: SyncResponse<APIPhoto> = try await apiClient.request(
            .syncPhotos(since: since)
        )

        let context = persistenceController.container.viewContext

        // TODO: Implement conversion from APIPhoto to Photo model
        // for apiPhoto in response.items {
        //     await updateLocalPhoto(apiPhoto, in: context)
        // }

        // TODO: Implement photo deletion
        // for deletedId in response.deletedIds {
        //     await deleteLocalPhoto(deletedId, in: context)
        // }

        try context.save()
    }

    private func syncChecklists() async throws {
        let since = lastSyncDate ?? Date.distantPast
        let response: SyncResponse<APIChecklist> = try await apiClient.request(
            .syncChecklists(since: since)
        )

        let context = persistenceController.container.viewContext

        // TODO: Implement conversion from APIChecklist to Checklist model
        // for checklist in response.items {
        //     await updateLocalChecklist(checklist, in: context)
        // }

        // TODO: Implement checklist deletion
        // for deletedId in response.deletedIds {
        //     await deleteLocalChecklist(deletedId, in: context)
        // }

        try context.save()
    }

    private func updateLocalProject(_ project: Project, in context: NSManagedObjectContext) async {
        // Implementation would update or create local CoreData entity
    }

    private func deleteLocalProject(_ id: String, in context: NSManagedObjectContext) async {
        // Implementation would delete local CoreData entity
    }

    private func updateLocalPhoto(_ photo: Photo, in context: NSManagedObjectContext) async {
        // Implementation would update or create local CoreData entity
    }

    private func deleteLocalPhoto(_ id: String, in context: NSManagedObjectContext) async {
        // Implementation would delete local CoreData entity
    }

    private func updateLocalChecklist(_ checklist: Checklist, in context: NSManagedObjectContext) async {
        // Implementation would update or create local CoreData entity
    }

    private func deleteLocalChecklist(_ id: String, in context: NSManagedObjectContext) async {
        // Implementation would delete local CoreData entity
    }

    private func applyConflictResolution(_ conflict: ConflictEntity, data: Data) async throws {
        // Implementation would apply the resolved data
    }
}

// MARK: - Supporting Types

struct QueuedOperation {
    let id: UUID
    let type: OperationType
    let endpoint: String
    let method: HTTPMethod
    let data: Data?
}

enum OperationType: String {
    case create
    case update
    case delete
    case upload
}

enum OperationStatus: String {
    case pending
    case completed
    case failed
}

struct Conflict {
    let id: String
    let resourceId: String
    let resourceType: ConflictResourceType
    let localData: Data
    let serverData: Data
    let detectedAt: Date
}

enum ConflictResourceType: String {
    case project
    case photo
    case checklist
    case checklistItem
}

enum ConflictResolution {
    case useLocal
    case useServer
    case merge(Data)
}

enum OfflineSyncError: LocalizedError {
    case invalidOperation
    case conflictNotFound
    case syncInProgress

    var errorDescription: String? {
        switch self {
        case .invalidOperation:
            return "Invalid queued operation"
        case .conflictNotFound:
            return "Conflict not found"
        case .syncInProgress:
            return "Sync already in progress"
        }
    }
}

// MARK: - Persistence Controller

class PersistenceController {
    static let shared = PersistenceController()

    let container: NSPersistentContainer

    init() {
        container = NSPersistentContainer(name: "CompanyCamProjectManagement")
        container.loadPersistentStores { description, error in
            if let error = error {
                fatalError("Unable to load persistent stores: \(error)")
            }
        }
    }
}

// MARK: - Core Data Entities (Placeholder definitions)

@objc(QueuedOperationEntity)
class QueuedOperationEntity: NSManagedObject {
    @NSManaged var id: UUID?
    @NSManaged var type: String?
    @NSManaged var endpoint: String?
    @NSManaged var method: String?
    @NSManaged var data: Data?
    @NSManaged var status: String?
    @NSManaged var retryCount: Int16
    @NSManaged var lastError: String?
    @NSManaged var createdAt: Date?
    @NSManaged var completedAt: Date?
}

@objc(ConflictEntity)
class ConflictEntity: NSManagedObject {
    @NSManaged var id: String?
    @NSManaged var resourceId: String?
    @NSManaged var resourceType: String?
    @NSManaged var localData: Data?
    @NSManaged var serverData: Data?
    @NSManaged var detectedAt: Date?
}
