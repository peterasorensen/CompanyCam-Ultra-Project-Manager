//
//  IndustryTemplate.swift
//  CompanyCamProjectManagement
//
//  Core models for industry-specific templates and workflows
//

import Foundation

// MARK: - Industry Type
enum IndustryType: String, Codable, CaseIterable {
    case roofing = "Roofing"
    case restoration = "Restoration"
    case hvac = "HVAC"
    case solar = "Solar"
    case landscaping = "Landscaping"
    case generalContracting = "General Contracting"
    case distribution = "Distribution"
    case electrical = "Electrical"
    case exteriors = "Exteriors"
    case fencing = "Fencing"
    case flooring = "Flooring"
    case painting = "Painting"
    case plumbing = "Plumbing"
    case poolBuilding = "Pool Building"
    case propertyManagement = "Property Management"
    case security = "Security"
    case signInstallation = "Sign Installation"
    case stone = "Stone"
    case windowsAndDoors = "Windows & Doors"
}

// MARK: - Measurement Standard
enum MeasurementStandard: String, Codable {
    case squareFeet = "Square Feet"
    case linearFeet = "Linear Feet"
    case cubicYards = "Cubic Yards"
    case units = "Units"
    case gallons = "Gallons"
    case pounds = "Pounds"
    case tons = "Tons"
    case bundles = "Bundles"
    case sheets = "Sheets"
    case rolls = "Rolls"
    case pieces = "Pieces"
    case kilowattHours = "Kilowatt Hours"
    case btus = "BTUs"
    case amperes = "Amperes"
    case voltage = "Voltage"
}

// MARK: - Damage/Issue Type
struct IndustryDamageType: Codable, Identifiable {
    let id: UUID
    let name: String
    let severity: SeverityLevel
    let category: String
    let description: String
    let aiDetectable: Bool

    init(id: UUID = UUID(), name: String, severity: SeverityLevel, category: String, description: String, aiDetectable: Bool = false) {
        self.id = id
        self.name = name
        self.severity = severity
        self.category = category
        self.description = description
        self.aiDetectable = aiDetectable
    }
}

enum SeverityLevel: String, Codable {
    case critical = "Critical"
    case high = "High"
    case medium = "Medium"
    case low = "Low"
    case cosmetic = "Cosmetic"
}

// MARK: - AI Detection Category
struct AIDetectionCategory: Codable, Identifiable {
    let id: UUID
    let name: String
    let modelType: AIModelType
    let confidence: Double
    let tags: [String]
    let autoTag: Bool

    init(id: UUID = UUID(), name: String, modelType: AIModelType, confidence: Double = 0.85, tags: [String], autoTag: Bool = true) {
        self.id = id
        self.name = name
        self.modelType = modelType
        self.confidence = confidence
        self.tags = tags
        self.autoTag = autoTag
    }
}

enum AIModelType: String, Codable {
    case objectDetection = "Object Detection"
    case damageIdentification = "Damage Identification"
    case materialCount = "Material Count"
    case measurementEstimation = "Measurement Estimation"
    case safetyCompliance = "Safety Compliance"
    case qualityAssurance = "Quality Assurance"
}

// MARK: - Material Type
struct IndustryMaterialType: Codable, Identifiable {
    let id: UUID
    let name: String
    let category: String
    let unit: MeasurementStandard
    let brand: String?
    let estimationMethod: EstimationMethod
    let aiDetectable: Bool

    init(id: UUID = UUID(), name: String, category: String, unit: MeasurementStandard, brand: String? = nil, estimationMethod: EstimationMethod, aiDetectable: Bool = false) {
        self.id = id
        self.name = name
        self.category = category
        self.unit = unit
        self.brand = brand
        self.estimationMethod = estimationMethod
        self.aiDetectable = aiDetectable
    }
}

enum EstimationMethod: String, Codable {
    case count = "Count"
    case measurement = "Measurement"
    case volume = "Volume"
    case weight = "Weight"
    case area = "Area"
}

// MARK: - Checklist Item
struct IndustryChecklistItem: Codable, Identifiable {
    let id: UUID
    let title: String
    let description: String
    let category: String
    let required: Bool
    let aiAssisted: Bool
    let estimatedDuration: Int // minutes
    let dependencies: [UUID]
    let photoRequired: Bool
    let videoRequired: Bool

    init(id: UUID = UUID(), title: String, description: String, category: String, required: Bool = true, aiAssisted: Bool = false, estimatedDuration: Int = 15, dependencies: [UUID] = [], photoRequired: Bool = false, videoRequired: Bool = false) {
        self.id = id
        self.title = title
        self.description = description
        self.category = category
        self.required = required
        self.aiAssisted = aiAssisted
        self.estimatedDuration = estimatedDuration
        self.dependencies = dependencies
        self.photoRequired = photoRequired
        self.videoRequired = videoRequired
    }
}

// MARK: - Report Template
struct ReportTemplate: Codable, Identifiable {
    let id: UUID
    let name: String
    let description: String
    let sections: [ReportSection]
    let requiredPhotos: Int
    let includesMeasurements: Bool
    let includesMaterials: Bool
    let includesDamageAssessment: Bool
    let exportFormats: [ExportFormat]

    init(id: UUID = UUID(), name: String, description: String, sections: [ReportSection], requiredPhotos: Int = 5, includesMeasurements: Bool = true, includesMaterials: Bool = true, includesDamageAssessment: Bool = false, exportFormats: [ExportFormat] = [.pdf, .json]) {
        self.id = id
        self.name = name
        self.description = description
        self.sections = sections
        self.requiredPhotos = requiredPhotos
        self.includesMeasurements = includesMeasurements
        self.includesMaterials = includesMaterials
        self.includesDamageAssessment = includesDamageAssessment
        self.exportFormats = exportFormats
    }
}

struct ReportSection: Codable, Identifiable {
    let id: UUID
    let title: String
    let content: String
    let order: Int
    let required: Bool

    init(id: UUID = UUID(), title: String, content: String, order: Int, required: Bool = true) {
        self.id = id
        self.title = title
        self.content = content
        self.order = order
        self.required = required
    }
}

enum ExportFormat: String, Codable {
    case pdf = "PDF"
    case json = "JSON"
    case csv = "CSV"
    case excel = "Excel"
}

// MARK: - Industry Template
struct IndustryTemplate: Identifiable {
    let id: UUID
    let industryType: IndustryType
    let name: String
    let description: String
    let checklistItems: [IndustryChecklistItem]
    let aiDetectionCategories: [AIDetectionCategory]
    let materialTypes: [IndustryMaterialType]
    let damageTypes: [IndustryDamageType]
    let reportTemplates: [ReportTemplate]
    let measurementStandards: [MeasurementStandard]
    let version: String
    let createdAt: Date
    let updatedAt: Date

    init(id: UUID = UUID(), industryType: IndustryType, name: String, description: String, checklistItems: [IndustryChecklistItem], aiDetectionCategories: [AIDetectionCategory], materialTypes: [IndustryMaterialType], damageTypes: [IndustryDamageType], reportTemplates: [ReportTemplate], measurementStandards: [MeasurementStandard], version: String = "1.0.0", createdAt: Date = Date(), updatedAt: Date = Date()) {
        self.id = id
        self.industryType = industryType
        self.name = name
        self.description = description
        self.checklistItems = checklistItems
        self.aiDetectionCategories = aiDetectionCategories
        self.materialTypes = materialTypes
        self.damageTypes = damageTypes
        self.reportTemplates = reportTemplates
        self.measurementStandards = measurementStandards
        self.version = version
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

// MARK: - Workflow
struct IndustryWorkflowData: Identifiable {
    let id: UUID
    let industryType: IndustryType
    let name: String
    let description: String
    let phases: [WorkflowPhase]
    let estimatedDuration: Int // in days
    let requiresApproval: Bool

    init(id: UUID = UUID(), industryType: IndustryType, name: String, description: String, phases: [WorkflowPhase], estimatedDuration: Int, requiresApproval: Bool = false) {
        self.id = id
        self.industryType = industryType
        self.name = name
        self.description = description
        self.phases = phases
        self.estimatedDuration = estimatedDuration
        self.requiresApproval = requiresApproval
    }
}

struct WorkflowPhase: Identifiable {
    let id: UUID
    let name: String
    let description: String
    let order: Int
    let checklistItems: [IndustryChecklistItem]
    let requiredApprovals: [String]
    let estimatedDuration: Int // in days

    init(id: UUID = UUID(), name: String, description: String, order: Int, checklistItems: [IndustryChecklistItem], requiredApprovals: [String] = [], estimatedDuration: Int) {
        self.id = id
        self.name = name
        self.description = description
        self.order = order
        self.checklistItems = checklistItems
        self.requiredApprovals = requiredApprovals
        self.estimatedDuration = estimatedDuration
    }
}
