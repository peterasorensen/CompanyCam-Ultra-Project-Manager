//
//  MaterialDetectionService.swift
//  CompanyCamProjectManagement
//
//  Service for identifying and counting materials in images
//

import Foundation
import UIKit
import Vision

class MaterialDetectionService {

    // MARK: - Properties

    private let confidenceThreshold: Double
    private let visionProcessor: VisionProcessor
    private let brandRecognitionEnabled: Bool

    // MARK: - Initialization

    init(
        confidenceThreshold: Double = 0.75,
        visionProcessor: VisionProcessor = VisionProcessor.shared,
        brandRecognitionEnabled: Bool = true
    ) {
        self.confidenceThreshold = confidenceThreshold
        self.visionProcessor = visionProcessor
        self.brandRecognitionEnabled = brandRecognitionEnabled
    }

    // MARK: - Public Methods

    /// Detect and count all materials in an image
    func detectMaterials(in image: UIImage, industry: AIDetectionIndustryType = .construction) async throws -> [MaterialDetection] {
        let startTime = Date()

        // Run parallel detection for different material categories
        async let roofingMaterials = detectRoofingMaterials(in: image)
        async let hvacMaterials = detectHVACMaterials(in: image)
        async let constructionMaterials = detectConstructionMaterials(in: image)
        async let landscapeMaterials = detectLandscapingMaterials(in: image)

        var allMaterials = try await [
            roofingMaterials,
            hvacMaterials,
            constructionMaterials,
            landscapeMaterials
        ].flatMap { $0 }

        // Filter by industry if specified
        if industry != .general {
            allMaterials = filterByIndustry(allMaterials, industry: industry)
        }

        let processingTime = Date().timeIntervalSince(startTime) * 1000
        print("Material detection completed in \(Int(processingTime))ms")

        return mergeSimilarMaterials(allMaterials)
    }

    /// Detect specific material type
    func detectSpecificMaterial(
        _ materialType: MaterialType,
        in image: UIImage
    ) async throws -> MaterialDetection? {
        let detections = try await visionProcessor.detectObjects(
            in: image,
            objectType: materialType.rawValue
        )

        guard let primaryDetection = detections.first(where: { $0.confidence >= confidenceThreshold }) else {
            return nil
        }

        let boundingBoxes = detections
            .filter { $0.confidence >= confidenceThreshold }
            .map { DetectionBoundingBox(rect: $0.boundingBox) }

        let quantity = countMaterials(from: detections, materialType: materialType)
        let brand = brandRecognitionEnabled ? try await detectBrand(in: image, for: materialType) : nil

        return MaterialDetection(
            materialType: materialType,
            brand: brand,
            quantity: quantity,
            confidence: primaryDetection.confidence,
            boundingBoxes: boundingBoxes,
            estimatedQuantity: createQuantityEstimate(for: materialType, count: quantity)
        )
    }

    /// Verify delivery against expected quantities
    func verifyDelivery(
        in image: UIImage,
        expectedMaterial: MaterialType,
        expectedQuantity: Int
    ) async throws -> (detection: MaterialDetection, alert: DeliveryAlert?) {
        guard let detection = try await detectSpecificMaterial(expectedMaterial, in: image) else {
            throw DetectionError(
                imageId: UUID(),
                errorCode: "MATERIAL_NOT_FOUND",
                message: "Expected material \(expectedMaterial.displayName) not found in image",
                timestamp: Date()
            )
        }

        let alert = createDeliveryAlert(
            expected: expectedQuantity,
            detected: detection.quantity,
            materialType: expectedMaterial
        )

        return (detection, alert)
    }

    // MARK: - Private Detection Methods

    private func detectRoofingMaterials(in image: UIImage) async throws -> [MaterialDetection] {
        let roofingTypes: [MaterialType] = [
            .asphaltShingles, .metalRoofing, .tileRoofing,
            .plywood, .osb, .underlayment, .flashingMetal
        ]

        return try await withThrowingTaskGroup(of: MaterialDetection?.self) { group in
            for materialType in roofingTypes {
                group.addTask {
                    try await self.detectSpecificMaterial(materialType, in: image)
                }
            }

            var materials: [MaterialDetection] = []
            for try await material in group {
                if let material = material {
                    materials.append(material)
                }
            }
            return materials
        }
    }

    private func detectHVACMaterials(in image: UIImage) async throws -> [MaterialDetection] {
        let hvacTypes: [MaterialType] = [
            .hvacUnit, .ductwork, .airHandler, .condenser
        ]

        return try await withThrowingTaskGroup(of: MaterialDetection?.self) { group in
            for materialType in hvacTypes {
                group.addTask {
                    try await self.detectSpecificMaterial(materialType, in: image)
                }
            }

            var materials: [MaterialDetection] = []
            for try await material in group {
                if let material = material {
                    materials.append(material)
                }
            }
            return materials
        }
    }

    private func detectConstructionMaterials(in image: UIImage) async throws -> [MaterialDetection] {
        let constructionTypes: [MaterialType] = [
            .lumber, .concrete, .bricks, .siding
        ]

        return try await withThrowingTaskGroup(of: MaterialDetection?.self) { group in
            for materialType in constructionTypes {
                group.addTask {
                    try await self.detectSpecificMaterial(materialType, in: image)
                }
            }

            var materials: [MaterialDetection] = []
            for try await material in group {
                if let material = material {
                    materials.append(material)
                }
            }
            return materials
        }
    }

    private func detectLandscapingMaterials(in image: UIImage) async throws -> [MaterialDetection] {
        let landscapeTypes: [MaterialType] = [
            .fencing, .pavers, .retainingWall, .gravel, .mulch, .soil
        ]

        return try await withThrowingTaskGroup(of: MaterialDetection?.self) { group in
            for materialType in landscapeTypes {
                group.addTask {
                    try await self.detectSpecificMaterial(materialType, in: image)
                }
            }

            var materials: [MaterialDetection] = []
            for try await material in group {
                if let material = material {
                    materials.append(material)
                }
            }
            return materials
        }
    }

    // MARK: - Brand Recognition

    private func detectBrand(in image: UIImage, for materialType: MaterialType) async throws -> String? {
        // Use OCR to detect brand text
        let textDetections = try await visionProcessor.detectText(in: image)

        // Common brand patterns for different materials
        let brandPatterns = getBrandPatterns(for: materialType)

        for text in textDetections {
            for pattern in brandPatterns {
                if text.lowercased().contains(pattern.lowercased()) {
                    return pattern
                }
            }
        }

        return nil
    }

    private func getBrandPatterns(for materialType: MaterialType) -> [String] {
        switch materialType {
        case .asphaltShingles:
            return ["GAF", "Owens Corning", "CertainTeed", "IKO", "Tamko"]
        case .hvacUnit:
            return ["Carrier", "Trane", "Lennox", "Rheem", "York", "Goodman"]
        case .solarPanel:
            return ["Tesla", "SunPower", "LG", "Panasonic", "Canadian Solar"]
        case .plywood, .osb:
            return ["LP", "Georgia-Pacific", "Weyerhaeuser"]
        default:
            return []
        }
    }

    // MARK: - Counting Logic

    private func countMaterials(from detections: [VisionDetection], materialType: MaterialType) -> Int {
        let validDetections = detections.filter { $0.confidence >= confidenceThreshold }

        switch materialType {
        case .asphaltShingles, .plywood, .osb:
            return countStackedMaterials(validDetections)
        case .hvacUnit, .condenser, .airHandler:
            return validDetections.count
        case .solarPanel:
            return countPanels(validDetections)
        case .fencing:
            return estimateFencingSections(validDetections)
        case .pavers, .bricks:
            return countPavers(validDetections)
        default:
            return validDetections.count
        }
    }

    private func countStackedMaterials(_ detections: [VisionDetection]) -> Int {
        // Estimate stack depth based on visual cues
        guard let primaryStack = detections.max(by: { $0.area < $1.area }) else {
            return 0
        }

        let stackDepth = estimateStackDepth(from: primaryStack)
        let visibleItems = detections.count
        let totalEstimate = visibleItems * stackDepth

        return max(totalEstimate, visibleItems)
    }

    private func countPanels(_ detections: [VisionDetection]) -> Int {
        // Group nearby detections that might be part of the same panel array
        var counted = Set<Int>()
        var totalPanels = 0

        for (index, detection) in detections.enumerated() {
            if !counted.contains(index) {
                counted.insert(index)
                totalPanels += 1

                // Count adjacent panels
                let adjacentPanels = findAdjacentPanels(to: detection, in: detections, excluding: counted)
                totalPanels += adjacentPanels.count
                counted.formUnion(adjacentPanels)
            }
        }

        return totalPanels
    }

    private func estimateFencingSections(_ detections: [VisionDetection]) -> Int {
        // Estimate number of fence sections based on visual segmentation
        let totalWidth = detections.map { $0.boundingBox.width }.reduce(0, +)
        let avgSectionWidth: CGFloat = 0.15 // Normalized width per section
        return max(1, Int(totalWidth / avgSectionWidth))
    }

    private func countPavers(_ detections: [VisionDetection]) -> Int {
        // For pavers, multiply visible count by estimated depth factor
        let visibleCount = detections.count
        let depthFactor = estimatePaverDepth(from: detections)
        return Int(Double(visibleCount) * depthFactor)
    }

    private func estimateStackDepth(from detection: VisionDetection) -> Int {
        // Use shadows and perspective cues to estimate stack depth
        let shadowIntensity = detection.metadata["shadow_intensity"] as? Double ?? 0.3
        let perspectiveAngle = detection.metadata["perspective_angle"] as? Double ?? 0.0

        if shadowIntensity > 0.7 && perspectiveAngle > 0.3 {
            return 5
        } else if shadowIntensity > 0.5 {
            return 3
        } else {
            return 1
        }
    }

    private func estimatePaverDepth(from detections: [VisionDetection]) -> Double {
        guard !detections.isEmpty else { return 1.0 }

        let avgArea = detections.map { $0.area }.reduce(0, +) / Double(detections.count)
        if avgArea > 0.02 {
            return 1.5
        } else if avgArea > 0.01 {
            return 1.2
        } else {
            return 1.0
        }
    }

    private func findAdjacentPanels(
        to detection: VisionDetection,
        in allDetections: [VisionDetection],
        excluding: Set<Int>
    ) -> Set<Int> {
        var adjacent = Set<Int>()
        let proximityThreshold: CGFloat = 0.05

        for (index, other) in allDetections.enumerated() {
            if !excluding.contains(index) {
                let distance = calculateDistance(detection.boundingBox, other.boundingBox)
                if distance < proximityThreshold {
                    adjacent.insert(index)
                }
            }
        }

        return adjacent
    }

    private func calculateDistance(_ rect1: CGRect, _ rect2: CGRect) -> CGFloat {
        let center1 = CGPoint(x: rect1.midX, y: rect1.midY)
        let center2 = CGPoint(x: rect2.midX, y: rect2.midY)
        let dx = center1.x - center2.x
        let dy = center1.y - center2.y
        return sqrt(dx * dx + dy * dy)
    }

    // MARK: - Helper Methods

    private func createQuantityEstimate(for materialType: MaterialType, count: Int) -> QuantityEstimate {
        let unit = getUnit(for: materialType)
        let variance = calculateVariance(for: materialType, count: count)

        return QuantityEstimate(
            estimatedCount: count,
            unit: unit,
            confidence: 0.85,
            variance: variance
        )
    }

    private func getUnit(for materialType: MaterialType) -> String {
        switch materialType {
        case .asphaltShingles:
            return "bundles"
        case .plywood, .osb:
            return "sheets"
        case .lumber:
            return "boards"
        case .bricks, .pavers:
            return "pieces"
        case .gravel, .mulch, .soil:
            return "cubic yards"
        default:
            return "units"
        }
    }

    private func calculateVariance(for materialType: MaterialType, count: Int) -> Double {
        // Variance increases with count for materials that are harder to count precisely
        let baseVariance: Double = switch materialType {
        case .asphaltShingles, .plywood, .osb:
            0.1
        case .bricks, .pavers:
            0.15
        default:
            0.05
        }

        return baseVariance * (1 + Double(count) / 100.0)
    }

    private func filterByIndustry(_ materials: [MaterialDetection], industry: AIDetectionIndustryType) -> [MaterialDetection] {
        materials.filter { material in
            switch industry {
            case .roofing:
                return [.asphaltShingles, .metalRoofing, .tileRoofing, .plywood, .osb, .underlayment, .flashingMetal]
                    .contains(material.materialType)
            case .hvac:
                return [.hvacUnit, .ductwork, .airHandler, .condenser].contains(material.materialType)
            case .landscaping:
                return [.fencing, .pavers, .retainingWall, .gravel, .mulch, .soil].contains(material.materialType)
            case .solar:
                return [.solarPanel, .solarInverter].contains(material.materialType)
            case .construction:
                return [.lumber, .concrete, .bricks, .siding, .plywood, .osb].contains(material.materialType)
            case .general:
                return true
            }
        }
    }

    private func mergeSimilarMaterials(_ materials: [MaterialDetection]) -> [MaterialDetection] {
        var merged: [MaterialType: MaterialDetection] = [:]

        for material in materials {
            if let existing = merged[material.materialType] {
                // Merge quantities and bounding boxes
                let combinedQuantity = existing.quantity + material.quantity
                let combinedBoxes = existing.boundingBoxes + material.boundingBoxes
                let avgConfidence = (existing.confidence + material.confidence) / 2

                merged[material.materialType] = MaterialDetection(
                    id: existing.id,
                    materialType: material.materialType,
                    brand: existing.brand ?? material.brand,
                    quantity: combinedQuantity,
                    confidence: avgConfidence,
                    boundingBoxes: combinedBoxes,
                    estimatedQuantity: createQuantityEstimate(
                        for: material.materialType,
                        count: combinedQuantity
                    )
                )
            } else {
                merged[material.materialType] = material
            }
        }

        return Array(merged.values).sorted { $0.confidence > $1.confidence }
    }

    private func createDeliveryAlert(
        expected: Int,
        detected: Int,
        materialType: MaterialType
    ) -> DeliveryAlert? {
        let variance = abs(expected - detected)
        let percentDiff = Double(variance) / Double(expected)

        if percentDiff < 0.05 {
            return DeliveryAlert(
                alertType: .match,
                message: "Delivery matches expected quantity",
                expectedQuantity: expected,
                detectedQuantity: detected,
                materialType: materialType
            )
        } else if detected < expected {
            return DeliveryAlert(
                alertType: .shortfall,
                message: "Delivery appears \(variance) units short of expected quantity",
                expectedQuantity: expected,
                detectedQuantity: detected,
                materialType: materialType
            )
        } else {
            return DeliveryAlert(
                alertType: .excess,
                message: "Delivery contains \(variance) units more than expected",
                expectedQuantity: expected,
                detectedQuantity: detected,
                materialType: materialType
            )
        }
    }
}
