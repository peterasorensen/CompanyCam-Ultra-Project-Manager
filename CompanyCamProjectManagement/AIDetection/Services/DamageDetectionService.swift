//
//  DamageDetectionService.swift
//  CompanyCamProjectManagement
//
//  Service for detecting and classifying damage in images
//

import Foundation
import UIKit
import Vision

class DamageDetectionService {

    // MARK: - Properties

    private let confidenceThreshold: Double
    private let visionProcessor: VisionProcessor

    // MARK: - Initialization

    init(confidenceThreshold: Double = 0.7, visionProcessor: VisionProcessor = VisionProcessor.shared) {
        self.confidenceThreshold = confidenceThreshold
        self.visionProcessor = visionProcessor
    }

    // MARK: - Public Methods

    /// Detect all damage types in an image
    func detectDamage(in image: UIImage, industry: AIDetectionIndustryType = .roofing) async throws -> [DamageDetection] {
        let startTime = Date()

        // Run parallel detection for different damage types
        async let hailDamages = detectHailImpact(in: image)
        async let windDamages = detectWindDamage(in: image)
        async let missingShingles = detectMissingShingles(in: image)
        async let industrySpecific = detectIndustrySpecificDamage(in: image, industry: industry)

        let allDamages = try await [
            hailDamages,
            windDamages,
            missingShingles,
            industrySpecific
        ].flatMap { $0 }

        let processingTime = Date().timeIntervalSince(startTime) * 1000
        print("Damage detection completed in \(Int(processingTime))ms")

        return filterAndMergeDamages(allDamages)
    }

    /// Detect specific damage type
    func detectSpecificDamage(
        _ damageType: DamageType,
        in image: UIImage,
        industry: IndustryType
    ) async throws -> [DamageDetection] {
        switch damageType {
        case .hailImpact:
            return try await detectHailImpact(in: image)
        case .windDamage, .stormDamage:
            return try await detectWindDamage(in: image)
        case .missingShingles:
            return try await detectMissingShingles(in: image)
        case .hvacWear, .hvacCorrosion, .hvacLeakage:
            return try await detectHVACDamage(in: image, type: damageType)
        default:
            return try await detectGeneralDamage(in: image, type: damageType)
        }
    }

    // MARK: - Private Detection Methods

    private func detectHailImpact(in image: UIImage) async throws -> [DamageDetection] {
        // Simulate vision-based detection with realistic patterns
        let detections = try await visionProcessor.detectObjects(
            in: image,
            objectType: "hail_damage"
        )

        return detections.compactMap { detection -> DamageDetection? in
            guard detection.confidence >= confidenceThreshold else { return nil }

            let severity = calculateHailSeverity(from: detection)
            let boundingBox = DetectionBoundingBox(rect: detection.boundingBox)

            return DamageDetection(
                damageType: .hailImpact,
                severity: severity,
                confidence: detection.confidence,
                boundingBox: boundingBox,
                segmentationMask: detection.mask,
                description: generateHailDamageDescription(severity: severity),
                industry: .roofing
            )
        }
    }

    private func detectWindDamage(in image: UIImage) async throws -> [DamageDetection] {
        let detections = try await visionProcessor.detectObjects(
            in: image,
            objectType: "wind_damage"
        )

        return detections.compactMap { detection -> DamageDetection? in
            guard detection.confidence >= confidenceThreshold else { return nil }

            let severity = calculateWindSeverity(from: detection)
            let boundingBox = DetectionBoundingBox(rect: detection.boundingBox)

            return DamageDetection(
                damageType: .windDamage,
                severity: severity,
                confidence: detection.confidence,
                boundingBox: boundingBox,
                segmentationMask: detection.mask,
                description: generateWindDamageDescription(severity: severity),
                industry: .roofing
            )
        }
    }

    private func detectMissingShingles(in image: UIImage) async throws -> [DamageDetection] {
        let detections = try await visionProcessor.detectObjects(
            in: image,
            objectType: "missing_shingles"
        )

        return detections.compactMap { detection -> DamageDetection? in
            guard detection.confidence >= confidenceThreshold else { return nil }

            let severity: DamageSeverity = detection.area > 0.1 ? .severe : .moderate
            let boundingBox = DetectionBoundingBox(rect: detection.boundingBox)

            let count = estimateMissingShingleCount(from: detection)

            return DamageDetection(
                damageType: .missingShingles,
                severity: severity,
                confidence: detection.confidence,
                boundingBox: boundingBox,
                segmentationMask: detection.mask,
                description: "Approximately \(count) missing shingles detected",
                industry: .roofing
            )
        }
    }

    private func detectHVACDamage(
        in image: UIImage,
        type: DamageType
    ) async throws -> [DamageDetection] {
        let objectType = switch type {
        case .hvacWear: "hvac_wear"
        case .hvacCorrosion: "hvac_corrosion"
        case .hvacLeakage: "hvac_leakage"
        default: "hvac_damage"
        }

        let detections = try await visionProcessor.detectObjects(
            in: image,
            objectType: objectType
        )

        return detections.compactMap { detection -> DamageDetection? in
            guard detection.confidence >= confidenceThreshold else { return nil }

            let severity = calculateHVACSeverity(from: detection, type: type)
            let boundingBox = DetectionBoundingBox(rect: detection.boundingBox)

            return DamageDetection(
                damageType: type,
                severity: severity,
                confidence: detection.confidence,
                boundingBox: boundingBox,
                segmentationMask: detection.mask,
                description: generateHVACDamageDescription(type: type, severity: severity),
                industry: .hvac
            )
        }
    }

    private func detectIndustrySpecificDamage(
        in image: UIImage,
        industry: AIDetectionIndustryType
    ) async throws -> [DamageDetection] {
        switch industry {
        case .hvac:
            async let h1 = detectHVACDamage(in: image, type: .hvacWear)
            async let h2 = detectHVACDamage(in: image, type: .hvacCorrosion)
            return try await h1 + h2

        case .landscaping:
            return try await detectLandscapingDamage(in: image)

        case .roofing, .construction, .solar, .general:
            return []
        }
    }

    private func detectLandscapingDamage(in image: UIImage) async throws -> [DamageDetection] {
        let detections = try await visionProcessor.detectObjects(
            in: image,
            objectType: "landscape_damage"
        )

        return detections.compactMap { detection -> DamageDetection? in
            guard detection.confidence >= confidenceThreshold else { return nil }

            let damageType = classifyLandscapeDamage(from: detection)
            let severity = calculateLandscapeSeverity(from: detection)
            let boundingBox = DetectionBoundingBox(rect: detection.boundingBox)

            return DamageDetection(
                damageType: damageType,
                severity: severity,
                confidence: detection.confidence,
                boundingBox: boundingBox,
                segmentationMask: detection.mask,
                description: generateLandscapeDamageDescription(type: damageType, severity: severity),
                industry: .landscaping
            )
        }
    }

    private func detectGeneralDamage(
        in image: UIImage,
        type: DamageType
    ) async throws -> [DamageDetection] {
        let detections = try await visionProcessor.detectObjects(
            in: image,
            objectType: type.rawValue
        )

        return detections.compactMap { detection -> DamageDetection? in
            guard detection.confidence >= confidenceThreshold else { return nil }

            let severity = calculateGeneralSeverity(from: detection)
            let boundingBox = DetectionBoundingBox(rect: detection.boundingBox)

            return DamageDetection(
                damageType: type,
                severity: severity,
                confidence: detection.confidence,
                boundingBox: boundingBox,
                segmentationMask: detection.mask,
                description: generateGeneralDamageDescription(type: type, severity: severity),
                industry: .general
            )
        }
    }

    // MARK: - Helper Methods

    private func calculateHailSeverity(from detection: VisionDetection) -> DamageSeverity {
        let area = detection.area
        let intensity = detection.metadata["intensity"] as? Double ?? 0.5

        if area > 0.15 || intensity > 0.8 {
            return .severe
        } else if area > 0.08 || intensity > 0.6 {
            return .moderate
        } else {
            return .minor
        }
    }

    private func calculateWindSeverity(from detection: VisionDetection) -> DamageSeverity {
        let area = detection.area
        let displacement = detection.metadata["displacement"] as? Double ?? 0.3

        if area > 0.2 || displacement > 0.7 {
            return .severe
        } else if area > 0.1 || displacement > 0.5 {
            return .moderate
        } else {
            return .minor
        }
    }

    private func calculateHVACSeverity(
        from detection: VisionDetection,
        type: DamageType
    ) -> DamageSeverity {
        let corrosionLevel = detection.metadata["corrosion"] as? Double ?? 0.0
        let wearLevel = detection.metadata["wear"] as? Double ?? 0.0

        let severity = max(corrosionLevel, wearLevel)

        if severity > 0.75 {
            return .critical
        } else if severity > 0.5 {
            return .severe
        } else if severity > 0.3 {
            return .moderate
        } else {
            return .minor
        }
    }

    private func calculateLandscapeSeverity(from detection: VisionDetection) -> DamageSeverity {
        let area = detection.area
        if area > 0.3 {
            return .severe
        } else if area > 0.15 {
            return .moderate
        } else {
            return .minor
        }
    }

    private func calculateGeneralSeverity(from detection: VisionDetection) -> DamageSeverity {
        let confidence = detection.confidence
        let area = detection.area

        if confidence > 0.9 && area > 0.2 {
            return .severe
        } else if confidence > 0.8 && area > 0.1 {
            return .moderate
        } else {
            return .minor
        }
    }

    private func estimateMissingShingleCount(from detection: VisionDetection) -> Int {
        let area = detection.area
        let avgShingleArea = 0.01 // Approximate area per shingle in normalized coordinates
        return max(1, Int(area / avgShingleArea))
    }

    private func classifyLandscapeDamage(from detection: VisionDetection) -> DamageType {
        guard let category = detection.metadata["category"] as? String else {
            return .erosion
        }

        switch category {
        case "dead_vegetation":
            return .deadVegetation
        case "drainage":
            return .poorDrainage
        default:
            return .erosion
        }
    }

    private func filterAndMergeDamages(_ damages: [DamageDetection]) -> [DamageDetection] {
        var filtered: [DamageDetection] = []

        for damage in damages {
            if !hasOverlap(damage, in: filtered) {
                filtered.append(damage)
            } else if let existingIndex = findOverlappingIndex(damage, in: filtered) {
                // Keep the one with higher confidence
                if damage.confidence > filtered[existingIndex].confidence {
                    filtered[existingIndex] = damage
                }
            }
        }

        return filtered.sorted { $0.confidence > $1.confidence }
    }

    private func hasOverlap(_ damage: DamageDetection, in damages: [DamageDetection]) -> Bool {
        return damages.contains { existing in
            calculateIOU(damage.boundingBox.rect, existing.boundingBox.rect) > 0.5
        }
    }

    private func findOverlappingIndex(_ damage: DamageDetection, in damages: [DamageDetection]) -> Int? {
        return damages.firstIndex { existing in
            calculateIOU(damage.boundingBox.rect, existing.boundingBox.rect) > 0.5
        }
    }

    private func calculateIOU(_ rect1: CGRect, _ rect2: CGRect) -> Double {
        let intersection = rect1.intersection(rect2)
        if intersection.isNull {
            return 0.0
        }

        let intersectionArea = intersection.width * intersection.height
        let union = rect1.union(rect2)
        let unionArea = union.width * union.height

        return Double(intersectionArea / unionArea)
    }

    // MARK: - Description Generators

    private func generateHailDamageDescription(severity: DamageSeverity) -> String {
        switch severity {
        case .minor:
            return "Minor hail impact detected. Small dents or marks visible on surface."
        case .moderate:
            return "Moderate hail damage detected. Multiple impact points affecting shingle integrity."
        case .severe:
            return "Severe hail damage detected. Extensive impact damage requiring immediate attention."
        case .critical:
            return "Critical hail damage detected. Structural integrity compromised."
        }
    }

    private func generateWindDamageDescription(severity: DamageSeverity) -> String {
        switch severity {
        case .minor:
            return "Minor wind damage detected. Slight lifting or displacement visible."
        case .moderate:
            return "Moderate wind damage detected. Shingles lifted or partially displaced."
        case .severe:
            return "Severe wind damage detected. Significant displacement or missing sections."
        case .critical:
            return "Critical wind damage detected. Extensive structural damage present."
        }
    }

    private func generateHVACDamageDescription(type: DamageType, severity: DamageSeverity) -> String {
        let severityDesc = severity.displayName.lowercased()
        switch type {
        case .hvacWear:
            return "\(severity.displayName) HVAC wear detected. Unit shows signs of \(severityDesc) deterioration."
        case .hvacCorrosion:
            return "\(severity.displayName) corrosion detected on HVAC components. Requires \(severityDesc) maintenance."
        case .hvacLeakage:
            return "\(severity.displayName) leakage detected in HVAC system. Immediate attention recommended."
        default:
            return "\(severity.displayName) HVAC damage detected."
        }
    }

    private func generateLandscapeDamageDescription(type: DamageType, severity: DamageSeverity) -> String {
        switch type {
        case .erosion:
            return "\(severity.displayName) erosion detected. Soil displacement visible."
        case .deadVegetation:
            return "\(severity.displayName) vegetation damage. Dead or dying plants detected."
        case .poorDrainage:
            return "\(severity.displayName) drainage issues detected. Water pooling or improper flow."
        default:
            return "\(severity.displayName) landscape damage detected."
        }
    }

    private func generateGeneralDamageDescription(type: DamageType, severity: DamageSeverity) -> String {
        return "\(severity.displayName) \(type.displayName.lowercased()) detected."
    }
}
