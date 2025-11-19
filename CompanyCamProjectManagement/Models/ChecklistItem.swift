//
//  ChecklistItem.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import Foundation
import SwiftData

enum TaskPriority: String, Codable, CaseIterable {
    case low = "Low"
    case medium = "Medium"
    case high = "High"
    case critical = "Critical"

    var icon: String {
        switch self {
        case .low: return "arrow.down.circle"
        case .medium: return "minus.circle"
        case .high: return "exclamationmark.circle"
        case .critical: return "exclamationmark.triangle"
        }
    }

    var color: String {
        switch self {
        case .low: return "green"
        case .medium: return "blue"
        case .high: return "orange"
        case .critical: return "red"
        }
    }
}

@Model
final class ChecklistItem {
    var id: UUID
    var title: String
    var itemDescription: String?
    var isCompleted: Bool
    var completedAt: Date?
    var completedBy: String?
    var completionMethod: CompletionMethod?
    var order: Int
    var isRequired: Bool
    var isBlocked: Bool
    var blockReason: String?
    var estimatedDuration: TimeInterval?
    var actualDuration: TimeInterval?
    var priority: TaskPriority
    var createdAt: Date
    var updatedAt: Date

    // Dependencies
    var dependencyIds: [UUID]

    // Media attachments
    @Relationship(deleteRule: .cascade, inverse: \MediaAttachment.checklistItem)
    var attachments: [MediaAttachment]

    // Voice notes
    var voiceNoteURLs: [String] = []

    // Photo IDs associated with this checklist item
    var photoIds: [String] = []

    // Video IDs associated with this checklist item
    var videoIds: [String] = []

    // AI detection confidence
    var aiDetectionConfidence: Double?
    var aiDetectionMethod: String?

    // Parent relationship
    var checklist: Checklist?

    // Sync metadata
    var lastSyncedAt: Date?
    var needsSync: Bool = true

    init(
        id: UUID = UUID(),
        title: String,
        description: String? = nil,
        order: Int,
        priority: TaskPriority = .medium,
        isRequired: Bool = false,
        dependencyIds: [UUID] = []
    ) {
        self.id = id
        self.title = title
        self.itemDescription = description
        self.isCompleted = false
        self.order = order
        self.priority = priority
        self.isRequired = isRequired
        self.isBlocked = false
        self.dependencyIds = dependencyIds
        self.attachments = []
        self.voiceNoteURLs = []
        self.photoIds = []
        self.videoIds = []
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    func complete(by user: String, method: CompletionMethod, aiConfidence: Double? = nil, aiMethod: String? = nil) {
        isCompleted = true
        completedAt = Date()
        completedBy = user
        completionMethod = method
        aiDetectionConfidence = aiConfidence
        aiDetectionMethod = aiMethod
        updatedAt = Date()
    }

    func uncomplete() {
        isCompleted = false
        completedAt = nil
        completedBy = nil
        completionMethod = nil
        aiDetectionConfidence = nil
        aiDetectionMethod = nil
        updatedAt = Date()
    }

    func block(reason: String) {
        isBlocked = true
        blockReason = reason
        updatedAt = Date()
    }

    func unblock() {
        isBlocked = false
        blockReason = nil
        updatedAt = Date()
    }

    func addAttachment(_ attachment: MediaAttachment) {
        attachments.append(attachment)
        updatedAt = Date()
    }

    func addVoiceNote(url: String) {
        voiceNoteURLs.append(url)
        updatedAt = Date()
    }

    func addPhoto(photoId: String) {
        if !photoIds.contains(photoId) {
            photoIds.append(photoId)
            updatedAt = Date()
        }
    }

    func removePhoto(photoId: String) {
        photoIds.removeAll { $0 == photoId }
        updatedAt = Date()
    }

    func addVideo(videoId: String) {
        if !videoIds.contains(videoId) {
            videoIds.append(videoId)
            updatedAt = Date()
        }
    }

    func removeVideo(videoId: String) {
        videoIds.removeAll { $0 == videoId }
        updatedAt = Date()
    }

    // Helper methods for camera integration
    func getProjectId() -> String? {
        return checklist?.projectId
    }

    func getChecklistId() -> String? {
        return checklist?.id.uuidString
    }

    func getChecklistItemId() -> String {
        return id.uuidString
    }

    func markNeedsSync() {
        needsSync = true
        updatedAt = Date()
        checklist?.markNeedsSync()
    }

    func markSynced() {
        needsSync = false
        lastSyncedAt = Date()
    }
}

enum CompletionMethod: String, Codable {
    case manual = "Manual"
    case voice = "Voice"
    case photoDetection = "Photo Detection"
    case videoDetection = "Video Detection"
    case autoCompleted = "Auto Completed"
}
