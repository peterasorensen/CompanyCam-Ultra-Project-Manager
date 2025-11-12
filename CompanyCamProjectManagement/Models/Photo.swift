//
//  Photo.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import Foundation
import SwiftData

@Model
final class Photo {
    var id: UUID
    var imageName: String
    var captureDate: Date
    var location: String
    var tags: [String]
    var detectedObjects: [DetectedObject]
    var annotations: [PhotoAnnotation]
    var aiAnalysisComplete: Bool
    var damageDetected: Bool
    var materialType: String?
    var estimatedQuantity: Int?
    var notes: String

    init(
        id: UUID = UUID(),
        imageName: String,
        captureDate: Date = Date(),
        location: String = "",
        tags: [String] = [],
        detectedObjects: [DetectedObject] = [],
        annotations: [PhotoAnnotation] = [],
        aiAnalysisComplete: Bool = false,
        damageDetected: Bool = false,
        materialType: String? = nil,
        estimatedQuantity: Int? = nil,
        notes: String = ""
    ) {
        self.id = id
        self.imageName = imageName
        self.captureDate = captureDate
        self.location = location
        self.tags = tags
        self.detectedObjects = detectedObjects
        self.annotations = annotations
        self.aiAnalysisComplete = aiAnalysisComplete
        self.damageDetected = damageDetected
        self.materialType = materialType
        self.estimatedQuantity = estimatedQuantity
        self.notes = notes
    }
}

@Model
final class DetectedObject {
    var id: UUID
    var label: String
    var confidence: Double
    var boundingBox: BoundingBox
    var objectType: DetectedObjectType

    init(
        id: UUID = UUID(),
        label: String,
        confidence: Double,
        boundingBox: BoundingBox,
        objectType: DetectedObjectType
    ) {
        self.id = id
        self.label = label
        self.confidence = confidence
        self.boundingBox = boundingBox
        self.objectType = objectType
    }
}

enum DetectedObjectType: String, Codable {
    case damage = "Damage"
    case material = "Material"
    case equipment = "Equipment"
    case general = "General"
}

@Model
final class BoundingBox {
    var x: Double
    var y: Double
    var width: Double
    var height: Double

    init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }
}

@Model
final class PhotoAnnotation {
    var id: UUID
    var type: AnnotationType
    var text: String
    var position: CGPointData
    var color: String

    init(
        id: UUID = UUID(),
        type: AnnotationType,
        text: String,
        position: CGPointData,
        color: String = "red"
    ) {
        self.id = id
        self.type = type
        self.text = text
        self.position = position
        self.color = color
    }
}

enum AnnotationType: String, Codable {
    case damage = "Damage"
    case measurement = "Measurement"
    case note = "Note"
    case highlight = "Highlight"
}

@Model
final class CGPointData {
    var x: Double
    var y: Double

    init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}
