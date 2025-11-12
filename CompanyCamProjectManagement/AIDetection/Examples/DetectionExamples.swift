//
//  DetectionExamples.swift
//  CompanyCamProjectManagement
//
//  Usage examples for the AI Detection System
//

import Foundation
import UIKit

class DetectionExamples {

    // MARK: - Example 1: Basic Damage Detection

    func exampleDamageDetection() async throws {
        print("\n=== Example 1: Damage Detection ===")

        let service = AIDetectionService.shared

        // Load image (mock for example)
        let image = createMockImage()

        // Detect damage
        let damages = try await service.detectDamage(in: image, industry: .roofing)

        print("Found \(damages.count) damage areas:")
        for damage in damages {
            print("  - \(damage.damageType.displayName)")
            print("    Severity: \(damage.severity.displayName)")
            print("    Confidence: \(Int(damage.confidence * 100))%")
            print("    Description: \(damage.description)")
        }
    }

    // MARK: - Example 2: Material Counting

    func exampleMaterialCounting() async throws {
        print("\n=== Example 2: Material Counting ===")

        let service = AIDetectionService.shared
        let image = createMockImage()

        // Detect materials
        let materials = try await service.detectMaterials(in: image, industry: AIDetectionIndustryType.construction)

        print("Found \(materials.count) material types:")
        for material in materials {
            print("  - \(material.materialType.displayName)")
            print("    Quantity: \(material.quantity)")
            if let brand = material.brand {
                print("    Brand: \(brand)")
            }
            print("    Confidence: \(Int(material.confidence * 100))%")
        }
    }

    // MARK: - Example 3: Delivery Verification

    func exampleDeliveryVerification() async throws {
        print("\n=== Example 3: Delivery Verification ===")

        let service = AIDetectionService.shared
        let image = createMockImage()

        // Verify delivery
        let (detection, alert) = try await service.verifyDelivery(
            in: image,
            expectedMaterial: .asphaltShingles,
            expectedQuantity: 30
        )

        print("Delivery Verification Results:")
        print("  Expected: 30 bundles of \(detection.materialType.displayName)")
        print("  Detected: \(detection.quantity) bundles")

        if let alert = alert {
            switch alert.alertType {
            case .match:
                print("  ✓ Status: Delivery matches expected quantity")
            case .shortfall:
                let shortage = alert.expectedQuantity! - alert.detectedQuantity
                print("  ⚠️ Status: Delivery short by \(shortage) bundles")
            case .excess:
                let excess = alert.detectedQuantity - alert.expectedQuantity!
                print("  ℹ️ Status: Delivery has \(excess) extra bundles")
            }
        }
    }

    // MARK: - Example 4: Volume Estimation

    func exampleVolumeEstimation() async throws {
        print("\n=== Example 4: Volume Estimation ===")

        let service = AIDetectionService.shared
        let volumeService = VolumeEstimationService()
        let image = createMockImage()

        // Estimate volume
        let volumes = try await service.estimateVolume(in: image)

        print("Found \(volumes.count) volume estimates:")
        for volume in volumes {
            print("  - \(volume.materialType.displayName)")
            print("    Volume: \(String(format: "%.2f", volume.cubicYards)) cubic yards")
            print("    Volume: \(String(format: "%.2f", volume.cubicFeet)) cubic feet")

            if let reference = volume.referenceObject {
                print("    Reference: \(reference)")
            }

            // Convert to tons
            let tons = volumeService.convertToTons(
                cubicYards: volume.cubicYards,
                materialType: volume.materialType
            )
            print("    Estimated weight: \(String(format: "%.2f", tons)) tons")

            // Get recommended order quantity
            let (quantity, unit) = volumeService.getRecommendedOrderQuantity(
                estimate: volume,
                includeOverage: true
            )
            print("    Recommended order: \(String(format: "%.1f", quantity)) \(unit)")
        }
    }

    // MARK: - Example 5: Complete Detection

    func exampleCompleteDetection() async throws {
        print("\n=== Example 5: Complete Detection ===")

        let service = AIDetectionService.shared
        let image = createMockImage()

        // Run all detection types
        let result = try await service.detectAll(
            in: image,
            industry: .roofing,
            options: .default
        )

        print("Complete Detection Results:")
        print("  Damages: \(result.damages.count)")
        print("  Materials: \(result.materials.count)")
        print("  Volumes: \(result.volumes.count)")
        print("  Overall Confidence: \(Int(result.overallConfidence * 100))%")
        print("  Processing Time: \(result.metadata.processingTimeMs)ms")
        print("  Tags: \(result.tags.joined(separator: ", "))")

        // Check for critical damage
        let criticalDamages = result.damages.filter { $0.severity == .critical || $0.severity == .severe }
        if !criticalDamages.isEmpty {
            print("\n  ⚠️ ALERT: Found \(criticalDamages.count) critical/severe damage areas!")
            for damage in criticalDamages {
                print("    - \(damage.damageType.displayName) (\(damage.severity.displayName))")
            }
        }

        // Generate delivery alerts
        if let deliveryAlert = result.deliveryAlert {
            print("\n  📦 Delivery Alert: \(deliveryAlert.message)")
        }
    }

    // MARK: - Example 6: Visual Rendering

    func exampleVisualRendering() async throws {
        print("\n=== Example 6: Visual Rendering ===")

        let service = AIDetectionService.shared
        let renderer = DetectionRenderer()
        let image = createMockImage()

        // Detect all
        let result = try await service.detectAll(in: image, industry: .roofing)

        // Render complete detection
        let renderedImage = renderer.renderCompleteDetection(result, on: image)
        print("Generated annotated image with all detections")

        // Render only damages with custom config
        let damageImage = renderer.renderDamageDetections(
            result.damages,
            on: image,
            config: .damage
        )
        print("Generated damage-only visualization")

        // Render only materials
        let materialImage = renderer.renderMaterialDetections(
            result.materials,
            on: image,
            config: .material
        )
        print("Generated material-only visualization")

        // Export to file
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let outputURL = documentsPath.appendingPathComponent("annotated_image.jpg")

        try renderer.exportRenderedImage(
            renderedImage,
            to: outputURL,
            format: .jpeg,
            quality: 0.9
        )
        print("Exported annotated image to: \(outputURL.path)")
    }

    // MARK: - Example 7: Metadata Management

    func exampleMetadataManagement() async throws {
        print("\n=== Example 7: Metadata Management ===")

        let service = AIDetectionService.shared
        let metadataService = MetadataService()
        let image = createMockImage()

        // Detect with metadata saving enabled
        let result = try await service.detectAll(
            in: image,
            industry: .roofing,
            options: .default
        )

        // Retrieve saved metadata
        if let metadata = try await metadataService.getMetadata(for: result.imageId) {
            print("Retrieved Metadata:")
            print("  Image ID: \(metadata.imageId)")
            print("  Processed: \(metadata.processedAt)")
            print("  Processing Time: \(metadata.processingTimeMs)ms")
            print("  Model: \(metadata.modelVersion)")
            print("  Provider: \(metadata.apiProvider)")
            print("  Tags: \(metadata.tags.joined(separator: ", "))")

            // Custom fields
            print("  Custom Fields:")
            for (key, value) in metadata.customFields {
                print("    \(key): \(value)")
            }
        }

        // Search by tags
        let damageImages = try await metadataService.searchByTags(["has_damage"])
        print("\nFound \(damageImages.count) images with damage")

        // Generate analytics
        let allMetadata = try await metadataService.getAllMetadata()
        let analytics = metadataService.generateAnalytics(for: allMetadata)

        print("\nAnalytics:")
        print("  Total Images: \(analytics.totalImages)")
        print("  With Damage: \(analytics.damageImages)")
        print("  With Materials: \(analytics.materialImages)")
        print("  With Volumes: \(analytics.volumeImages)")
        print("  Avg Processing Time: \(analytics.averageProcessingTimeMs)ms")
        print("  Top Tags: \(analytics.topTags.prefix(5).joined(separator: ", "))")
    }

    // MARK: - Example 8: Batch Processing

    func exampleBatchProcessing() async throws {
        print("\n=== Example 8: Batch Processing ===")

        let service = AIDetectionService.shared

        // Create batch request
        let imageIds = (0..<5).map { _ in UUID() }
        let request = BatchDetectionRequest(
            images: imageIds,
            priority: .high,
            industryContext: .roofing
        )

        print("Processing batch of \(imageIds.count) images...")

        // Process batch
        let batchResult = try await service.processBatch(request)

        print("\nBatch Processing Results:")
        print("  Request ID: \(batchResult.requestId)")
        print("  Success: \(batchResult.successCount) images")
        print("  Failed: \(batchResult.failureCount) images")
        print("  Total Time: \(batchResult.totalProcessingTimeMs)ms")
        print("  Avg Time/Image: \(batchResult.totalProcessingTimeMs / imageIds.count)ms")

        // Show individual results
        for (index, result) in batchResult.results.enumerated() {
            print("\n  Image \(index + 1):")
            print("    Damages: \(result.damages.count)")
            print("    Materials: \(result.materials.count)")
            print("    Volumes: \(result.volumes.count)")
            print("    Processing Time: \(result.metadata.processingTimeMs)ms")
        }

        // Show errors if any
        if !batchResult.errors.isEmpty {
            print("\nErrors:")
            for error in batchResult.errors {
                print("  - \(error.errorCode): \(error.message)")
            }
        }
    }

    // MARK: - Example 9: Image Quality Assessment

    func exampleImageQualityAssessment() {
        print("\n=== Example 9: Image Quality Assessment ===")

        let image = createMockImage()

        // Assess quality
        let quality = ImageProcessingUtilities.assessQuality(image)

        print("Image Quality Assessment:")
        print("  Quality: \(quality.quality.rawValue)")
        print("  Overall Score: \(String(format: "%.2f", quality.overallScore))")
        print("  Resolution Score: \(String(format: "%.2f", quality.resolutionScore))")
        print("  Brightness Score: \(String(format: "%.2f", quality.brightnessScore))")
        print("  Brightness: \(String(format: "%.2f", quality.brightness))")
        print("  Size: \(Int(quality.size.width))x\(Int(quality.size.height))")

        if !quality.recommendations.isEmpty {
            print("\n  Recommendations:")
            for recommendation in quality.recommendations {
                print("    ⚠️ \(recommendation)")
            }
        } else {
            print("\n  ✓ Image quality is good for processing")
        }
    }

    // MARK: - Example 10: Industry-Specific Detection

    func exampleIndustrySpecificDetection() async throws {
        print("\n=== Example 10: Industry-Specific Detection ===")

        let service = AIDetectionService.shared
        let image = createMockImage()

        // Roofing industry
        print("\nRoofing Industry Detection:")
        let roofingResult = try await service.detectAll(in: image, industry: .roofing)
        print("  Damages: \(roofingResult.damages.count)")
        print("  Materials: \(roofingResult.materials.count)")

        // HVAC industry
        print("\nHVAC Industry Detection:")
        let hvacResult = try await service.detectAll(in: image, industry: .hvac)
        print("  Damages: \(hvacResult.damages.count)")
        print("  Materials: \(hvacResult.materials.count)")

        // Landscaping industry
        print("\nLandscaping Industry Detection:")
        let landscapeResult = try await service.detectAll(in: image, industry: .landscaping)
        print("  Damages: \(landscapeResult.damages.count)")
        print("  Volumes: \(landscapeResult.volumes.count)")

        // Solar industry
        print("\nSolar Industry Detection:")
        let solarResult = try await service.detectAll(in: image, industry: .solar)
        print("  Materials: \(solarResult.materials.count)")
    }

    // MARK: - Helper

    private func createMockImage() -> UIImage {
        let size = CGSize(width: 800, height: 600)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            // Create a gradient background
            let colors = [UIColor.systemBlue.cgColor, UIColor.systemGray.cgColor]
            let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors as CFArray,
                locations: [0.0, 1.0]
            )!

            context.cgContext.drawLinearGradient(
                gradient,
                start: .zero,
                end: CGPoint(x: size.width, y: size.height),
                options: []
            )
        }
    }
}

// MARK: - Run All Examples

extension DetectionExamples {

    func runAllExamples() async {
        print("\n╔════════════════════════════════════════════╗")
        print("║  AI Detection System - Usage Examples     ║")
        print("╚════════════════════════════════════════════╝")

        do {
            try await exampleDamageDetection()
            try await exampleMaterialCounting()
            try await exampleDeliveryVerification()
            try await exampleVolumeEstimation()
            try await exampleCompleteDetection()
            try await exampleVisualRendering()
            try await exampleMetadataManagement()
            try await exampleBatchProcessing()
            exampleImageQualityAssessment()
            try await exampleIndustrySpecificDetection()

            print("\n╔════════════════════════════════════════════╗")
            print("║  All examples completed successfully!     ║")
            print("╚════════════════════════════════════════════╝\n")

        } catch {
            print("\n❌ Error running examples: \(error.localizedDescription)")
        }
    }
}
