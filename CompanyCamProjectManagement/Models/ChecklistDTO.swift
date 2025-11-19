//
//  ChecklistDTO.swift
//  CompanyCamProjectManagement
//
//  Data Transfer Objects for Checklist API communication
//

import Foundation

// MARK: - Checklist DTOs

struct ChecklistDTO: Codable {
    let id: UUID
    let projectId: String
    let title: String
    let description: String?
    let industry: String?
    let templateId: UUID?
    let isArchived: Bool
    let isDefault: Bool
    let totalItems: Int
    let completedItems: Int
    let progressPercentage: Double
    let createdBy: String
    let createdAt: Date
    let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case projectId = "project_id"
        case title = "name"
        case description
        case industry
        case templateId = "template_id"
        case isArchived = "is_archived"
        case isDefault = "is_default"
        case totalItems = "total_items"
        case completedItems = "completed_items"
        case progressPercentage = "progress_percentage"
        case createdBy = "created_by"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct ChecklistWithItemsDTO: Codable {
    let id: UUID
    let projectId: String
    let title: String
    let description: String?
    let industry: String?
    let templateId: UUID?
    let isArchived: Bool
    let isDefault: Bool
    let totalItems: Int
    let completedItems: Int
    let progressPercentage: Double
    let createdBy: String
    let createdAt: Date
    let updatedAt: Date
    let items: [ChecklistItemDTO]

    enum CodingKeys: String, CodingKey {
        case id
        case projectId = "project_id"
        case title = "name"
        case description
        case industry
        case templateId = "template_id"
        case isArchived = "is_archived"
        case isDefault = "is_default"
        case totalItems = "total_items"
        case completedItems = "completed_items"
        case progressPercentage = "progress_percentage"
        case createdBy = "created_by"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case items
    }
}

struct ChecklistCreateDTO: Codable {
    let projectId: String
    let title: String
    let description: String?
    let industry: String?
    let templateId: UUID?
    let isDefault: Bool
    let items: [ChecklistItemInputDTO]

    enum CodingKeys: String, CodingKey {
        case projectId
        case title
        case description
        case industry
        case templateId
        case isDefault
        case items
    }
}

struct ChecklistUpdateDTO: Codable {
    let title: String?
    let description: String?
    let industry: String?
    let isArchived: Bool?

    enum CodingKeys: String, CodingKey {
        case title
        case description
        case industry
        case isArchived
    }
}

struct ChecklistResponseDTO: Codable {
    let checklist: ChecklistWithItemsDTO
}

// MARK: - Checklist Item DTOs

struct ChecklistItemDTO: Codable {
    let id: UUID
    let checklistId: UUID
    let title: String
    let description: String?
    let isCompleted: Bool
    let completedAt: Date?
    let completedBy: String?
    let completionMethod: String?
    let orderIndex: Int
    let isRequired: Bool
    let isBlocked: Bool
    let blockReason: String?
    let estimatedDuration: Int?
    let actualDuration: Int?
    let priority: String
    let dependencyIds: [UUID]
    let photoIds: [String]
    let videoIds: [String]
    let voiceNoteUrls: [String]
    let aiDetectionConfidence: Double?
    let aiDetectionMethod: String?
    let createdAt: Date
    let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case checklistId = "checklist_id"
        case title
        case description = "item_description"
        case isCompleted = "is_completed"
        case completedAt = "completed_at"
        case completedBy = "completed_by"
        case completionMethod = "completion_method"
        case orderIndex = "order_index"
        case isRequired = "is_required"
        case isBlocked = "is_blocked"
        case blockReason = "block_reason"
        case estimatedDuration = "estimated_duration"
        case actualDuration = "actual_duration"
        case priority
        case dependencyIds = "dependency_ids"
        case photoIds = "photo_ids"
        case videoIds = "video_ids"
        case voiceNoteUrls = "voice_note_urls"
        case aiDetectionConfidence = "ai_detection_confidence"
        case aiDetectionMethod = "ai_detection_method"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct ChecklistItemInputDTO: Codable {
    let title: String
    let description: String?
    let isRequired: Bool
    let priority: String
    let estimatedDuration: Int?
    let dependencyIds: [UUID]

    enum CodingKeys: String, CodingKey {
        case title
        case description
        case isRequired
        case priority
        case estimatedDuration
        case dependencyIds
    }
}

struct ChecklistItemCreateDTO: Codable {
    let title: String
    let description: String?
    let isRequired: Bool
    let priority: String
    let estimatedDuration: Int?
    let dependencyIds: [UUID]
}

struct ChecklistItemUpdateDTO: Codable {
    let title: String?
    let description: String?
    let isRequired: Bool?
    let priority: String?
    let isBlocked: Bool?
    let blockReason: String?
    let estimatedDuration: Int?
    let actualDuration: Int?
    let dependencyIds: [UUID]?
    let photoIds: [String]?
    let videoIds: [String]?
    let voiceNoteUrls: [String]?
}

struct ChecklistItemCompleteDTO: Codable {
    let completed: Bool
    let completionMethod: String?
    let aiConfidence: Double?
    let aiMethod: String?
    let actualDuration: Int?
}

struct ChecklistItemReorderDTO: Codable {
    let checklistId: UUID
    let itemOrders: [ItemOrder]

    struct ItemOrder: Codable {
        let id: UUID
        let orderIndex: Int
    }
}
