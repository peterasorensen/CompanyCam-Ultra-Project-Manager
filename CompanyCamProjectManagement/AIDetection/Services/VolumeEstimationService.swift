//
//  VolumeEstimationService.swift
//  CompanyCamProjectManagement
//
//  Service for estimating volumes of loose materials
//

import Foundation
import UIKit
import Vision

class VolumeEstimationService {

    // MARK: - Properties

    private let confidenceThreshold: Double
    private let visionProcessor: VisionProcessor
    private let depthEstimationEnabled: Bool

    // Known reference object sizes (in feet)
    private let referenceObjects: [String: Double] = [
        "person": 5.5,          // Average human height
        "truck": 8.0,           // Standard pickup truck height
        "wheelbarrow": 2.0,     // Standard wheelbarrow height
        "shovel": 4.0,          // Standard shovel length
        "bucket": 1.0,          // 5-gallon bucket height
        "pallet": 4.0           // Standard pallet width
    ]

    // MARK: - Initialization

    init(
        confidenceThreshold: Double = 0.7,
        visionProcessor: VisionProcessor = VisionProcessor.shared,
        depthEstimationEnabled: Bool = true
    ) {
        self.confidenceThreshold = confidenceThreshold
        self.visionProcessor = visionProcessor
        self.depthEstimationEnabled = depthEstimationEnabled
    }

    // MARK: - Public Methods

    /// Estimate volume of loose materials in an image
    func estimateVolume(
        in image: UIImage,
        materialType: MaterialType? = nil
    ) async throws -> [VolumeEstimate] {
        let startTime = Date()

        // Detect loose materials
        let looseMaterials = try await detectLooseMaterials(in: image, specificType: materialType)

        // Find reference objects for scale
        let referenceObject = try await findReferenceObject(in: image)

        // Calculate volumes
        var estimates: [VolumeEstimate] = []
        for material in looseMaterials {
            if let estimate = try await calculateVolume(
                for: material,
                referenceObject: referenceObject,
                in: image
            ) {
                estimates.append(estimate)
            }
        }

        let processingTime = Date().timeIntervalSince(startTime) * 1000
        print("Volume estimation completed in \(Int(processingTime))ms")

        return estimates
    }

    /// Estimate volume for a specific material type
    func estimateSpecificVolume(
        _ materialType: MaterialType,
        in image: UIImage,
        referenceObjectName: String? = nil
    ) async throws -> VolumeEstimate? {
        guard materialType.isLooseMaterial else {
            throw DetectionError(
                imageId: UUID(),
                errorCode: "INVALID_MATERIAL_TYPE",
                message: "Material type \(materialType.displayName) is not a loose material",
                timestamp: Date()
            )
        }

        let detections = try await visionProcessor.detectObjects(
            in: image,
            objectType: materialType.rawValue
        )

        guard let primaryDetection = detections.max(by: { $0.area < $1.area }) else {
            return nil
        }

        var referenceObject: (name: String, size: Double)?
        if let refName = referenceObjectName {
            referenceObject = (refName, referenceObjects[refName] ?? 1.0)
        } else {
            referenceObject = try await findReferenceObject(in: image)
        }

        return try await calculateVolume(
            for: primaryDetection,
            materialType: materialType,
            referenceObject: referenceObject,
            in: image
        )
    }

    // MARK: - Private Detection Methods

    private func detectLooseMaterials(
        in image: UIImage,
        specificType: MaterialType? = nil
    ) async throws -> [(detection: VisionDetection, materialType: MaterialType)] {
        let looseMaterialTypes: [MaterialType] = specificType != nil
            ? [specificType!]
            : [.gravel, .mulch, .soil, .sand]

        var results: [(VisionDetection, MaterialType)] = []

        for materialType in looseMaterialTypes {
            let detections = try await visionProcessor.detectObjects(
                in: image,
                objectType: materialType.rawValue
            )

            for detection in detections where detection.confidence >= confidenceThreshold {
                results.append((detection, materialType))
            }
        }

        return results
    }

    private func findReferenceObject(in image: UIImage) async throws -> (name: String, size: Double)? {
        // Try to detect common reference objects
        for (objectName, objectSize) in referenceObjects {
            let detections = try await visionProcessor.detectObjects(
                in: image,
                objectType: objectName
            )

            if let detection = detections.first(where: { $0.confidence >= 0.6 }) {
                return (objectName, objectSize)
            }
        }

        return nil
    }

    // MARK: - Volume Calculation

    private func calculateVolume(
        for material: (detection: VisionDetection, materialType: MaterialType),
        referenceObject: (name: String, size: Double)?,
        in image: UIImage
    ) async throws -> VolumeEstimate? {
        return try await calculateVolume(
            for: material.detection,
            materialType: material.materialType,
            referenceObject: referenceObject,
            in: image
        )
    }

    private func calculateVolume(
        for detection: VisionDetection,
        materialType: MaterialType,
        referenceObject: (name: String, size: Double)?,
        in image: UIImage
    ) async throws -> VolumeEstimate? {
        let boundingBox = DetectionBoundingBox(rect: detection.boundingBox)

        // Calculate scale estimate
        let scaleEstimate = referenceObject != nil
            ? calculateScale(materialBox: detection.boundingBox, referenceObject: referenceObject!)
            : estimateScaleFromContext(detection: detection)

        // Estimate pile dimensions
        let dimensions = estimatePileDimensions(
            from: detection,
            scale: scaleEstimate,
            materialType: materialType
        )

        // Calculate volume based on pile shape
        let cubicFeet = calculateCubicFeet(
            dimensions: dimensions,
            pileShape: detectPileShape(from: detection)
        )

        let cubicYards = cubicFeet / 27.0 // Convert cubic feet to cubic yards

        // Calculate confidence based on available reference objects and detection quality
        let confidence = calculateVolumeConfidence(
            detection: detection,
            hasReference: referenceObject != nil,
            scaleEstimate: scaleEstimate
        )

        return VolumeEstimate(
            materialType: materialType,
            cubicYards: cubicYards,
            cubicFeet: cubicFeet,
            confidence: confidence,
            boundingBox: boundingBox,
            referenceObject: referenceObject?.name,
            scaleEstimate: scaleEstimate
        )
    }

    private func calculateScale(
        materialBox: CGRect,
        referenceObject: (name: String, size: Double)
    ) -> Double {
        // Simple scale calculation based on reference object
        // In a real implementation, this would use more sophisticated computer vision
        let referencePixelSize = 100.0 // Simulated reference size in pixels
        let pixelsPerFoot = referencePixelSize / referenceObject.size
        return pixelsPerFoot
    }

    private func estimateScaleFromContext(detection: VisionDetection) -> Double {
        // Estimate scale from image context and typical object sizes
        // Default assumption: image width represents approximately 20 feet
        let assumedSceneWidth: Double = 20.0
        let imageWidth: Double = 1000.0 // Simulated image width in pixels
        return imageWidth / assumedSceneWidth
    }

    private func estimatePileDimensions(
        from detection: VisionDetection,
        scale: Double,
        materialType: MaterialType
    ) -> (length: Double, width: Double, height: Double) {
        let boundingBox = detection.boundingBox

        // Convert pixel dimensions to feet
        let lengthFeet = Double(boundingBox.width) / scale
        let widthFeet = Double(boundingBox.height) / scale * 0.7 // Adjust for perspective

        // Estimate height based on visual cues and material type
        let heightFeet = estimateHeight(
            from: detection,
            baseWidth: widthFeet,
            materialType: materialType
        )

        return (lengthFeet, widthFeet, heightFeet)
    }

    private func estimateHeight(
        from detection: VisionDetection,
        baseWidth: Double,
        materialType: MaterialType
    ) -> Double {
        // Estimate height from shadows, perspective, and material characteristics
        let shadowIntensity = detection.metadata["shadow_intensity"] as? Double ?? 0.3
        let textureDetail = detection.metadata["texture_detail"] as? Double ?? 0.5

        // Base height estimate from width (typical pile aspect ratio)
        var heightEstimate = baseWidth * 0.4

        // Adjust based on shadow intensity (taller piles cast stronger shadows)
        heightEstimate *= (1.0 + shadowIntensity * 0.5)

        // Material-specific adjustments
        switch materialType {
        case .gravel:
            heightEstimate *= 0.8 // Gravel piles are typically flatter
        case .mulch:
            heightEstimate *= 1.1 // Mulch can pile higher
        case .soil:
            heightEstimate *= 0.9 // Soil settles to moderate height
        case .sand:
            heightEstimate *= 0.7 // Sand forms shallower piles
        default:
            break
        }

        return max(0.5, heightEstimate) // Minimum 6 inches
    }

    private func detectPileShape(from detection: VisionDetection) -> PileShape {
        let aspectRatio = detection.boundingBox.width / detection.boundingBox.height

        if aspectRatio > 2.0 {
            return .elongated
        } else if aspectRatio > 1.3 {
            return .conical
        } else {
            return .rounded
        }
    }

    private func calculateCubicFeet(
        dimensions: (length: Double, width: Double, height: Double),
        pileShape: PileShape
    ) -> Double {
        let (length, width, height) = dimensions

        switch pileShape {
        case .conical:
            // Volume of a cone: V = (1/3) * π * r² * h
            let radius = min(length, width) / 2
            return (1.0 / 3.0) * .pi * radius * radius * height

        case .elongated:
            // Volume of an elongated pile (approximated as half-cylinder)
            let radius = width / 2
            return 0.5 * .pi * radius * radius * length

        case .rounded:
            // Volume of a rounded pile (approximated as hemisphere)
            let radius = min(length, width) / 2
            return (2.0 / 3.0) * .pi * radius * radius * radius
        }
    }

    private func calculateVolumeConfidence(
        detection: VisionDetection,
        hasReference: Bool,
        scaleEstimate: Double
    ) -> Double {
        var confidence = detection.confidence

        // Boost confidence if we have a reference object
        if hasReference {
            confidence = min(confidence * 1.2, 0.95)
        } else {
            confidence *= 0.8 // Reduce confidence without reference
        }

        // Adjust for detection quality
        if detection.area > 0.2 {
            confidence *= 0.95 // Large, clear detection
        } else if detection.area < 0.05 {
            confidence *= 0.7 // Small, potentially unclear
        }

        return max(0.5, min(0.95, confidence))
    }

    // MARK: - Helper Types

    private enum PileShape {
        case conical
        case elongated
        case rounded
    }

    // MARK: - Public Utility Methods

    /// Convert cubic yards to tons for a given material type
    func convertToTons(cubicYards: Double, materialType: MaterialType) -> Double {
        // Approximate conversion factors (tons per cubic yard)
        let conversionFactor: Double = switch materialType {
        case .gravel:
            1.4
        case .sand:
            1.3
        case .soil:
            1.1
        case .mulch:
            0.4
        default:
            1.0
        }

        return cubicYards * conversionFactor
    }

    /// Get recommended order quantity based on estimate
    func getRecommendedOrderQuantity(
        estimate: VolumeEstimate,
        includeOverage: Bool = true
    ) -> (quantity: Double, unit: String) {
        var quantity = estimate.cubicYards

        if includeOverage {
            // Add 10% overage for typical waste/settling
            quantity *= 1.1
        }

        // Round up to nearest 0.5 cubic yards
        quantity = ceil(quantity * 2) / 2

        return (quantity, "cubic yards")
    }
}
