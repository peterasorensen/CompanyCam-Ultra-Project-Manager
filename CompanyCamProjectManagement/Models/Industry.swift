//
//  Industry.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import Foundation
import SwiftData

@Model
final class IndustryModel {
    var id: UUID
    var name: String
    var icon: String
    var color: String
    var isMainIndustry: Bool

    init(id: UUID = UUID(), name: String, icon: String, color: String, isMainIndustry: Bool = false) {
        self.id = id
        self.name = name
        self.icon = icon
        self.color = color
        self.isMainIndustry = isMainIndustry
    }

    static var allIndustries: [IndustryModel] {
        [
            IndustryModel(name: "Roofing", icon: "house.fill", color: "red", isMainIndustry: true),
            IndustryModel(name: "Restoration", icon: "wrench.and.screwdriver.fill", color: "orange", isMainIndustry: true),
            IndustryModel(name: "HVAC", icon: "wind", color: "blue", isMainIndustry: true),
            IndustryModel(name: "Solar", icon: "sun.max.fill", color: "yellow", isMainIndustry: true),
            IndustryModel(name: "Landscaping", icon: "leaf.fill", color: "green", isMainIndustry: true),
            IndustryModel(name: "General Contracting", icon: "hammer.fill", color: "gray", isMainIndustry: true),
            IndustryModel(name: "Distribution", icon: "shippingbox.fill", color: "brown"),
            IndustryModel(name: "Electrical", icon: "bolt.fill", color: "yellow"),
            IndustryModel(name: "Exteriors", icon: "building.2.fill", color: "indigo"),
            IndustryModel(name: "Fencing", icon: "line.3.horizontal", color: "brown"),
            IndustryModel(name: "Flooring", icon: "square.grid.3x3.fill", color: "purple"),
            IndustryModel(name: "Painting", icon: "paintbrush.fill", color: "pink"),
            IndustryModel(name: "Plumbing", icon: "pipe.and.drop.fill", color: "blue"),
            IndustryModel(name: "Pool Building", icon: "drop.fill", color: "cyan"),
            IndustryModel(name: "Property Management", icon: "building.fill", color: "gray"),
            IndustryModel(name: "Security", icon: "lock.shield.fill", color: "red"),
            IndustryModel(name: "Sign Installation", icon: "signpost.right.fill", color: "orange"),
            IndustryModel(name: "Stone", icon: "cube.fill", color: "gray"),
            IndustryModel(name: "Windows & Doors", icon: "door.left.hand.open", color: "indigo")
        ]
    }
}
