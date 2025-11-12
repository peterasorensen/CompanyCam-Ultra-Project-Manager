//
//  MetadataService.swift
//  CompanyCamProjectManagement
//
//  Service for managing detection metadata and tagging
//

import Foundation
import UIKit

class MetadataService {

    // MARK: - Properties

    private let storage: MetadataStorage
    private let tagGenerator: TagGenerator

    // MARK: - Initialization

    init(
        storage: MetadataStorage = LocalMetadataStorage(),
        tagGenerator: TagGenerator = TagGenerator()
    ) {
        self.storage = storage
        self.tagGenerator = tagGenerator
    }

    // MARK: - Public Methods

    /// Save detection metadata
    func saveMetadata(_ metadata: DetectionMetadata) async throws {
        try await storage.save(metadata)
    }

    /// Retrieve metadata for an image
    func getMetadata(for imageId: UUID) async throws -> DetectionMetadata? {
        return try await storage.get(imageId: imageId)
    }

    /// Delete metadata for an image
    func deleteMetadata(for imageId: UUID) async throws {
        try await storage.delete(imageId: imageId)
    }

    /// Generate tags from detection result
    func generateTags(from result: DetectionResult) -> [String] {
        return tagGenerator.generateTags(from: result)
    }

    /// Create metadata from detection result
    func createMetadata(
        from result: DetectionResult,
        processingTimeMs: Int,
        modelVersion: String,
        apiProvider: String
    ) -> DetectionMetadata {
        let tags = generateTags(from: result)

        var customFields: [String: String] = [:]

        // Add damage summary
        if !result.damages.isEmpty {
            customFields["damage_count"] = "\(result.damages.count)"
            let severities = result.damages.map { $0.severity.rawValue }
            customFields["damage_severities"] = severities.joined(separator: ",")
        }

        // Add material summary
        if !result.materials.isEmpty {
            customFields["material_count"] = "\(result.materials.count)"
            let totalQuantity = result.materials.reduce(0) { $0 + $1.quantity }
            customFields["total_material_quantity"] = "\(totalQuantity)"
        }

        // Add volume summary
        if !result.volumes.isEmpty {
            customFields["volume_count"] = "\(result.volumes.count)"
            let totalCubicYards = result.volumes.reduce(0.0) { $0 + $1.cubicYards }
            customFields["total_cubic_yards"] = String(format: "%.2f", totalCubicYards)
        }

        return DetectionMetadata(
            imageId: result.imageId,
            processingTimeMs: processingTimeMs,
            modelVersion: modelVersion,
            apiProvider: apiProvider,
            tags: tags,
            customFields: customFields
        )
    }

    /// Search metadata by tags
    func searchByTags(_ tags: [String]) async throws -> [DetectionMetadata] {
        return try await storage.searchByTags(tags)
    }

    /// Get all metadata
    func getAllMetadata() async throws -> [DetectionMetadata] {
        return try await storage.getAll()
    }

    /// Export metadata as JSON
    func exportMetadata(for imageId: UUID) async throws -> Data {
        guard let metadata = try await getMetadata(for: imageId) else {
            throw MetadataError.notFound(imageId: imageId)
        }

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        return try encoder.encode(metadata)
    }

    /// Import metadata from JSON
    func importMetadata(from data: Data) async throws -> DetectionMetadata {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let metadata = try decoder.decode(DetectionMetadata.self, from: data)
        try await saveMetadata(metadata)

        return metadata
    }
}

// MARK: - Tag Generator

class TagGenerator {

    func generateTags(from result: DetectionResult) -> [String] {
        var tags: [String] = []

        // Damage tags
        for damage in result.damages {
            tags.append("damage:\(damage.damageType.rawValue)")
            tags.append("severity:\(damage.severity.rawValue)")
            tags.append("industry:\(damage.industry.rawValue)")
        }

        // Material tags
        for material in result.materials {
            tags.append("material:\(material.materialType.rawValue)")
            if let brand = material.brand {
                tags.append("brand:\(brand.lowercased())")
            }
        }

        // Volume tags
        for volume in result.volumes {
            tags.append("volume:\(volume.materialType.rawValue)")
            if volume.cubicYards > 5.0 {
                tags.append("large_volume")
            }
        }

        // Delivery alert tags
        if let alert = result.deliveryAlert {
            tags.append("delivery_alert:\(alert.alertType.rawValue)")
        }

        // General categorization
        if !result.damages.isEmpty {
            tags.append("has_damage")
        }
        if !result.materials.isEmpty {
            tags.append("has_materials")
        }
        if !result.volumes.isEmpty {
            tags.append("has_volumes")
        }

        // Quality tags based on confidence
        if result.overallConfidence > 0.9 {
            tags.append("high_confidence")
        } else if result.overallConfidence < 0.7 {
            tags.append("low_confidence")
        }

        return Array(Set(tags)).sorted()
    }
}

// MARK: - Storage Protocol

protocol MetadataStorage {
    func save(_ metadata: DetectionMetadata) async throws
    func get(imageId: UUID) async throws -> DetectionMetadata?
    func delete(imageId: UUID) async throws
    func getAll() async throws -> [DetectionMetadata]
    func searchByTags(_ tags: [String]) async throws -> [DetectionMetadata]
}

// MARK: - Local Storage Implementation

class LocalMetadataStorage: MetadataStorage {

    private let fileManager = FileManager.default
    private let storageDirectory: URL

    init() {
        // Create storage directory in application support
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        storageDirectory = appSupport.appendingPathComponent("AIDetectionMetadata", isDirectory: true)

        try? fileManager.createDirectory(at: storageDirectory, withIntermediateDirectories: true)
    }

    func save(_ metadata: DetectionMetadata) async throws {
        let fileURL = storageDirectory.appendingPathComponent("\(metadata.imageId.uuidString).json")

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        let data = try encoder.encode(metadata)
        try data.write(to: fileURL, options: .atomic)
    }

    func get(imageId: UUID) async throws -> DetectionMetadata? {
        let fileURL = storageDirectory.appendingPathComponent("\(imageId.uuidString).json")

        guard fileManager.fileExists(atPath: fileURL.path) else {
            return nil
        }

        let data = try Data(contentsOf: fileURL)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        return try decoder.decode(DetectionMetadata.self, from: data)
    }

    func delete(imageId: UUID) async throws {
        let fileURL = storageDirectory.appendingPathComponent("\(imageId.uuidString).json")

        if fileManager.fileExists(atPath: fileURL.path) {
            try fileManager.removeItem(at: fileURL)
        }
    }

    func getAll() async throws -> [DetectionMetadata] {
        let files = try fileManager.contentsOfDirectory(
            at: storageDirectory,
            includingPropertiesForKeys: nil
        )

        var allMetadata: [DetectionMetadata] = []

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        for fileURL in files where fileURL.pathExtension == "json" {
            if let data = try? Data(contentsOf: fileURL),
               let metadata = try? decoder.decode(DetectionMetadata.self, from: data) {
                allMetadata.append(metadata)
            }
        }

        return allMetadata.sorted { $0.processedAt > $1.processedAt }
    }

    func searchByTags(_ tags: [String]) async throws -> [DetectionMetadata] {
        let allMetadata = try await getAll()

        return allMetadata.filter { metadata in
            tags.allSatisfy { tag in
                metadata.tags.contains(tag)
            }
        }
    }
}

// MARK: - Cloud Storage Implementation (Mock)

class CloudMetadataStorage: MetadataStorage {

    private let apiEndpoint: String
    private let apiKey: String

    init(apiEndpoint: String, apiKey: String) {
        self.apiEndpoint = apiEndpoint
        self.apiKey = apiKey
    }

    func save(_ metadata: DetectionMetadata) async throws {
        // Mock cloud save - would integrate with actual backend
        print("Saving metadata to cloud: \(metadata.imageId)")
        try await Task.sleep(nanoseconds: 100_000_000) // Simulate network delay
    }

    func get(imageId: UUID) async throws -> DetectionMetadata? {
        // Mock cloud retrieval
        print("Retrieving metadata from cloud: \(imageId)")
        try await Task.sleep(nanoseconds: 100_000_000)
        return nil
    }

    func delete(imageId: UUID) async throws {
        // Mock cloud deletion
        print("Deleting metadata from cloud: \(imageId)")
        try await Task.sleep(nanoseconds: 100_000_000)
    }

    func getAll() async throws -> [DetectionMetadata] {
        // Mock cloud retrieval
        print("Retrieving all metadata from cloud")
        try await Task.sleep(nanoseconds: 100_000_000)
        return []
    }

    func searchByTags(_ tags: [String]) async throws -> [DetectionMetadata] {
        // Mock cloud search
        print("Searching metadata by tags: \(tags.joined(separator: ", "))")
        try await Task.sleep(nanoseconds: 100_000_000)
        return []
    }
}

// MARK: - Errors

enum MetadataError: Error, LocalizedError {
    case notFound(imageId: UUID)
    case saveFailed(imageId: UUID, reason: String)
    case retrievalFailed(imageId: UUID, reason: String)

    var errorDescription: String? {
        switch self {
        case .notFound(let imageId):
            return "Metadata not found for image: \(imageId)"
        case .saveFailed(let imageId, let reason):
            return "Failed to save metadata for image \(imageId): \(reason)"
        case .retrievalFailed(let imageId, let reason):
            return "Failed to retrieve metadata for image \(imageId): \(reason)"
        }
    }
}

// MARK: - Metadata Analytics

extension MetadataService {

    /// Get analytics for a collection of metadata
    func generateAnalytics(for metadata: [DetectionMetadata]) -> MetadataAnalytics {
        let totalImages = metadata.count

        let damageImages = metadata.filter { $0.tags.contains("has_damage") }.count
        let materialImages = metadata.filter { $0.tags.contains("has_materials") }.count
        let volumeImages = metadata.filter { $0.tags.contains("has_volumes") }.count

        let avgProcessingTime = metadata.isEmpty ? 0 : metadata.reduce(0) { $0 + $1.processingTimeMs } / metadata.count

        let tagFrequency = metadata.flatMap { $0.tags }
            .reduce(into: [:]) { counts, tag in
                counts[tag, default: 0] += 1
            }

        let topTags = tagFrequency.sorted { $0.value > $1.value }
            .prefix(10)
            .map { $0.key }

        return MetadataAnalytics(
            totalImages: totalImages,
            damageImages: damageImages,
            materialImages: materialImages,
            volumeImages: volumeImages,
            averageProcessingTimeMs: avgProcessingTime,
            topTags: Array(topTags),
            tagFrequency: tagFrequency
        )
    }
}

struct MetadataAnalytics {
    let totalImages: Int
    let damageImages: Int
    let materialImages: Int
    let volumeImages: Int
    let averageProcessingTimeMs: Int
    let topTags: [String]
    let tagFrequency: [String: Int]
}
