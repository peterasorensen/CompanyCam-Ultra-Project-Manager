//
//  PhotoService.swift
//  CompanyCamProjectManagement
//
//  Service for uploading photos with AI inference
//

import Foundation
import UIKit
import SwiftData

/// Response from the upload-and-infer endpoint
struct UploadAndInferResponse: Codable {
    let photoId: String
    let originalUrl: String
    let s3Key: String
    let inferenceUrl: String?
    let predictions: [PredictionResponse]
    let tags: [String]
    let imageSize: ImageSizeResponse?
    let predictionCount: Int

    struct PredictionResponse: Codable {
        let `class`: String
        let confidence: Double
        let bbox: BBoxResponse

        struct BBoxResponse: Codable {
            let x: Double
            let y: Double
            let width: Double
            let height: Double
        }
    }

    struct ImageSizeResponse: Codable {
        let width: Int
        let height: Int
    }
}

/// Service for managing photo uploads with AI inference
@MainActor
class PhotoService: ObservableObject {
    static let shared = PhotoService()

    @Published var isUploading = false
    @Published var uploadProgress: Double = 0.0
    @Published var lastError: Error?

    private init() {}

    /// Upload a photo and get AI inference results
    /// - Parameters:
    ///   - image: The UIImage to upload
    ///   - projectId: The project ID to associate with the photo
    ///   - checklistId: Optional checklist ID to associate with the photo
    ///   - caption: Optional caption for the photo
    /// - Returns: The upload response containing URLs and inference data
    func uploadPhotoWithInference(
        image: UIImage,
        projectId: String,
        checklistId: String? = nil,
        caption: String? = nil
    ) async throws -> UploadAndInferResponse {
        print("📸 PhotoService: Starting upload with inference")
        print("📸 Project ID: \(projectId)")

        isUploading = true
        uploadProgress = 0.0
        lastError = nil

        defer {
            isUploading = false
            uploadProgress = 0.0
        }

        // Convert image to JPEG data
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            let error = PhotoServiceError.imageConversionFailed
            lastError = error
            print("❌ PhotoService: Failed to convert image to JPEG")
            throw error
        }

        print("📸 Image size: \(imageData.count) bytes")
        uploadProgress = 0.1

        // Convert to base64
        let base64String = imageData.base64EncodedString()
        print("📸 Base64 encoded, length: \(base64String.count) chars")

        uploadProgress = 0.2

        // Build request body - only include non-nil optional fields
        var requestBody: [String: Any] = [
            "projectId": projectId,
            "fileName": "photo_\(Date().timeIntervalSince1970).jpg",
            "fileType": "image/jpeg",
            "imageData": base64String
        ]

        // Only add optional fields if they have values
        if let checklistId = checklistId {
            requestBody["checklistId"] = checklistId
        }
        if let caption = caption {
            requestBody["caption"] = caption
        }

        print("📸 Sending API request to /photos/upload-and-infer")
        uploadProgress = 0.3

        do {
            // Make API request
            let startTime = Date()
            let response: UploadAndInferResponse = try await APIClient.shared.request(
                .uploadAndInferPhoto,
                method: .post,
                body: AnyCodable(requestBody)
            )
            let duration = Date().timeIntervalSince(startTime)

            print("✅ PhotoService: Upload and inference complete in \(String(format: "%.2f", duration))s")
            print("✅ Photo ID: \(response.photoId)")
            print("✅ Predictions: \(response.predictions.count)")
            print("✅ Tags: \(response.tags)")

            uploadProgress = 1.0

            return response
        } catch {
            print("❌ PhotoService: Upload failed - \(error.localizedDescription)")
            lastError = error
            throw error
        }
    }

    /// Save a photo without AI inference (when AI is disabled)
    /// - Parameters:
    ///   - image: The UIImage to save
    ///   - projectId: The project ID to associate with the photo
    ///   - context: The ModelContext to save to
    ///   - project: The project to associate the photo with
    ///   - checklistItemId: Optional checklist item ID to associate with the photo
    /// - Returns: The created Photo object
    func savePhotoWithoutInference(
        image: UIImage,
        projectId: String,
        context: ModelContext,
        project: Project? = nil,
        checklistItemId: String? = nil
    ) async throws -> Photo {
        print("📸 PhotoService: Uploading photo without AI inference")

        // Convert image to JPEG data
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            throw PhotoServiceError.imageConversionFailed
        }

        // Convert to base64
        let base64String = imageData.base64EncodedString()

        // Build request body for basic upload
        var requestBody: [String: Any] = [
            "projectId": projectId,
            "fileName": "photo_\(Date().timeIntervalSince1970).jpg",
            "fileType": "image/jpeg",
            "imageData": base64String
        ]

        if let checklistId = checklistItemId {
            requestBody["checklistId"] = checklistId
        }

        // Upload to backend (without inference)
        struct BasicUploadResponse: Codable {
            let photoId: String
            let originalUrl: String
            let s3Key: String
        }

        let response: BasicUploadResponse = try await APIClient.shared.request(
            .uploadPhoto(projectId: projectId),
            method: .post,
            body: AnyCodable(requestBody)
        )

        // Create Photo model without inference data
        let photo = Photo(
            s3Url: response.originalUrl,
            s3Key: response.s3Key,
            captureDate: Date(),
            tags: [],
            aiAnalysisComplete: false,
            damageDetected: false,
            backendPhotoId: response.photoId,
            project: project,
            checklistItemId: checklistItemId
        )

        // Add photo to project if provided
        if let project = project {
            project.photos.append(photo)
        }

        context.insert(photo)
        try context.save()

        print("✅ PhotoService: Photo saved without inference - ID: \(response.photoId)")
        return photo
    }

    /// Save the upload response to a Photo model
    /// - Parameters:
    ///   - response: The upload response from the backend
    ///   - context: The ModelContext to save to
    ///   - project: The project to associate the photo with
    ///   - checklistItemId: Optional checklist item ID to associate with the photo
    /// - Returns: The created Photo object
    func savePhotoToDatabase(
        response: UploadAndInferResponse,
        context: ModelContext,
        project: Project? = nil,
        checklistItemId: String? = nil
    ) throws -> Photo {
        // Extract S3 key from URL (format: https://bucket.s3.region.amazonaws.com/key)
        let s3Key = extractS3Key(from: response.originalUrl)

        // Convert inference data to JSON string
        let inferenceData = InferenceData(
            predictions: response.predictions.map { pred in
                InferenceData.Prediction(
                    class: pred.class,
                    confidence: pred.confidence,
                    bbox: InferenceData.Prediction.BBox(
                        x: pred.bbox.x,
                        y: pred.bbox.y,
                        width: pred.bbox.width,
                        height: pred.bbox.height
                    )
                )
            },
            tags: response.tags,
            imageSize: response.imageSize.map { size in
                InferenceData.ImageSize(width: size.width, height: size.height)
            },
            predictionCount: response.predictionCount
        )

        let encoder = JSONEncoder()
        let inferenceJSON = try encoder.encode(inferenceData)
        let inferenceJSONString = String(data: inferenceJSON, encoding: .utf8)

        // Create Photo model with S3 URL
        let photo = Photo(
            s3Url: response.originalUrl,
            s3Key: s3Key,
            captureDate: Date(),
            tags: response.tags,
            aiAnalysisComplete: true,
            damageDetected: !response.predictions.isEmpty,
            inferenceImageUrl: response.inferenceUrl,
            inferenceDataJSON: inferenceJSONString,
            modelVersion: "ultra-roof-damage-detector-ipf3o/6",
            backendPhotoId: response.photoId,
            project: project,
            checklistItemId: checklistItemId
        )

        // Convert predictions to DetectedObject models
        for prediction in response.predictions {
            let boundingBox = BoundingBox(
                x: prediction.bbox.x,
                y: prediction.bbox.y,
                width: prediction.bbox.width,
                height: prediction.bbox.height
            )

            let detectedObject = DetectedObject(
                label: prediction.class,
                confidence: prediction.confidence,
                boundingBox: boundingBox,
                objectType: mapClassToObjectType(prediction.class)
            )

            photo.detectedObjects.append(detectedObject)
        }

        // Add photo to project if provided
        if let project = project {
            project.photos.append(photo)
        }

        context.insert(photo)
        try context.save()

        return photo
    }

    // MARK: - Helper Methods

    /// Extract S3 key from full S3 URL
    private func extractS3Key(from url: String) -> String {
        // Format: https://bucket.s3.region.amazonaws.com/key
        // or: https://bucket.s3.amazonaws.com/key
        guard let urlObj = URL(string: url) else { return "" }

        // Remove leading slash and return path
        let key = urlObj.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        return key
    }

    /// Map prediction class to DetectedObjectType
    private func mapClassToObjectType(_ className: String) -> DetectedObjectType {
        let lowercased = className.lowercased()

        if lowercased.contains("damage") || lowercased.contains("crack") || lowercased.contains("missing") {
            return .damage
        } else if lowercased.contains("shingle") || lowercased.contains("material") || lowercased.contains("wood") {
            return .material
        } else if lowercased.contains("equipment") || lowercased.contains("tool") {
            return .equipment
        } else {
            return .general
        }
    }
}

// MARK: - Supporting Types

/// Wrapper for encoding Any to JSON
struct AnyCodable: Encodable {
    let value: Any

    init(_ value: Any) {
        self.value = value
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()

        if let dict = value as? [String: Any] {
            try container.encode(DynamicCodingKey.dictionary(dict))
        } else if let array = value as? [Any] {
            try container.encode(DynamicCodingKey.array(array))
        } else if let string = value as? String {
            try container.encode(string)
        } else if let int = value as? Int {
            try container.encode(int)
        } else if let double = value as? Double {
            try container.encode(double)
        } else if let bool = value as? Bool {
            try container.encode(bool)
        } else {
            try container.encodeNil()
        }
    }
}

enum DynamicCodingKey: Encodable {
    case dictionary([String: Any])
    case array([Any])

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()

        switch self {
        case .dictionary(let dict):
            let wrapped = dict.mapValues { AnyCodable($0) }
            try container.encode(wrapped)
        case .array(let array):
            let wrapped = array.map { AnyCodable($0) }
            try container.encode(wrapped)
        }
    }
}

enum PhotoServiceError: LocalizedError {
    case imageConversionFailed
    case uploadFailed
    case saveFailed

    var errorDescription: String? {
        switch self {
        case .imageConversionFailed:
            return "Failed to convert image to JPEG"
        case .uploadFailed:
            return "Failed to upload photo to server"
        case .saveFailed:
            return "Failed to save photo to database"
        }
    }
}
