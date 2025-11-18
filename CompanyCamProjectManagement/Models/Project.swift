//
//  Project.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import Foundation
import SwiftData

@Model
final class Project {
    var id: UUID
    var name: String
    var descriptionText: String
    var industry: String
    var address: String
    var createdDate: Date
    var status: ProjectStatus

    @Relationship(deleteRule: .cascade)
    var photos: [Photo]

    @Relationship(deleteRule: .cascade)
    var checklists: [Checklist]

    var estimatedValue: Double
    var clientName: String
    var clientPhone: String
    var clientEmail: String

    init(
        id: UUID = UUID(),
        name: String,
        descriptionText: String = "",
        industry: String,
        address: String = "",
        createdDate: Date = Date(),
        status: ProjectStatus = .active,
        photos: [Photo] = [],
        checklists: [Checklist] = [],
        estimatedValue: Double = 0,
        clientName: String = "",
        clientPhone: String = "",
        clientEmail: String = ""
    ) {
        self.id = id
        self.name = name
        self.descriptionText = descriptionText
        self.industry = industry
        self.address = address
        self.createdDate = createdDate
        self.status = status
        self.photos = photos
        self.checklists = checklists
        self.estimatedValue = estimatedValue
        self.clientName = clientName
        self.clientPhone = clientPhone
        self.clientEmail = clientEmail
    }

    var progressPercentage: Double {
        guard !checklists.isEmpty else { return 0 }
        let totalItems = checklists.flatMap { $0.items }.count
        guard totalItems > 0 else { return 0 }
        let completedItems = checklists.flatMap { $0.items }.filter { $0.isCompleted }.count
        return Double(completedItems) / Double(totalItems) * 100
    }
}

enum ProjectStatus: String, Codable, CaseIterable {
    case active = "Active"
    case onHold = "On Hold"
    case completed = "Completed"
    case archived = "Archived"

    var icon: String {
        switch self {
        case .active: return "play.circle.fill"
        case .onHold: return "pause.circle.fill"
        case .completed: return "checkmark.circle.fill"
        case .archived: return "archivebox.fill"
        }
    }

    var color: String {
        switch self {
        case .active: return "green"
        case .onHold: return "orange"
        case .completed: return "blue"
        case .archived: return "gray"
        }
    }
}
