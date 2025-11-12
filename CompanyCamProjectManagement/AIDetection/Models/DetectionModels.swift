//
//  DetectionModels.swift
//  CompanyCamProjectManagement
//
//  AI Detection Models and Enums
//

import Foundation
import CoreGraphics
import UIKit

// MARK: - Detection Types

enum DamageType: String, Codable, CaseIterable {
    // Roofing Damage
    case hailImpact = "hail_impact"
    case windDamage = "wind_damage"
    case stormDamage = "storm_damage"
    case missingShingles = "missing_shingles"
    case crackingShingles = "cracking_shingles"
    case leakDamage = "leak_damage"
    case structuralDamage = "structural_damage"

    // HVAC Damage
    case hvacWear = "hvac_wear"
    case hvacCorrosion = "hvac_corrosion"
    case hvacLeakage = "hvac_leakage"

    // Landscaping Issues
    case erosion = "erosion"
    case deadVegetation = "dead_vegetation"
    case poorDrainage = "poor_drainage"

    // General Construction
    case waterDamage = "water_damage"
    case moldGrowth = "mold_growth"
    case paintDamage = "paint_damage"
    case crackingConcrete = "cracking_concrete"

    var displayName: String {
        switch self {
        case .hailImpact: return "Hail Impact"
        case .windDamage: return "Wind Damage"
        case .stormDamage: return "Storm Damage"
        case .missingShingles: return "Missing Shingles"
        case .crackingShingles: return "Cracking Shingles"
        case .leakDamage: return "Leak Damage"
        case .structuralDamage: return "Structural Damage"
        case .hvacWear: return "HVAC Wear"
        case .hvacCorrosion: return "HVAC Corrosion"
        case .hvacLeakage: return "HVAC Leakage"
        case .erosion: return "Erosion"
        case .deadVegetation: return "Dead Vegetation"
        case .poorDrainage: return "Poor Drainage"
        case .waterDamage: return "Water Damage"
        case .moldGrowth: return "Mold Growth"
        case .paintDamage: return "Paint Damage"
        case .crackingConcrete: return "Cracking Concrete"
        }
    }
}

enum DamageSeverity: String, Codable {
    case minor = "minor"
    case moderate = "moderate"
    case severe = "severe"
    case critical = "critical"

    var displayName: String {
        rawValue.capitalized
    }
}

enum MaterialType: String, Codable, CaseIterable {
    // Roofing Materials
    case asphaltShingles = "asphalt_shingles"
    case metalRoofing = "metal_roofing"
    case tileRoofing = "tile_roofing"
    case plywood = "plywood"
    case osb = "osb"
    case underlayment = "underlayment"
    case flashingMetal = "flashing_metal"

    // HVAC Materials
    case hvacUnit = "hvac_unit"
    case ductwork = "ductwork"
    case airHandler = "air_handler"
    case condenser = "condenser"

    // Solar
    case solarPanel = "solar_panel"
    case solarInverter = "solar_inverter"

    // Landscaping
    case fencing = "fencing"
    case pavers = "pavers"
    case retainingWall = "retaining_wall"

    // Loose Materials
    case gravel = "gravel"
    case mulch = "mulch"
    case soil = "soil"
    case sand = "sand"

    // General Construction
    case lumber = "lumber"
    case concrete = "concrete"
    case bricks = "bricks"
    case siding = "siding"

    var displayName: String {
        switch self {
        case .asphaltShingles: return "Asphalt Shingles"
        case .metalRoofing: return "Metal Roofing"
        case .tileRoofing: return "Tile Roofing"
        case .plywood: return "Plywood"
        case .osb: return "OSB"
        case .underlayment: return "Underlayment"
        case .flashingMetal: return "Flashing Metal"
        case .hvacUnit: return "HVAC Unit"
        case .ductwork: return "Ductwork"
        case .airHandler: return "Air Handler"
        case .condenser: return "Condenser"
        case .solarPanel: return "Solar Panel"
        case .solarInverter: return "Solar Inverter"
        case .fencing: return "Fencing"
        case .pavers: return "Pavers"
        case .retainingWall: return "Retaining Wall"
        case .gravel: return "Gravel"
        case .mulch: return "Mulch"
        case .soil: return "Soil"
        case .sand: return "Sand"
        case .lumber: return "Lumber"
        case .concrete: return "Concrete"
        case .bricks: return "Bricks"
        case .siding: return "Siding"
        }
    }

    var isLooseMaterial: Bool {
        switch self {
        case .gravel, .mulch, .soil, .sand:
            return true
        default:
            return false
        }
    }
}

enum AIDetectionIndustryType: String, Codable {
    case roofing = "roofing"
    case hvac = "hvac"
    case landscaping = "landscaping"
    case solar = "solar"
    case construction = "construction"
    case general = "general"
}

// MARK: - Detection Results

struct DetectionBoundingBox: Codable {
    let x: CGFloat
    let y: CGFloat
    let width: CGFloat
    let height: CGFloat

    var rect: CGRect {
        CGRect(x: x, y: y, width: width, height: height)
    }

    init(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    init(rect: CGRect) {
        self.x = rect.origin.x
        self.y = rect.origin.y
        self.width = rect.width
        self.height = rect.height
    }
}

struct SegmentationMask: Codable {
    let points: [[CGFloat]]
    let confidence: Double

    var cgPoints: [CGPoint] {
        points.map { CGPoint(x: $0[0], y: $0[1]) }
    }
}

struct DamageDetection: Codable, Identifiable {
    let id: UUID
    let damageType: DamageType
    let severity: DamageSeverity
    let confidence: Double
    let boundingBox: DetectionBoundingBox
    let segmentationMask: SegmentationMask?
    let description: String
    let detectedAt: Date
    let industry: AIDetectionIndustryType

    init(
        id: UUID = UUID(),
        damageType: DamageType,
        severity: DamageSeverity,
        confidence: Double,
        boundingBox: DetectionBoundingBox,
        segmentationMask: SegmentationMask? = nil,
        description: String,
        detectedAt: Date = Date(),
        industry: AIDetectionIndustryType
    ) {
        self.id = id
        self.damageType = damageType
        self.severity = severity
        self.confidence = confidence
        self.boundingBox = boundingBox
        self.segmentationMask = segmentationMask
        self.description = description
        self.detectedAt = detectedAt
        self.industry = industry
    }
}

struct MaterialDetection: Codable, Identifiable {
    let id: UUID
    let materialType: MaterialType
    let brand: String?
    let quantity: Int
    let confidence: Double
    let boundingBoxes: [DetectionBoundingBox]
    let detectedAt: Date
    let estimatedQuantity: QuantityEstimate?

    init(
        id: UUID = UUID(),
        materialType: MaterialType,
        brand: String? = nil,
        quantity: Int,
        confidence: Double,
        boundingBoxes: [DetectionBoundingBox],
        detectedAt: Date = Date(),
        estimatedQuantity: QuantityEstimate? = nil
    ) {
        self.id = id
        self.materialType = materialType
        self.brand = brand
        self.quantity = quantity
        self.confidence = confidence
        self.boundingBoxes = boundingBoxes
        self.detectedAt = detectedAt
        self.estimatedQuantity = estimatedQuantity
    }
}

struct QuantityEstimate: Codable {
    let estimatedCount: Int
    let unit: String
    let confidence: Double
    let variance: Double
}

struct VolumeEstimate: Codable, Identifiable {
    let id: UUID
    let materialType: MaterialType
    let cubicYards: Double
    let cubicFeet: Double
    let confidence: Double
    let boundingBox: DetectionBoundingBox
    let referenceObject: String?
    let scaleEstimate: Double?
    let detectedAt: Date

    init(
        id: UUID = UUID(),
        materialType: MaterialType,
        cubicYards: Double,
        cubicFeet: Double,
        confidence: Double,
        boundingBox: DetectionBoundingBox,
        referenceObject: String? = nil,
        scaleEstimate: Double? = nil,
        detectedAt: Date = Date()
    ) {
        self.id = id
        self.materialType = materialType
        self.cubicYards = cubicYards
        self.cubicFeet = cubicFeet
        self.confidence = confidence
        self.boundingBox = boundingBox
        self.referenceObject = referenceObject
        self.scaleEstimate = scaleEstimate
        self.detectedAt = detectedAt
    }
}

// MARK: - Detection Metadata

struct DetectionMetadata: Codable {
    let imageId: UUID
    let processedAt: Date
    let processingTimeMs: Int
    let modelVersion: String
    let apiProvider: String
    let tags: [String]
    let customFields: [String: String]

    init(
        imageId: UUID,
        processedAt: Date = Date(),
        processingTimeMs: Int,
        modelVersion: String,
        apiProvider: String,
        tags: [String] = [],
        customFields: [String: String] = [:]
    ) {
        self.imageId = imageId
        self.processedAt = processedAt
        self.processingTimeMs = processingTimeMs
        self.modelVersion = modelVersion
        self.apiProvider = apiProvider
        self.tags = tags
        self.customFields = customFields
    }
}

// MARK: - Comprehensive Detection Result

struct DetectionResult: Codable {
    let imageId: UUID
    let damages: [DamageDetection]
    let materials: [MaterialDetection]
    let volumes: [VolumeEstimate]
    let metadata: DetectionMetadata
    let overallConfidence: Double
    let tags: [String]
    let deliveryAlert: DeliveryAlert?

    init(
        imageId: UUID,
        damages: [DamageDetection] = [],
        materials: [MaterialDetection] = [],
        volumes: [VolumeEstimate] = [],
        metadata: DetectionMetadata,
        overallConfidence: Double,
        tags: [String] = [],
        deliveryAlert: DeliveryAlert? = nil
    ) {
        self.imageId = imageId
        self.damages = damages
        self.materials = materials
        self.volumes = volumes
        self.metadata = metadata
        self.overallConfidence = overallConfidence
        self.tags = tags
        self.deliveryAlert = deliveryAlert
    }
}

struct DeliveryAlert: Codable {
    let alertType: AlertType
    let message: String
    let expectedQuantity: Int?
    let detectedQuantity: Int
    let materialType: MaterialType

    enum AlertType: String, Codable {
        case shortfall = "shortfall"
        case match = "match"
        case excess = "excess"
    }
}

// MARK: - Batch Processing

struct BatchDetectionRequest: Codable {
    let images: [UUID]
    let priority: ProcessingPriority
    let industryContext: AIDetectionIndustryType?

    enum ProcessingPriority: String, Codable {
        case low = "low"
        case normal = "normal"
        case high = "high"
        case realtime = "realtime"
    }
}

struct BatchDetectionResult: Codable {
    let requestId: UUID
    let results: [DetectionResult]
    let totalProcessingTimeMs: Int
    let successCount: Int
    let failureCount: Int
    let errors: [DetectionError]
}

struct DetectionError: Codable, Error {
    let imageId: UUID
    let errorCode: String
    let message: String
    let timestamp: Date
}
