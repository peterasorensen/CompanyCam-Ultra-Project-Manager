//
//  ChecklistTemplate.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import Foundation
import SwiftData

@Model
final class ChecklistTemplate {
    var id: UUID
    var name: String
    var templateDescription: String?
    var industry: Industry
    var category: TemplateCategory
    var isDefault: Bool
    var isCustom: Bool
    var createdBy: String
    var createdAt: Date
    var updatedAt: Date
    var usageCount: Int

    @Relationship(deleteRule: .cascade, inverse: \TemplateItem.template)
    var items: [TemplateItem]

    init(
        id: UUID = UUID(),
        name: String,
        description: String? = nil,
        industry: Industry,
        category: TemplateCategory,
        isDefault: Bool = false,
        isCustom: Bool = false,
        createdBy: String
    ) {
        self.id = id
        self.name = name
        self.templateDescription = description
        self.industry = industry
        self.category = category
        self.isDefault = isDefault
        self.isCustom = isCustom
        self.createdBy = createdBy
        self.createdAt = Date()
        self.updatedAt = Date()
        self.usageCount = 0
        self.items = []
    }

    func createChecklist(projectId: String, createdBy: String) -> Checklist {
        let checklist = Checklist(
            projectId: projectId,
            title: name,
            description: templateDescription,
            industry: industry,
            templateId: id,
            createdBy: createdBy
        )

        for templateItem in items.sorted(by: { $0.order < $1.order }) {
            let item = ChecklistItem(
                title: templateItem.title,
                description: templateItem.itemDescription,
                order: templateItem.order,
                isRequired: templateItem.isRequired,
                dependencyIds: templateItem.dependencyIds
            )
            checklist.items.append(item)
        }

        usageCount += 1
        updatedAt = Date()

        return checklist
    }
}

@Model
final class TemplateItem {
    var id: UUID
    var title: String
    var itemDescription: String?
    var order: Int
    var isRequired: Bool
    var dependencyIds: [UUID]
    var estimatedDuration: TimeInterval?
    var suggestedPhotos: [String]
    var aiDetectionKeywords: [String]

    var template: ChecklistTemplate?

    init(
        id: UUID = UUID(),
        title: String,
        description: String? = nil,
        order: Int,
        isRequired: Bool = false,
        dependencyIds: [UUID] = [],
        estimatedDuration: TimeInterval? = nil,
        suggestedPhotos: [String] = [],
        aiDetectionKeywords: [String] = []
    ) {
        self.id = id
        self.title = title
        self.itemDescription = description
        self.order = order
        self.isRequired = isRequired
        self.dependencyIds = dependencyIds
        self.estimatedDuration = estimatedDuration
        self.suggestedPhotos = suggestedPhotos
        self.aiDetectionKeywords = aiDetectionKeywords
    }
}

enum TemplateCategory: String, Codable, CaseIterable {
    case installation = "Installation"
    case inspection = "Inspection"
    case maintenance = "Maintenance"
    case repair = "Repair"
    case safety = "Safety"
    case qualityControl = "Quality Control"
    case projectSetup = "Project Setup"
    case projectCloseout = "Project Closeout"
    case custom = "Custom"
}
