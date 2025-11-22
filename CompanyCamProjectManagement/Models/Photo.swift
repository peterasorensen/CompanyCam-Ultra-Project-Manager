//
//  Photo.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import Foundation
import SwiftData
import UIKit

@Model
final class Photo {
    var id: UUID
    var s3Url: String = "" // Primary S3 URL for the original image
    var s3Key: String = "" // S3 object key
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

    // Backend photo URLs and inference data
    var inferenceImageUrl: String? // Optional inference visualization URL
    var inferenceDataJSON: String? // Stores JSON string of predictions
    var modelVersion: String?
    var backendPhotoId: String? // ID from backend database

    // Relationship to parent project
    var project: Project?

    // Optional relationship to checklist item
    var checklistItemId: String?

    init(
        id: UUID = UUID(),
        s3Url: String,
        s3Key: String,
        captureDate: Date = Date(),
        location: String = "",
        tags: [String] = [],
        detectedObjects: [DetectedObject] = [],
        annotations: [PhotoAnnotation] = [],
        aiAnalysisComplete: Bool = false,
        damageDetected: Bool = false,
        materialType: String? = nil,
        estimatedQuantity: Int? = nil,
        notes: String = "",
        inferenceImageUrl: String? = nil,
        inferenceDataJSON: String? = nil,
        modelVersion: String? = nil,
        backendPhotoId: String? = nil,
        project: Project? = nil,
        checklistItemId: String? = nil
    ) {
        self.id = id
        self.s3Url = s3Url
        self.s3Key = s3Key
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
        self.inferenceImageUrl = inferenceImageUrl
        self.inferenceDataJSON = inferenceDataJSON
        self.modelVersion = modelVersion
        self.backendPhotoId = backendPhotoId
        self.project = project
        self.checklistItemId = checklistItemId
    }

    // Helper computed property to decode inference data
    var inferenceData: InferenceData? {
        guard let jsonString = inferenceDataJSON,
              let data = jsonString.data(using: .utf8) else {
            return nil
        }
        return try? JSONDecoder().decode(InferenceData.self, from: data)
    }
}

// Inference data structure
struct InferenceData: Codable {
    let predictions: [Prediction]
    let tags: [String]?
    let imageSize: ImageSize?
    let predictionCount: Int?

    struct Prediction: Codable {
        let `class`: String
        let confidence: Double
        let bbox: BBox

        struct BBox: Codable {
            let x: Double
            let y: Double
            let width: Double
            let height: Double
        }
    }

    struct ImageSize: Codable {
        let width: Int
        let height: Int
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
