//
//  AIDetectionService.swift
//  CompanyCamProjectManagement
//
//  Main coordinator for AI detection system
//

import Foundation
import UIKit

@MainActor
class AIDetectionService {

    // MARK: - Singleton

    static let shared = AIDetectionService()

    // MARK: - Configuration

    struct Configuration {
        let useOpenAI: Bool
        let useReplicate: Bool
        let openAIKey: String
        let replicateKey: String
        let performanceTarget: Int // Target processing time in ms

        static let `default` = Configuration(
            useOpenAI: false,
            useReplicate: true, // Using mock mode
            openAIKey: "",
            replicateKey: "",
            performanceTarget: 500
        )
    }

    // MARK: - Properties

    private let configuration: Configuration
    private let damageDetectionService: DamageDetectionService
    private let materialDetectionService: MaterialDetectionService
    private let volumeEstimationService: VolumeEstimationService
    private let metadataService: MetadataService
    private let renderer: DetectionRenderer

    private var openAIProvider: OpenAIVisionProvider?
    private var replicateProvider: ReplicateProvider?

    // MARK: - Initialization

    init(configuration: Configuration = .default) {
        self.configuration = configuration

        self.damageDetectionService = DamageDetectionService()
        self.materialDetectionService = MaterialDetectionService()
        self.volumeEstimationService = VolumeEstimationService()
        self.metadataService = MetadataService()
        self.renderer = DetectionRenderer()

        if configuration.useOpenAI && !configuration.openAIKey.isEmpty {
            let openAIConfig = OpenAIVisionProvider.Configuration(
                apiKey: configuration.openAIKey,
                model: "gpt-4-vision-preview",
                maxTokens: 1000,
                temperature: 0.2,
                timeout: 30.0
            )
            self.openAIProvider = OpenAIVisionProvider(configuration: openAIConfig)
        }

        if configuration.useReplicate {
            let replicateConfig = ReplicateProvider.Configuration(
                apiKey: configuration.replicateKey,
                timeout: 60.0,
                useMockMode: true
            )
            self.replicateProvider = ReplicateProvider(configuration: replicateConfig)
        }
    }

    // MARK: - Public API

    /// Perform complete detection on an image
    func detectAll(
        in image: UIImage,
        industry: AIDetectionIndustryType = .general,
        options: DetectionOptions = .default
    ) async throws -> DetectionResult {
        let startTime = Date()
        let imageId = UUID()

        async let damages = options.detectDamage
            ? damageDetectionService.detectDamage(in: image, industry: industry)
            : []

        async let materials = options.detectMaterials
            ? materialDetectionService.detectMaterials(in: image, industry: industry)
            : []

        async let volumes = options.detectVolumes
            ? volumeEstimationService.estimateVolume(in: image)
            : []

        let detectedDamages = try await damages
        let detectedMaterials = try await materials
        let detectedVolumes = try await volumes

        let processingTime = Int(Date().timeIntervalSince(startTime) * 1000)

        // Calculate overall confidence
        let overallConfidence = calculateOverallConfidence(
            damages: detectedDamages,
            materials: detectedMaterials,
            volumes: detectedVolumes
        )

        // Create metadata
        let metadata = DetectionMetadata(
            imageId: imageId,
            processingTimeMs: processingTime,
            modelVersion: "v1.0.0",
            apiProvider: determineAPIProvider(),
            tags: [],
            customFields: [:]
        )

        // Create result
        let result = DetectionResult(
            imageId: imageId,
            damages: detectedDamages,
            materials: detectedMaterials,
            volumes: detectedVolumes,
            metadata: metadata,
            overallConfidence: overallConfidence,
            tags: metadataService.generateTags(from: createTemporaryResult(
                imageId: imageId,
                damages: detectedDamages,
                materials: detectedMaterials,
                volumes: detectedVolumes,
                metadata: metadata,
                overallConfidence: overallConfidence
            ))
        )

        // Save metadata if enabled
        if options.saveMetadata {
            let finalMetadata = metadataService.createMetadata(
                from: result,
                processingTimeMs: processingTime,
                modelVersion: "v1.0.0",
                apiProvider: determineAPIProvider()
            )
            try await metadataService.saveMetadata(finalMetadata)
        }

        logPerformance(processingTime: processingTime)

        return result
    }

    /// Detect only damage in an image
    func detectDamage(
        in image: UIImage,
        industry: AIDetectionIndustryType = .roofing
    ) async throws -> [DamageDetection] {
        return try await damageDetectionService.detectDamage(in: image, industry: industry)
    }

    /// Detect only materials in an image
    func detectMaterials(
        in image: UIImage,
        industry: AIDetectionIndustryType = .construction
    ) async throws -> [MaterialDetection] {
        return try await materialDetectionService.detectMaterials(in: image, industry: industry)
    }

    /// Estimate only volume in an image
    func estimateVolume(in image: UIImage) async throws -> [VolumeEstimate] {
        return try await volumeEstimationService.estimateVolume(in: image)
    }

    /// Verify material delivery
    func verifyDelivery(
        in image: UIImage,
        expectedMaterial: MaterialType,
        expectedQuantity: Int
    ) async throws -> (detection: MaterialDetection, alert: DeliveryAlert?) {
        return try await materialDetectionService.verifyDelivery(
            in: image,
            expectedMaterial: expectedMaterial,
            expectedQuantity: expectedQuantity
        )
    }

    /// Render detections on image
    func renderDetections(
        _ result: DetectionResult,
        on image: UIImage
    ) -> UIImage {
        return renderer.renderCompleteDetection(result, on: image)
    }

    /// Batch process multiple images
    func processBatch(
        _ request: BatchDetectionRequest
    ) async throws -> BatchDetectionResult {
        let startTime = Date()
        let requestId = UUID()

        var results: [DetectionResult] = []
        var errors: [DetectionError] = []
        var successCount = 0
        var failureCount = 0

        for imageId in request.images {
            do {
                // In production, load actual image from storage
                let mockImage = createMockImage()

                let result = try await detectAll(
                    in: mockImage,
                    industry: request.industryContext ?? AIDetectionIndustryType.general,
                    options: DetectionOptions(
                        detectDamage: true,
                        detectMaterials: true,
                        detectVolumes: true,
                        saveMetadata: true
                    )
                )

                results.append(result)
                successCount += 1
            } catch {
                errors.append(DetectionError(
                    imageId: imageId,
                    errorCode: "PROCESSING_FAILED",
                    message: error.localizedDescription,
                    timestamp: Date()
                ))
                failureCount += 1
            }
        }

        let totalProcessingTime = Int(Date().timeIntervalSince(startTime) * 1000)

        return BatchDetectionResult(
            requestId: requestId,
            results: results,
            totalProcessingTimeMs: totalProcessingTime,
            successCount: successCount,
            failureCount: failureCount,
            errors: errors
        )
    }

    // MARK: - Advanced Detection (Using External APIs)

    /// Detect using OpenAI Vision API
    func detectUsingOpenAI(
        in image: UIImage,
        damageTypes: [DamageType]
    ) async throws -> [DamageDetection] {
        guard let provider = openAIProvider else {
            throw AIDetectionError.providerNotConfigured(provider: "OpenAI")
        }

        let apiResults = try await provider.detectDamage(in: image, damageTypes: damageTypes)

        return apiResults.map { result in
            DamageDetection(
                damageType: DamageType(rawValue: result.type) ?? .structuralDamage,
                severity: DamageSeverity(rawValue: result.severity) ?? .moderate,
                confidence: result.confidence,
                boundingBox: DetectionBoundingBox(
                    x: CGFloat(result.boundingBox.x),
                    y: CGFloat(result.boundingBox.y),
                    width: CGFloat(result.boundingBox.width),
                    height: CGFloat(result.boundingBox.height)
                ),
                description: result.description,
                industry: .roofing
            )
        }
    }

    /// Detect using Replicate fine-tuned models
    func detectUsingReplicate(
        in image: UIImage,
        modelType: ReplicateProvider.ModelType
    ) async throws -> DetectionResult {
        guard let provider = replicateProvider else {
            throw AIDetectionError.providerNotConfigured(provider: "Replicate")
        }

        let startTime = Date()
        let imageId = UUID()

        let prediction = try await provider.runPrediction(
            model: modelType,
            image: image
        )

        // Parse results based on model type
        let result: DetectionResult

        switch modelType {
        case .roofingDamageDetection:
            let damages = try await provider.detectRoofingDamage(in: image)
            result = createResultFromReplicateDamages(
                damages,
                imageId: imageId,
                processingTimeMs: prediction.processingTimeMs
            )

        case .materialIdentification:
            let materials = try await provider.identifyMaterials(in: image, industry: "construction")
            result = createResultFromReplicateMaterials(
                materials,
                imageId: imageId,
                processingTimeMs: prediction.processingTimeMs
            )

        case .volumeEstimation:
            let volumes = try await provider.estimateVolume(in: image)
            result = createResultFromReplicateVolumes(
                volumes,
                imageId: imageId,
                processingTimeMs: prediction.processingTimeMs
            )

        default:
            throw AIDetectionError.unsupportedModelType
        }

        return result
    }

    // MARK: - Private Helpers

    private func calculateOverallConfidence(
        damages: [DamageDetection],
        materials: [MaterialDetection],
        volumes: [VolumeEstimate]
    ) -> Double {
        var totalConfidence = 0.0
        var count = 0

        for damage in damages {
            totalConfidence += damage.confidence
            count += 1
        }

        for material in materials {
            totalConfidence += material.confidence
            count += 1
        }

        for volume in volumes {
            totalConfidence += volume.confidence
            count += 1
        }

        return count > 0 ? totalConfidence / Double(count) : 0.0
    }

    private func determineAPIProvider() -> String {
        if configuration.useOpenAI {
            return "OpenAI"
        } else if configuration.useReplicate {
            return "Replicate"
        } else {
            return "Local"
        }
    }

    private func logPerformance(processingTime: Int) {
        let status = processingTime <= configuration.performanceTarget ? "✓" : "⚠️"
        print("\(status) Detection completed in \(processingTime)ms (target: \(configuration.performanceTarget)ms)")
    }

    private func createMockImage() -> UIImage {
        let size = CGSize(width: 800, height: 600)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            UIColor.lightGray.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
    }

    private func createTemporaryResult(
        imageId: UUID,
        damages: [DamageDetection],
        materials: [MaterialDetection],
        volumes: [VolumeEstimate],
        metadata: DetectionMetadata,
        overallConfidence: Double
    ) -> DetectionResult {
        DetectionResult(
            imageId: imageId,
            damages: damages,
            materials: materials,
            volumes: volumes,
            metadata: metadata,
            overallConfidence: overallConfidence,
            tags: []
        )
    }

    // MARK: - Replicate Result Conversion

    private func createResultFromReplicateDamages(
        _ damages: [ReplicateProvider.ReplicateDamageDetection],
        imageId: UUID,
        processingTimeMs: Int
    ) -> DetectionResult {
        let detections = damages.map { damage in
            DamageDetection(
                damageType: DamageType(rawValue: damage.damageType) ?? .structuralDamage,
                severity: DamageSeverity(rawValue: damage.severity) ?? .moderate,
                confidence: damage.confidence,
                boundingBox: DetectionBoundingBox(
                    x: CGFloat(damage.boundingBox.x),
                    y: CGFloat(damage.boundingBox.y),
                    width: CGFloat(damage.boundingBox.width),
                    height: CGFloat(damage.boundingBox.height)
                ),
                description: "Detected via Replicate model",
                industry: .roofing
            )
        }

        let metadata = DetectionMetadata(
            imageId: imageId,
            processingTimeMs: processingTimeMs,
            modelVersion: "replicate-v1",
            apiProvider: "Replicate"
        )

        return DetectionResult(
            imageId: imageId,
            damages: detections,
            metadata: metadata,
            overallConfidence: detections.isEmpty ? 0 : detections.reduce(0) { $0 + $1.confidence } / Double(detections.count)
        )
    }

    private func createResultFromReplicateMaterials(
        _ materials: [ReplicateProvider.ReplicateMaterialDetection],
        imageId: UUID,
        processingTimeMs: Int
    ) -> DetectionResult {
        let detections = materials.map { material in
            MaterialDetection(
                materialType: MaterialType(rawValue: material.materialType) ?? .lumber,
                brand: material.brand,
                quantity: material.quantity,
                confidence: material.confidence,
                boundingBoxes: material.boundingBoxes.map { bbox in
                    DetectionBoundingBox(
                        x: CGFloat(bbox.x),
                        y: CGFloat(bbox.y),
                        width: CGFloat(bbox.width),
                        height: CGFloat(bbox.height)
                    )
                }
            )
        }

        let metadata = DetectionMetadata(
            imageId: imageId,
            processingTimeMs: processingTimeMs,
            modelVersion: "replicate-v1",
            apiProvider: "Replicate"
        )

        return DetectionResult(
            imageId: imageId,
            materials: detections,
            metadata: metadata,
            overallConfidence: detections.isEmpty ? 0 : detections.reduce(0) { $0 + $1.confidence } / Double(detections.count)
        )
    }

    private func createResultFromReplicateVolumes(
        _ volumes: [ReplicateProvider.ReplicateVolumeEstimate],
        imageId: UUID,
        processingTimeMs: Int
    ) -> DetectionResult {
        let estimates = volumes.map { volume in
            VolumeEstimate(
                materialType: MaterialType(rawValue: volume.materialType) ?? .gravel,
                cubicYards: volume.cubicYards,
                cubicFeet: volume.cubicFeet,
                confidence: volume.confidence,
                boundingBox: DetectionBoundingBox(x: 0.2, y: 0.2, width: 0.4, height: 0.4),
                referenceObject: volume.referenceObject
            )
        }

        let metadata = DetectionMetadata(
            imageId: imageId,
            processingTimeMs: processingTimeMs,
            modelVersion: "replicate-v1",
            apiProvider: "Replicate"
        )

        return DetectionResult(
            imageId: imageId,
            volumes: estimates,
            metadata: metadata,
            overallConfidence: estimates.isEmpty ? 0 : estimates.reduce(0) { $0 + $1.confidence } / Double(estimates.count)
        )
    }
}

// MARK: - Detection Options

struct DetectionOptions {
    let detectDamage: Bool
    let detectMaterials: Bool
    let detectVolumes: Bool
    let saveMetadata: Bool

    static let `default` = DetectionOptions(
        detectDamage: true,
        detectMaterials: true,
        detectVolumes: true,
        saveMetadata: true
    )

    static let damageOnly = DetectionOptions(
        detectDamage: true,
        detectMaterials: false,
        detectVolumes: false,
        saveMetadata: true
    )

    static let materialsOnly = DetectionOptions(
        detectDamage: false,
        detectMaterials: true,
        detectVolumes: false,
        saveMetadata: true
    )

    static let volumesOnly = DetectionOptions(
        detectDamage: false,
        detectMaterials: false,
        detectVolumes: true,
        saveMetadata: true
    )
}

// MARK: - Errors

enum AIDetectionError: Error, LocalizedError {
    case providerNotConfigured(provider: String)
    case unsupportedModelType
    case processingFailed(reason: String)

    var errorDescription: String? {
        switch self {
        case .providerNotConfigured(let provider):
            return "\(provider) provider not configured"
        case .unsupportedModelType:
            return "Unsupported model type"
        case .processingFailed(let reason):
            return "Processing failed: \(reason)"
        }
    }
}
