//
//  ChecklistService.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import Foundation
import SwiftData

@Observable
class ChecklistService {
    private let modelContext: ModelContext
    private let syncService: SyncService
    private let apiClient = APIClient.shared

    init(modelContext: ModelContext, syncService: SyncService) {
        self.modelContext = modelContext
        self.syncService = syncService
    }

    // MARK: - Sync Operations

    /// Fetch checklists from backend and sync to local storage
    func fetchAndSyncChecklists(forProject projectId: String) async throws -> [Checklist] {
        // Fetch from backend
        struct ChecklistsResponse: Decodable {
            let checklists: [ChecklistDTO]
        }

        let response: ChecklistsResponse = try await apiClient.request(
            .checklists(projectId: projectId),
            method: .get
        )

        // Update local storage
        for checklistDTO in response.checklists {
            try await upsertChecklist(from: checklistDTO)
        }

        // Return local checklists
        return try getChecklists(forProject: projectId)
    }

    /// Upsert a checklist from backend data
    private func upsertChecklist(from dto: ChecklistDTO) async throws {
        let descriptor = FetchDescriptor<Checklist>(
            predicate: #Predicate { $0.id == dto.id }
        )

        if let existing = try modelContext.fetch(descriptor).first {
            // Update existing
            existing.title = dto.title
            existing.checklistDescription = dto.description
            existing.industry = Industry(rawValue: dto.industry ?? "") ?? .generalContracting
            existing.isArchived = dto.isArchived
            existing.totalItems = dto.totalItems
            existing.completedItems = dto.completedItems
            existing.progressPercentage = dto.progressPercentage
            existing.updatedAt = dto.updatedAt
            existing.markSynced()
        } else {
            // Create new
            let checklist = Checklist(
                id: dto.id,
                projectId: dto.projectId,
                title: dto.title,
                description: dto.description,
                industry: Industry(rawValue: dto.industry ?? "") ?? .generalContracting,
                templateId: dto.templateId,
                createdBy: dto.createdBy
            )
            checklist.isArchived = dto.isArchived
            checklist.isDefault = dto.isDefault
            checklist.createdAt = dto.createdAt
            checklist.updatedAt = dto.updatedAt
            checklist.markSynced()
            modelContext.insert(checklist)
        }

        try modelContext.save()
    }

    /// Push local changes to backend
    func syncPendingChanges() async throws {
        let descriptor = FetchDescriptor<Checklist>(
            predicate: #Predicate { $0.needsSync }
        )
        let pendingChecklists = try modelContext.fetch(descriptor)

        for checklist in pendingChecklists {
            do {
                try await syncChecklistToBackend(checklist)
            } catch {
                print("Failed to sync checklist \(checklist.id): \(error)")
                checklist.markSyncFailed()
            }
        }

        try modelContext.save()
    }

    private func syncChecklistToBackend(_ checklist: Checklist) async throws {
        checklist.syncStatus = .syncing

        // Prepare request body
        let body = ChecklistUpdateDTO(
            title: checklist.title,
            description: checklist.checklistDescription,
            industry: checklist.industry.rawValue,
            isArchived: checklist.isArchived
        )

        // Send to backend
        let _: ChecklistResponseDTO = try await apiClient.request(
            .updateChecklist(id: checklist.id.uuidString),
            method: .put,
            body: body
        )

        checklist.markSynced()
        try modelContext.save()
    }

    // MARK: - Checklist CRUD Operations

    func createChecklist(
        projectId: String,
        title: String,
        description: String?,
        industry: Industry,
        templateId: UUID? = nil,
        createdBy: String
    ) async throws -> Checklist {
        // Create checklist in backend first
        let createDTO = ChecklistCreateDTO(
            projectId: projectId,
            title: title,
            description: description,
            industry: industry.rawValue,
            templateId: templateId,
            isDefault: false,
            items: []
        )

        struct CreateResponse: Decodable {
            let checklist: ChecklistWithItemsDTO
        }

        let response: CreateResponse = try await apiClient.request(
            .createChecklist(projectId: projectId),
            method: .post,
            body: createDTO
        )

        // Create local copy
        let checklist = Checklist(
            id: response.checklist.id,
            projectId: response.checklist.projectId,
            title: response.checklist.title,
            description: response.checklist.description,
            industry: industry,
            templateId: templateId,
            createdBy: createdBy
        )

        checklist.isDefault = response.checklist.isDefault
        checklist.createdAt = response.checklist.createdAt
        checklist.updatedAt = response.checklist.updatedAt
        checklist.markSynced()

        modelContext.insert(checklist)
        try modelContext.save()

        return checklist
    }

    func getChecklist(id: UUID) throws -> Checklist? {
        let descriptor = FetchDescriptor<Checklist>(
            predicate: #Predicate { $0.id == id }
        )
        return try modelContext.fetch(descriptor).first
    }

    func getChecklists(forProject projectId: String) throws -> [Checklist] {
        let descriptor = FetchDescriptor<Checklist>(
            predicate: #Predicate { $0.projectId == projectId && !$0.isArchived },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor)
    }

    func updateChecklist(_ checklist: Checklist) async throws {
        checklist.updatedAt = Date()
        checklist.markNeedsSync()
        try modelContext.save()

        // Sync immediately if online
        try await syncChecklistToBackend(checklist)
    }

    func archiveChecklist(_ checklist: Checklist) async throws {
        checklist.isArchived = true
        checklist.updatedAt = Date()
        try modelContext.save()
        await syncService.syncChecklist(checklist)
    }

    func deleteChecklist(_ checklist: Checklist) async throws {
        // Prevent deletion of default checklists
        guard !checklist.isDefault else {
            throw ChecklistError.cannotDeleteDefaultChecklist
        }

        // Delete from backend
        struct DeleteResponse: Decodable {
            let message: String
            let id: String
        }

        let _: DeleteResponse = try await apiClient.request(
            .deleteChecklist(id: checklist.id.uuidString),
            method: .delete
        )

        // Delete from local storage
        modelContext.delete(checklist)
        try modelContext.save()
    }

    // MARK: - Checklist Item Operations

    func addItem(
        to checklist: Checklist,
        title: String,
        description: String?,
        isRequired: Bool = false,
        dependencyIds: [UUID] = []
    ) async throws -> ChecklistItem {
        let order = checklist.items.count
        let item = ChecklistItem(
            title: title,
            description: description,
            order: order,
            isRequired: isRequired,
            dependencyIds: dependencyIds
        )

        checklist.items.append(item)
        checklist.updateProgress()
        try modelContext.save()

        await syncService.syncChecklist(checklist)

        return item
    }

    func updateItem(_ item: ChecklistItem) async throws {
        item.updatedAt = Date()
        item.checklist?.updateProgress()
        try modelContext.save()

        if let checklist = item.checklist {
            await syncService.syncChecklist(checklist)
        }
    }

    func completeItem(
        _ item: ChecklistItem,
        by user: String,
        method: CompletionMethod,
        aiConfidence: Double? = nil,
        aiMethod: String? = nil
    ) async throws {
        item.complete(by: user, method: method, aiConfidence: aiConfidence, aiMethod: aiMethod)
        item.checklist?.updateProgress()
        try modelContext.save()

        if let checklist = item.checklist {
            await syncService.syncChecklist(checklist)
        }

        // Check if any blocked items can be unblocked
        try await checkAndUnblockDependentItems(item)
    }

    func uncompleteItem(_ item: ChecklistItem) async throws {
        item.uncomplete()

        // Block dependent items
        try await blockDependentItems(item)

        item.checklist?.updateProgress()
        try modelContext.save()

        if let checklist = item.checklist {
            await syncService.syncChecklist(checklist)
        }
    }

    func deleteItem(_ item: ChecklistItem) async throws {
        guard let checklist = item.checklist else { return }

        checklist.items.removeAll { $0.id == item.id }
        modelContext.delete(item)

        // Reorder remaining items
        for (index, remainingItem) in checklist.items.enumerated() {
            remainingItem.order = index
        }

        checklist.updateProgress()
        try modelContext.save()

        await syncService.syncChecklist(checklist)
    }

    func reorderItems(in checklist: Checklist, from: IndexSet, to: Int) async throws {
        var items = checklist.items.sorted { $0.order < $1.order }
        items.move(fromOffsets: from, toOffset: to)

        for (index, item) in items.enumerated() {
            item.order = index
        }

        checklist.updatedAt = Date()
        try modelContext.save()

        await syncService.syncChecklist(checklist)
    }

    // MARK: - Dependencies Management

    private func blockDependentItems(_ item: ChecklistItem) async throws {
        guard let checklist = item.checklist else { return }

        for dependentItem in checklist.items where dependentItem.dependencyIds.contains(item.id) {
            dependentItem.block(reason: "Depends on '\(item.title)' which is not completed")
        }
    }

    private func checkAndUnblockDependentItems(_ completedItem: ChecklistItem) async throws {
        guard let checklist = completedItem.checklist else { return }

        for item in checklist.items where item.dependencyIds.contains(completedItem.id) {
            let allDependenciesComplete = item.dependencyIds.allSatisfy { depId in
                checklist.items.first(where: { $0.id == depId })?.isCompleted ?? false
            }

            if allDependenciesComplete && item.isBlocked {
                item.unblock()
            }
        }
    }

    func getNextIncompleteItem(for checklist: Checklist) -> ChecklistItem? {
        return checklist.nextIncompleteItem()
    }

    func getBlockedItems(for checklist: Checklist) -> [ChecklistItem] {
        return checklist.getBlockedItems()
    }

    // MARK: - Template Operations

    func createTemplate(
        name: String,
        description: String?,
        industry: Industry,
        category: TemplateCategory,
        createdBy: String,
        items: [(title: String, description: String?, isRequired: Bool, estimatedDuration: TimeInterval?, keywords: [String])]
    ) async throws -> ChecklistTemplate {
        let template = ChecklistTemplate(
            name: name,
            description: description,
            industry: industry,
            category: category,
            isCustom: true,
            createdBy: createdBy
        )

        for (index, itemData) in items.enumerated() {
            let templateItem = TemplateItem(
                title: itemData.title,
                description: itemData.description,
                order: index,
                isRequired: itemData.isRequired,
                estimatedDuration: itemData.estimatedDuration,
                aiDetectionKeywords: itemData.keywords
            )
            template.items.append(templateItem)
        }

        modelContext.insert(template)
        try modelContext.save()

        await syncService.syncTemplate(template)

        return template
    }

    func getTemplate(id: UUID) async throws -> ChecklistTemplate {
        let descriptor = FetchDescriptor<ChecklistTemplate>(
            predicate: #Predicate { $0.id == id }
        )
        guard let template = try modelContext.fetch(descriptor).first else {
            throw ChecklistError.templateNotFound
        }
        return template
    }

    func getTemplates(forIndustry industry: Industry? = nil) throws -> [ChecklistTemplate] {
        let descriptor: FetchDescriptor<ChecklistTemplate>

        if let industry = industry {
            descriptor = FetchDescriptor<ChecklistTemplate>(
                predicate: #Predicate { $0.industry == industry },
                sortBy: [SortDescriptor(\.usageCount, order: .reverse)]
            )
        } else {
            descriptor = FetchDescriptor<ChecklistTemplate>(
                sortBy: [SortDescriptor(\.usageCount, order: .reverse)]
            )
        }

        return try modelContext.fetch(descriptor)
    }

    func updateTemplate(_ template: ChecklistTemplate) async throws {
        template.updatedAt = Date()
        try modelContext.save()
        await syncService.syncTemplate(template)
    }

    func deleteTemplate(_ template: ChecklistTemplate) async throws {
        modelContext.delete(template)
        try modelContext.save()
        await syncService.deleteTemplate(templateId: template.id)
    }

    // MARK: - Analytics

    func getChecklistAnalytics(for checklist: Checklist) -> ChecklistAnalytics {
        let items = checklist.items
        let completedItems = items.filter { $0.isCompleted }

        let completionMethods = Dictionary(grouping: completedItems, by: { $0.completionMethod })
            .mapValues { $0.count }

        let totalEstimatedTime = items.compactMap { $0.estimatedDuration }.reduce(0, +)
        let totalActualTime = completedItems.compactMap { $0.actualDuration }.reduce(0, +)

        return ChecklistAnalytics(
            totalItems: items.count,
            completedItems: completedItems.count,
            progressPercentage: checklist.progressPercentage,
            blockedItems: checklist.getBlockedItems().count,
            completionByMethod: completionMethods,
            estimatedTimeRemaining: totalEstimatedTime - totalActualTime,
            averageCompletionTime: completedItems.isEmpty ? 0 : totalActualTime / Double(completedItems.count),
            aiDetectionAccuracy: calculateAIAccuracy(items: completedItems)
        )
    }

    private func calculateAIAccuracy(items: [ChecklistItem]) -> Double {
        let aiCompletedItems = items.filter {
            $0.completionMethod == .photoDetection || $0.completionMethod == .videoDetection
        }

        guard !aiCompletedItems.isEmpty else { return 0.0 }

        let totalConfidence = aiCompletedItems.compactMap { $0.aiDetectionConfidence }.reduce(0, +)
        return totalConfidence / Double(aiCompletedItems.count)
    }
}

// MARK: - Supporting Types

struct ChecklistAnalytics {
    let totalItems: Int
    let completedItems: Int
    let progressPercentage: Double
    let blockedItems: Int
    let completionByMethod: [CompletionMethod?: Int]
    let estimatedTimeRemaining: TimeInterval
    let averageCompletionTime: TimeInterval
    let aiDetectionAccuracy: Double
}

enum ChecklistError: LocalizedError {
    case checklistNotFound
    case templateNotFound
    case invalidDependency
    case circularDependency
    case cannotDeleteDefaultChecklist

    var errorDescription: String? {
        switch self {
        case .checklistNotFound:
            return "Checklist not found"
        case .templateNotFound:
            return "Template not found"
        case .invalidDependency:
            return "Invalid dependency reference"
        case .circularDependency:
            return "Circular dependency detected"
        case .cannotDeleteDefaultChecklist:
            return "Cannot delete the default project checklist. Delete the project instead."
        }
    }
}
