//
//  Checklist.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import Foundation
import SwiftData

@Model
final class Checklist {
    var id: UUID
    var projectId: String
    var title: String
    var checklistDescription: String?
    var industry: Industry
    var templateId: UUID?
    var createdAt: Date
    var updatedAt: Date
    var createdBy: String
    var isArchived: Bool
    var isDefault: Bool = false  // True if this is the project's default checklist
    var totalItems: Int
    var completedItems: Int
    var progressPercentage: Double

    // Sync metadata
    var lastSyncedAt: Date?
    var syncStatus: SyncStatus = .pending
    var needsSync: Bool = true

    @Relationship(deleteRule: .cascade, inverse: \ChecklistItem.checklist)
    var items: [ChecklistItem]

    init(
        id: UUID = UUID(),
        projectId: String,
        title: String,
        description: String? = nil,
        industry: Industry,
        templateId: UUID? = nil,
        createdBy: String,
        isDefault: Bool = false
    ) {
        self.id = id
        self.projectId = projectId
        self.title = title
        self.checklistDescription = description
        self.industry = industry
        self.templateId = templateId
        self.createdAt = Date()
        self.updatedAt = Date()
        self.createdBy = createdBy
        self.isArchived = false
        self.isDefault = isDefault
        self.items = []
        self.totalItems = 0
        self.completedItems = 0
        self.progressPercentage = 0.0
    }

    func updateProgress() {
        totalItems = items.count
        completedItems = items.filter { $0.isCompleted }.count
        progressPercentage = totalItems > 0 ? Double(completedItems) / Double(totalItems) * 100 : 0
        updatedAt = Date()
    }

    func nextIncompleteItem() -> ChecklistItem? {
        return items
            .filter { !$0.isCompleted && !$0.isBlocked }
            .sorted { $0.order < $1.order }
            .first
    }

    func getBlockedItems() -> [ChecklistItem] {
        return items.filter { $0.isBlocked }
    }

    func markNeedsSync() {
        needsSync = true
        syncStatus = .pending
        updatedAt = Date()
    }

    func markSynced() {
        needsSync = false
        syncStatus = .synced
        lastSyncedAt = Date()
    }

    func markSyncFailed() {
        syncStatus = .failed
    }
}

enum SyncStatus: String, Codable {
    case pending = "pending"
    case syncing = "syncing"
    case synced = "synced"
    case failed = "failed"
}

enum Industry: String, Codable, CaseIterable {
    case roofing = "Roofing"
    case restoration = "Restoration"
    case hvac = "HVAC"
    case solar = "Solar"
    case landscaping = "Landscaping"
    case generalContracting = "General Contracting"
    case distribution = "Distribution"
    case electrical = "Electrical"
    case exteriors = "Exteriors"
    case fencing = "Fencing"
    case flooring = "Flooring"
    case painting = "Painting"
    case plumbing = "Plumbing"
    case poolBuilding = "Pool Building"
    case propertyManagement = "Property Management"
    case security = "Security"
    case signInstallation = "Sign Installation"
    case stone = "Stone"
    case windowsAndDoors = "Windows & Doors"

    var displayName: String {
        return self.rawValue
    }
}
