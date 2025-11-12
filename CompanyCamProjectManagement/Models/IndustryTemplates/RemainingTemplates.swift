//
//  RemainingTemplates.swift
//  CompanyCamProjectManagement
//
//  Templates for Distribution, Exteriors, Fencing, Flooring, Painting, Plumbing, Pool Building,
//  Property Management, Security, Sign Installation, Stone, and Windows & Doors
//

import Foundation

// MARK: - Distribution
struct DistributionTemplateGenerator {
    static func generate() -> IndustryTemplate {
        let checklistItems = [
            IndustryChecklistItem(title: "Load Verification", description: "Verify items match delivery manifest", category: "Verification", required: true, aiAssisted: true, estimatedDuration: 30, photoRequired: true),
            IndustryChecklistItem(title: "Damage Inspection", description: "Check all items for shipping damage", category: "Quality Control", required: true, aiAssisted: true, estimatedDuration: 20, photoRequired: true),
            IndustryChecklistItem(title: "Quantity Count", description: "Count all delivered items", category: "Inventory", required: true, aiAssisted: true, estimatedDuration: 25, photoRequired: true),
            IndustryChecklistItem(title: "Signature Collection", description: "Obtain delivery signature", category: "Documentation", required: true, estimatedDuration: 5, photoRequired: true),
            IndustryChecklistItem(title: "Vehicle Inspection", description: "Inspect delivery vehicle condition", category: "Logistics", required: true, estimatedDuration: 15, photoRequired: true)
        ]

        let aiDetectionCategories = [
            AIDetectionCategory(name: "Package Counter", modelType: .materialCount, confidence: 0.92, tags: ["box", "package", "pallet"], autoTag: true),
            AIDetectionCategory(name: "Damage Detection", modelType: .damageIdentification, confidence: 0.85, tags: ["damage", "broken", "defect"], autoTag: true)
        ]

        let pallets = IndustryMaterialType(
            name: "Pallets",
            category: "Packaging",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let boxes = IndustryMaterialType(
            name: "Boxes",
            category: "Packaging",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let materialTypes = [pallets, boxes]

        let shippingDamage = IndustryDamageType(
            name: "Shipping Damage",
            severity: SeverityLevel.medium,
            category: "Physical",
            description: "Damage during transportation",
            aiDetectable: true
        )

        let missingItems = IndustryDamageType(
            name: "Missing Items",
            severity: SeverityLevel.high,
            category: "Inventory",
            description: "Items missing from delivery",
            aiDetectable: false
        )

        let damageTypes = [shippingDamage, missingItems]

        return IndustryTemplate(industryType: .distribution, name: "Distribution & Delivery", description: "Delivery verification and inventory tracking", checklistItems: checklistItems, aiDetectionCategories: aiDetectionCategories, materialTypes: materialTypes, damageTypes: damageTypes, reportTemplates: [ReportTemplate(name: "Delivery Report", description: "Proof of delivery documentation", sections: [ReportSection(title: "Delivery Details", content: "Items and quantities delivered", order: 1, required: true)], requiredPhotos: 5, includesMeasurements: false, includesMaterials: true, includesDamageAssessment: true, exportFormats: [.pdf, .json])], measurementStandards: [MeasurementStandard.units, MeasurementStandard.pounds])
    }
}

// MARK: - Exteriors
struct ExteriorsTemplateGenerator {
    static func generate() -> IndustryTemplate {
        let checklistItems = [
            IndustryChecklistItem(title: "Siding Inspection", description: "Assess siding condition and damage", category: "Inspection", required: true, aiAssisted: true, estimatedDuration: 60, photoRequired: true),
            IndustryChecklistItem(title: "Paint Condition Assessment", description: "Document paint condition and peeling", category: "Inspection", required: true, aiAssisted: true, estimatedDuration: 45, photoRequired: true),
            IndustryChecklistItem(title: "Trim & Fascia Check", description: "Inspect trim, fascia, and soffit", category: "Inspection", required: true, estimatedDuration: 30, photoRequired: true),
            IndustryChecklistItem(title: "Moisture Testing", description: "Test for moisture intrusion", category: "Assessment", required: true, estimatedDuration: 40, photoRequired: true),
            IndustryChecklistItem(title: "Measurement Verification", description: "Measure exterior square footage", category: "Measurement", required: true, aiAssisted: true, estimatedDuration: 60, photoRequired: true)
        ]

        let aiDetectionCategories = [
            AIDetectionCategory(name: "Siding Damage Detection", modelType: .damageIdentification, confidence: 0.86, tags: ["siding", "damage", "crack", "hole"], autoTag: true),
            AIDetectionCategory(name: "Paint Condition Analysis", modelType: .qualityAssurance, confidence: 0.83, tags: ["paint", "peeling", "fading"], autoTag: true),
            AIDetectionCategory(name: "Area Measurement", modelType: .measurementEstimation, confidence: 0.85, tags: ["wall", "area", "measurement"], autoTag: true)
        ]

        let vinylSiding = IndustryMaterialType(
            name: "Vinyl Siding",
            category: "Siding",
            unit: MeasurementStandard.squareFeet,
            estimationMethod: EstimationMethod.area,
            aiDetectable: false
        )

        let fiberCementSiding = IndustryMaterialType(
            name: "Fiber Cement Siding",
            category: "Siding",
            unit: MeasurementStandard.squareFeet,
            estimationMethod: EstimationMethod.area,
            aiDetectable: false
        )

        let exteriorPaint = IndustryMaterialType(
            name: "Exterior Paint",
            category: "Coating",
            unit: MeasurementStandard.gallons,
            estimationMethod: EstimationMethod.volume,
            aiDetectable: false
        )

        let materialTypes = [vinylSiding, fiberCementSiding, exteriorPaint]

        let sidingCrack = IndustryDamageType(
            name: "Siding Crack",
            severity: SeverityLevel.medium,
            category: "Physical",
            description: "Cracked or broken siding",
            aiDetectable: true
        )

        let paintFailure = IndustryDamageType(
            name: "Paint Failure",
            severity: SeverityLevel.low,
            category: "Cosmetic",
            description: "Peeling or fading paint",
            aiDetectable: true
        )

        let waterDamage = IndustryDamageType(
            name: "Water Damage",
            severity: SeverityLevel.high,
            category: "Moisture",
            description: "Water intrusion damage",
            aiDetectable: true
        )

        let damageTypes = [sidingCrack, paintFailure, waterDamage]

        return IndustryTemplate(industryType: .exteriors, name: "Exterior Assessment", description: "Siding assessment and paint condition tracking", checklistItems: checklistItems, aiDetectionCategories: aiDetectionCategories, materialTypes: materialTypes, damageTypes: damageTypes, reportTemplates: [ReportTemplate(name: "Exterior Inspection Report", description: "Complete exterior condition assessment", sections: [ReportSection(title: "Condition Assessment", content: "Exterior condition findings", order: 1, required: true)], requiredPhotos: 15, includesMeasurements: true, includesMaterials: true, includesDamageAssessment: true, exportFormats: [.pdf])], measurementStandards: [MeasurementStandard.squareFeet, MeasurementStandard.gallons])
    }
}

// MARK: - Fencing
struct FencingTemplateGenerator {
    static func generate() -> IndustryTemplate {
        let checklistItems = [
            IndustryChecklistItem(title: "Property Line Verification", description: "Confirm fence placement on property line", category: "Planning", required: true, estimatedDuration: 30, photoRequired: true),
            IndustryChecklistItem(title: "Linear Measurement", description: "Measure total fence length needed", category: "Measurement", required: true, aiAssisted: true, estimatedDuration: 45, photoRequired: true),
            IndustryChecklistItem(title: "Post Count & Spacing", description: "Calculate posts needed and spacing", category: "Planning", required: true, aiAssisted: true, estimatedDuration: 30),
            IndustryChecklistItem(title: "Gate Location Planning", description: "Determine gate placement and size", category: "Design", required: true, estimatedDuration: 20, photoRequired: true),
            IndustryChecklistItem(title: "Post Installation", description: "Install fence posts", category: "Installation", required: true, estimatedDuration: 240, photoRequired: true),
            IndustryChecklistItem(title: "Panel/Rail Installation", description: "Install fence panels or rails", category: "Installation", required: true, estimatedDuration: 300, photoRequired: true)
        ]

        let aiDetectionCategories = [
            AIDetectionCategory(name: "Fence Line Measurement", modelType: .measurementEstimation, confidence: 0.88, tags: ["fence", "line", "length"], autoTag: true),
            AIDetectionCategory(name: "Post Counter", modelType: .materialCount, confidence: 0.90, tags: ["post", "count"], autoTag: true)
        ]

        let fencePosts = IndustryMaterialType(
            name: "Fence Posts",
            category: "Structure",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let fencePanels = IndustryMaterialType(
            name: "Fence Panels",
            category: "Infill",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let chainLinkFencing = IndustryMaterialType(
            name: "Chain Link Fencing",
            category: "Infill",
            unit: MeasurementStandard.linearFeet,
            estimationMethod: EstimationMethod.measurement,
            aiDetectable: false
        )

        let gates = IndustryMaterialType(
            name: "Gates",
            category: "Access",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let materialTypes = [fencePosts, fencePanels, chainLinkFencing, gates]

        let leaningPost = IndustryDamageType(
            name: "Leaning Post",
            severity: SeverityLevel.medium,
            category: "Structural",
            description: "Post no longer vertical",
            aiDetectable: true
        )

        let damagedPanel = IndustryDamageType(
            name: "Damaged Panel",
            severity: SeverityLevel.medium,
            category: "Physical",
            description: "Broken or damaged fence panel",
            aiDetectable: true
        )

        let damageTypes = [leaningPost, damagedPanel]

        return IndustryTemplate(industryType: .fencing, name: "Fencing Installation", description: "Linear measurement, post counting, and material estimation", checklistItems: checklistItems, aiDetectionCategories: aiDetectionCategories, materialTypes: materialTypes, damageTypes: damageTypes, reportTemplates: [ReportTemplate(name: "Fence Installation Report", description: "Fence installation documentation", sections: [ReportSection(title: "Installation Details", content: "Fence specifications and photos", order: 1, required: true)], requiredPhotos: 10, includesMeasurements: true, includesMaterials: true, includesDamageAssessment: false, exportFormats: [.pdf])], measurementStandards: [MeasurementStandard.linearFeet, MeasurementStandard.units])
    }
}

// MARK: - Flooring
struct FlooringTemplateGenerator {
    static func generate() -> IndustryTemplate {
        let checklistItems = [
            IndustryChecklistItem(title: "Room Measurements", description: "Measure all room dimensions", category: "Measurement", required: true, aiAssisted: true, estimatedDuration: 60, photoRequired: true),
            IndustryChecklistItem(title: "Subfloor Inspection", description: "Inspect subfloor condition", category: "Assessment", required: true, aiAssisted: true, estimatedDuration: 30, photoRequired: true),
            IndustryChecklistItem(title: "Material Selection", description: "Select flooring material and pattern", category: "Design", required: true, estimatedDuration: 45, photoRequired: true),
            IndustryChecklistItem(title: "Material Delivery Verification", description: "Verify flooring materials delivered", category: "Logistics", required: true, aiAssisted: true, estimatedDuration: 20, photoRequired: true),
            IndustryChecklistItem(title: "Installation Progress", description: "Document installation progress", category: "Installation", required: true, estimatedDuration: 480, photoRequired: true, videoRequired: true)
        ]

        let aiDetectionCategories = [
            AIDetectionCategory(name: "Floor Area Calculator", modelType: .measurementEstimation, confidence: 0.89, tags: ["floor", "area", "square feet"], autoTag: true),
            AIDetectionCategory(name: "Material Counter", modelType: .materialCount, confidence: 0.87, tags: ["box", "material", "flooring"], autoTag: true),
            AIDetectionCategory(name: "Subfloor Damage Detection", modelType: .damageIdentification, confidence: 0.82, tags: ["damage", "rot", "water"], autoTag: true)
        ]

        let hardwoodFlooring = IndustryMaterialType(
            name: "Hardwood Flooring",
            category: "Flooring",
            unit: MeasurementStandard.squareFeet,
            estimationMethod: EstimationMethod.area,
            aiDetectable: false
        )

        let laminateFlooring = IndustryMaterialType(
            name: "Laminate Flooring",
            category: "Flooring",
            unit: MeasurementStandard.squareFeet,
            estimationMethod: EstimationMethod.area,
            aiDetectable: false
        )

        let vinylPlank = IndustryMaterialType(
            name: "Vinyl Plank",
            category: "Flooring",
            unit: MeasurementStandard.squareFeet,
            estimationMethod: EstimationMethod.area,
            aiDetectable: false
        )

        let tile = IndustryMaterialType(
            name: "Tile",
            category: "Flooring",
            unit: MeasurementStandard.squareFeet,
            estimationMethod: EstimationMethod.area,
            aiDetectable: false
        )

        let underlayment = IndustryMaterialType(
            name: "Underlayment",
            category: "Substrate",
            unit: MeasurementStandard.squareFeet,
            estimationMethod: EstimationMethod.area,
            aiDetectable: false
        )

        let materialTypes = [hardwoodFlooring, laminateFlooring, vinylPlank, tile, underlayment]

        let subfloorDamage = IndustryDamageType(
            name: "Subfloor Damage",
            severity: SeverityLevel.high,
            category: "Structural",
            description: "Damaged subfloor requiring repair",
            aiDetectable: true
        )

        let waterDamageFlooring = IndustryDamageType(
            name: "Water Damage",
            severity: SeverityLevel.high,
            category: "Moisture",
            description: "Water damage to existing floor",
            aiDetectable: true
        )

        let damageTypes = [subfloorDamage, waterDamageFlooring]

        return IndustryTemplate(industryType: .flooring, name: "Flooring Installation", description: "Square footage calculation and material verification", checklistItems: checklistItems, aiDetectionCategories: aiDetectionCategories, materialTypes: materialTypes, damageTypes: damageTypes, reportTemplates: [ReportTemplate(name: "Flooring Project Report", description: "Flooring installation documentation", sections: [ReportSection(title: "Project Details", content: "Measurements and materials", order: 1, required: true)], requiredPhotos: 12, includesMeasurements: true, includesMaterials: true, includesDamageAssessment: true, exportFormats: [.pdf])], measurementStandards: [MeasurementStandard.squareFeet])
    }
}

// MARK: - Painting
struct PaintingTemplateGenerator {
    static func generate() -> IndustryTemplate {
        let checklistItems = [
            IndustryChecklistItem(title: "Surface Area Calculation", description: "Calculate total paintable surface area", category: "Measurement", required: true, aiAssisted: true, estimatedDuration: 60, photoRequired: true),
            IndustryChecklistItem(title: "Surface Preparation Assessment", description: "Evaluate prep work needed", category: "Assessment", required: true, aiAssisted: true, estimatedDuration: 45, photoRequired: true),
            IndustryChecklistItem(title: "Paint Coverage Estimation", description: "Calculate paint quantity needed", category: "Estimation", required: true, aiAssisted: true, estimatedDuration: 20),
            IndustryChecklistItem(title: "Color Selection", description: "Document color selections by room", category: "Design", required: true, estimatedDuration: 30, photoRequired: true),
            IndustryChecklistItem(title: "Surface Preparation", description: "Prep surfaces for painting", category: "Preparation", required: true, estimatedDuration: 240, photoRequired: true),
            IndustryChecklistItem(title: "Primer Application", description: "Apply primer where needed", category: "Application", required: true, estimatedDuration: 180, photoRequired: true),
            IndustryChecklistItem(title: "Final Coat Application", description: "Apply final paint coats", category: "Application", required: true, estimatedDuration: 240, photoRequired: true)
        ]

        let aiDetectionCategories = [
            AIDetectionCategory(name: "Surface Area Calculator", modelType: .measurementEstimation, confidence: 0.87, tags: ["wall", "ceiling", "area"], autoTag: true),
            AIDetectionCategory(name: "Surface Defect Detection", modelType: .damageIdentification, confidence: 0.84, tags: ["crack", "hole", "damage"], autoTag: true),
            AIDetectionCategory(name: "Coverage Quality Check", modelType: .qualityAssurance, confidence: 0.81, tags: ["coverage", "quality", "finish"], autoTag: true)
        ]

        let interiorPaint = IndustryMaterialType(
            name: "Interior Paint",
            category: "Paint",
            unit: MeasurementStandard.gallons,
            estimationMethod: EstimationMethod.volume,
            aiDetectable: false
        )

        let exteriorPaint = IndustryMaterialType(
            name: "Exterior Paint",
            category: "Paint",
            unit: MeasurementStandard.gallons,
            estimationMethod: EstimationMethod.volume,
            aiDetectable: false
        )

        let primer = IndustryMaterialType(
            name: "Primer",
            category: "Paint",
            unit: MeasurementStandard.gallons,
            estimationMethod: EstimationMethod.volume,
            aiDetectable: false
        )

        let materialTypes = [interiorPaint, exteriorPaint, primer]

        let wallCracks = IndustryDamageType(
            name: "Wall Cracks",
            severity: SeverityLevel.medium,
            category: "Surface",
            description: "Cracks requiring repair before painting",
            aiDetectable: true
        )

        let waterStains = IndustryDamageType(
            name: "Water Stains",
            severity: SeverityLevel.medium,
            category: "Moisture",
            description: "Water stains on surfaces",
            aiDetectable: true
        )

        let damageTypes = [wallCracks, waterStains]

        return IndustryTemplate(industryType: .painting, name: "Painting Projects", description: "Surface area calculation and coverage estimation", checklistItems: checklistItems, aiDetectionCategories: aiDetectionCategories, materialTypes: materialTypes, damageTypes: damageTypes, reportTemplates: [ReportTemplate(name: "Painting Project Report", description: "Paint project documentation", sections: [ReportSection(title: "Project Summary", content: "Areas, colors, and materials", order: 1, required: true)], requiredPhotos: 15, includesMeasurements: true, includesMaterials: true, includesDamageAssessment: true, exportFormats: [.pdf])], measurementStandards: [MeasurementStandard.squareFeet, MeasurementStandard.gallons])
    }
}

// MARK: - Plumbing
struct PlumbingTemplateGenerator {
    static func generate() -> IndustryTemplate {
        let checklistItems = [
            IndustryChecklistItem(title: "Fixture Inspection", description: "Inspect all plumbing fixtures", category: "Inspection", required: true, aiAssisted: true, estimatedDuration: 60, photoRequired: true),
            IndustryChecklistItem(title: "Leak Detection", description: "Check for visible and hidden leaks", category: "Inspection", required: true, aiAssisted: true, estimatedDuration: 45, photoRequired: true),
            IndustryChecklistItem(title: "Water Pressure Testing", description: "Test water pressure throughout system", category: "Testing", required: true, estimatedDuration: 30, photoRequired: true),
            IndustryChecklistItem(title: "Drain Inspection", description: "Inspect all drains and traps", category: "Inspection", required: true, estimatedDuration: 40, photoRequired: true),
            IndustryChecklistItem(title: "Water Heater Inspection", description: "Inspect water heater condition and settings", category: "Equipment", required: true, estimatedDuration: 30, photoRequired: true),
            IndustryChecklistItem(title: "Pipe Material Assessment", description: "Document pipe materials and condition", category: "Assessment", required: true, estimatedDuration: 45, photoRequired: true)
        ]

        let aiDetectionCategories = [
            AIDetectionCategory(name: "Leak Detection", modelType: .damageIdentification, confidence: 0.83, tags: ["leak", "water", "drip"], autoTag: true),
            AIDetectionCategory(name: "Fixture Identification", modelType: .objectDetection, confidence: 0.90, tags: ["toilet", "sink", "faucet"], autoTag: true),
            AIDetectionCategory(name: "Corrosion Detection", modelType: .damageIdentification, confidence: 0.85, tags: ["rust", "corrosion", "deterioration"], autoTag: true)
        ]

        let copperPipe = IndustryMaterialType(
            name: "Copper Pipe",
            category: "Piping",
            unit: MeasurementStandard.linearFeet,
            estimationMethod: EstimationMethod.measurement,
            aiDetectable: false
        )

        let pexTubing = IndustryMaterialType(
            name: "PEX Tubing",
            category: "Piping",
            unit: MeasurementStandard.linearFeet,
            estimationMethod: EstimationMethod.measurement,
            aiDetectable: false
        )

        let fixtures = IndustryMaterialType(
            name: "Fixtures",
            category: "Equipment",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let materialTypes = [copperPipe, pexTubing, fixtures]

        let activeLeak = IndustryDamageType(
            name: "Active Leak",
            severity: SeverityLevel.critical,
            category: "Water Damage",
            description: "Active water leak requiring immediate attention",
            aiDetectable: true
        )

        let pipeCorrosion = IndustryDamageType(
            name: "Pipe Corrosion",
            severity: SeverityLevel.high,
            category: "Deterioration",
            description: "Corroded pipes needing replacement",
            aiDetectable: true
        )

        let cloggedDrain = IndustryDamageType(
            name: "Clogged Drain",
            severity: SeverityLevel.medium,
            category: "Blockage",
            description: "Drain requiring clearing",
            aiDetectable: false
        )

        let damageTypes = [activeLeak, pipeCorrosion, cloggedDrain]

        return IndustryTemplate(industryType: .plumbing, name: "Plumbing Inspection", description: "Fixture inspection and leak detection", checklistItems: checklistItems, aiDetectionCategories: aiDetectionCategories, materialTypes: materialTypes, damageTypes: damageTypes, reportTemplates: [ReportTemplate(name: "Plumbing Inspection Report", description: "Comprehensive plumbing system assessment", sections: [ReportSection(title: "System Overview", content: "Plumbing system findings", order: 1, required: true)], requiredPhotos: 15, includesMeasurements: false, includesMaterials: true, includesDamageAssessment: true, exportFormats: [.pdf])], measurementStandards: [MeasurementStandard.linearFeet, MeasurementStandard.units, MeasurementStandard.gallons])
    }
}

// MARK: - Pool Building
struct PoolBuildingTemplateGenerator {
    static func generate() -> IndustryTemplate {
        let checklistItems = [
            IndustryChecklistItem(title: "Site Excavation", description: "Excavate pool site to specifications", category: "Construction", required: true, estimatedDuration: 480, photoRequired: true, videoRequired: true),
            IndustryChecklistItem(title: "Shell Installation", description: "Install pool shell or shotcrete application", category: "Construction", required: true, estimatedDuration: 960, photoRequired: true),
            IndustryChecklistItem(title: "Volume Calculation", description: "Calculate pool water volume", category: "Measurement", required: true, aiAssisted: true, estimatedDuration: 30),
            IndustryChecklistItem(title: "Equipment Installation", description: "Install pump, filter, and heater", category: "Equipment", required: true, estimatedDuration: 240, photoRequired: true),
            IndustryChecklistItem(title: "Plumbing Installation", description: "Complete pool plumbing system", category: "Plumbing", required: true, estimatedDuration: 360, photoRequired: true),
            IndustryChecklistItem(title: "Electrical Installation", description: "Install pool electrical systems", category: "Electrical", required: true, estimatedDuration: 180, photoRequired: true),
            IndustryChecklistItem(title: "Finish Application", description: "Apply pool finish material", category: "Finishing", required: true, estimatedDuration: 480, photoRequired: true),
            IndustryChecklistItem(title: "Equipment Checklist", description: "Verify all equipment installed and operational", category: "Quality Control", required: true, aiAssisted: true, estimatedDuration: 60, photoRequired: true)
        ]

        let aiDetectionCategories = [
            AIDetectionCategory(name: "Pool Dimension Measurement", modelType: .measurementEstimation, confidence: 0.85, tags: ["pool", "dimension", "measurement"], autoTag: true),
            AIDetectionCategory(name: "Equipment Detection", modelType: .objectDetection, confidence: 0.88, tags: ["pump", "filter", "heater"], autoTag: true)
        ]

        let poolShell = IndustryMaterialType(
            name: "Pool Shell",
            category: "Structure",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: false
        )

        let poolPump = IndustryMaterialType(
            name: "Pool Pump",
            category: "Equipment",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let poolFilter = IndustryMaterialType(
            name: "Pool Filter",
            category: "Equipment",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let pvcPiping = IndustryMaterialType(
            name: "PVC Piping",
            category: "Plumbing",
            unit: MeasurementStandard.linearFeet,
            estimationMethod: EstimationMethod.measurement,
            aiDetectable: false
        )

        let materialTypes = [poolShell, poolPump, poolFilter, pvcPiping]

        let shellCrack = IndustryDamageType(
            name: "Shell Crack",
            severity: SeverityLevel.critical,
            category: "Structural",
            description: "Crack in pool shell",
            aiDetectable: true
        )

        let equipmentFailure = IndustryDamageType(
            name: "Equipment Failure",
            severity: SeverityLevel.high,
            category: "Mechanical",
            description: "Pool equipment not functioning",
            aiDetectable: false
        )

        let damageTypes = [shellCrack, equipmentFailure]

        return IndustryTemplate(industryType: .poolBuilding, name: "Pool Construction", description: "Volume calculation and equipment checklist", checklistItems: checklistItems, aiDetectionCategories: aiDetectionCategories, materialTypes: materialTypes, damageTypes: damageTypes, reportTemplates: [ReportTemplate(name: "Pool Installation Report", description: "Pool construction documentation", sections: [ReportSection(title: "Construction Progress", content: "Build phases and completion", order: 1, required: true)], requiredPhotos: 30, includesMeasurements: true, includesMaterials: true, includesDamageAssessment: false, exportFormats: [.pdf])], measurementStandards: [MeasurementStandard.gallons, MeasurementStandard.units, MeasurementStandard.squareFeet])
    }
}

// MARK: - Property Management
struct PropertyManagementTemplateGenerator {
    static func generate() -> IndustryTemplate {
        let checklistItems = [
            IndustryChecklistItem(title: "Unit Inspection", description: "Complete inspection of rental unit", category: "Inspection", required: true, aiAssisted: true, estimatedDuration: 60, photoRequired: true, videoRequired: true),
            IndustryChecklistItem(title: "Move-In/Move-Out Documentation", description: "Document unit condition for tenant transitions", category: "Documentation", required: true, aiAssisted: true, estimatedDuration: 90, photoRequired: true),
            IndustryChecklistItem(title: "Maintenance Issue Documentation", description: "Document maintenance requests and issues", category: "Maintenance", required: true, aiAssisted: true, estimatedDuration: 30, photoRequired: true),
            IndustryChecklistItem(title: "Common Area Inspection", description: "Inspect shared spaces and amenities", category: "Inspection", required: true, estimatedDuration: 45, photoRequired: true),
            IndustryChecklistItem(title: "Safety Compliance Check", description: "Verify smoke detectors, CO detectors, fire equipment", category: "Safety", required: true, estimatedDuration: 30, photoRequired: true),
            IndustryChecklistItem(title: "Preventive Maintenance Schedule", description: "Schedule routine maintenance tasks", category: "Planning", required: true, estimatedDuration: 45)
        ]

        let aiDetectionCategories = [
            AIDetectionCategory(name: "Damage Detection", modelType: .damageIdentification, confidence: 0.86, tags: ["damage", "wear", "defect"], autoTag: true),
            AIDetectionCategory(name: "Appliance Detection", modelType: .objectDetection, confidence: 0.89, tags: ["appliance", "equipment"], autoTag: true),
            AIDetectionCategory(name: "Safety Equipment Detection", modelType: .safetyCompliance, confidence: 0.87, tags: ["smoke detector", "fire extinguisher"], autoTag: true)
        ]

        let paint = IndustryMaterialType(
            name: "Paint",
            category: "Maintenance",
            unit: MeasurementStandard.gallons,
            estimationMethod: EstimationMethod.volume,
            aiDetectable: false
        )

        let flooring = IndustryMaterialType(
            name: "Flooring",
            category: "Maintenance",
            unit: MeasurementStandard.squareFeet,
            estimationMethod: EstimationMethod.area,
            aiDetectable: false
        )

        let appliances = IndustryMaterialType(
            name: "Appliances",
            category: "Equipment",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let materialTypes = [paint, flooring, appliances]

        let tenantDamage = IndustryDamageType(
            name: "Tenant Damage",
            severity: SeverityLevel.medium,
            category: "Physical",
            description: "Damage caused by tenant",
            aiDetectable: true
        )

        let normalWear = IndustryDamageType(
            name: "Normal Wear",
            severity: SeverityLevel.low,
            category: "Wear & Tear",
            description: "Normal aging of property",
            aiDetectable: true
        )

        let safetyHazard = IndustryDamageType(
            name: "Safety Hazard",
            severity: SeverityLevel.critical,
            category: "Safety",
            description: "Safety issue requiring immediate attention",
            aiDetectable: true
        )

        let damageTypes = [tenantDamage, normalWear, safetyHazard]

        return IndustryTemplate(industryType: .propertyManagement, name: "Property Management", description: "Multi-unit inspections and maintenance scheduling", checklistItems: checklistItems, aiDetectionCategories: aiDetectionCategories, materialTypes: materialTypes, damageTypes: damageTypes, reportTemplates: [ReportTemplate(name: "Unit Inspection Report", description: "Comprehensive unit condition report", sections: [ReportSection(title: "Unit Condition", content: "Detailed condition assessment", order: 1, required: true)], requiredPhotos: 20, includesMeasurements: false, includesMaterials: true, includesDamageAssessment: true, exportFormats: [.pdf, .json])], measurementStandards: [MeasurementStandard.squareFeet, MeasurementStandard.units])
    }
}

// MARK: - Security
struct SecurityTemplateGenerator {
    static func generate() -> IndustryTemplate {
        let checklistItems = [
            IndustryChecklistItem(title: "Site Security Assessment", description: "Evaluate security needs and vulnerabilities", category: "Assessment", required: true, estimatedDuration: 90, photoRequired: true),
            IndustryChecklistItem(title: "Camera Placement Planning", description: "Plan optimal camera locations for coverage", category: "Design", required: true, aiAssisted: true, estimatedDuration: 60, photoRequired: true),
            IndustryChecklistItem(title: "Coverage Area Verification", description: "Verify camera field of view", category: "Quality Control", required: true, aiAssisted: true, estimatedDuration: 45, photoRequired: true, videoRequired: true),
            IndustryChecklistItem(title: "Camera Installation", description: "Mount and configure security cameras", category: "Installation", required: true, estimatedDuration: 240, photoRequired: true),
            IndustryChecklistItem(title: "Wiring Installation", description: "Run cables for cameras and equipment", category: "Installation", required: true, estimatedDuration: 180, photoRequired: true),
            IndustryChecklistItem(title: "System Testing", description: "Test all cameras and recording functionality", category: "Testing", required: true, estimatedDuration: 60, photoRequired: true)
        ]

        let aiDetectionCategories = [
            AIDetectionCategory(name: "Camera Coverage Analysis", modelType: .measurementEstimation, confidence: 0.84, tags: ["coverage", "field of view", "blind spot"], autoTag: true),
            AIDetectionCategory(name: "Camera Detection", modelType: .objectDetection, confidence: 0.92, tags: ["camera", "security", "surveillance"], autoTag: true)
        ]

        let securityCameras = IndustryMaterialType(
            name: "Security Cameras",
            category: "Equipment",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let dvrNvr = IndustryMaterialType(
            name: "DVR/NVR",
            category: "Equipment",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let cabling = IndustryMaterialType(
            name: "Cabling",
            category: "Installation",
            unit: MeasurementStandard.linearFeet,
            estimationMethod: EstimationMethod.measurement,
            aiDetectable: false
        )

        let materialTypes = [securityCameras, dvrNvr, cabling]

        let coverageGap = IndustryDamageType(
            name: "Coverage Gap",
            severity: SeverityLevel.medium,
            category: "Security",
            description: "Area not covered by cameras",
            aiDetectable: true
        )

        let cameraMalfunction = IndustryDamageType(
            name: "Camera Malfunction",
            severity: SeverityLevel.high,
            category: "Equipment",
            description: "Camera not functioning properly",
            aiDetectable: false
        )

        let damageTypes = [coverageGap, cameraMalfunction]

        return IndustryTemplate(industryType: .security, name: "Security Installation", description: "System installation and camera placement", checklistItems: checklistItems, aiDetectionCategories: aiDetectionCategories, materialTypes: materialTypes, damageTypes: damageTypes, reportTemplates: [ReportTemplate(name: "Security System Report", description: "Security installation documentation", sections: [ReportSection(title: "System Design", content: "Camera placement and coverage", order: 1, required: true)], requiredPhotos: 15, includesMeasurements: false, includesMaterials: true, includesDamageAssessment: false, exportFormats: [.pdf])], measurementStandards: [MeasurementStandard.units, MeasurementStandard.linearFeet])
    }
}

// MARK: - Sign Installation
struct SignInstallationTemplateGenerator {
    static func generate() -> IndustryTemplate {
        let checklistItems = [
            IndustryChecklistItem(title: "Site Survey", description: "Assess installation location and requirements", category: "Planning", required: true, estimatedDuration: 45, photoRequired: true),
            IndustryChecklistItem(title: "Permit Verification", description: "Verify all required permits obtained", category: "Compliance", required: true, estimatedDuration: 15, photoRequired: true),
            IndustryChecklistItem(title: "Visibility Assessment", description: "Verify sign will be visible from required distances", category: "Quality Control", required: true, aiAssisted: true, estimatedDuration: 30, photoRequired: true),
            IndustryChecklistItem(title: "Mounting Surface Preparation", description: "Prepare mounting surface for installation", category: "Preparation", required: true, estimatedDuration: 60, photoRequired: true),
            IndustryChecklistItem(title: "Sign Mounting", description: "Mount sign to structure or post", category: "Installation", required: true, estimatedDuration: 120, photoRequired: true),
            IndustryChecklistItem(title: "Electrical Connection", description: "Connect illuminated signs to power", category: "Electrical", required: false, estimatedDuration: 90, photoRequired: true),
            IndustryChecklistItem(title: "Final Verification", description: "Verify proper mounting, level, and visibility", category: "Quality Control", required: true, estimatedDuration: 30, photoRequired: true, videoRequired: true)
        ]

        let aiDetectionCategories = [
            AIDetectionCategory(name: "Sign Detection", modelType: .objectDetection, confidence: 0.91, tags: ["sign", "signage"], autoTag: true),
            AIDetectionCategory(name: "Visibility Analysis", modelType: .qualityAssurance, confidence: 0.82, tags: ["visibility", "obstruction"], autoTag: true)
        ]

        let signPanel = IndustryMaterialType(
            name: "Sign Panel",
            category: "Signage",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let signPost = IndustryMaterialType(
            name: "Sign Post",
            category: "Support",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let mountingHardware = IndustryMaterialType(
            name: "Mounting Hardware",
            category: "Hardware",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: false
        )

        let materialTypes = [signPanel, signPost, mountingHardware]

        let visibilityObstruction = IndustryDamageType(
            name: "Visibility Obstruction",
            severity: SeverityLevel.medium,
            category: "Compliance",
            description: "Sign visibility blocked by obstruction",
            aiDetectable: true
        )

        let improperMounting = IndustryDamageType(
            name: "Improper Mounting",
            severity: SeverityLevel.high,
            category: "Safety",
            description: "Sign not properly secured",
            aiDetectable: true
        )

        let damageTypes = [visibilityObstruction, improperMounting]

        return IndustryTemplate(industryType: .signInstallation, name: "Sign Installation", description: "Mounting verification and visibility assessment", checklistItems: checklistItems, aiDetectionCategories: aiDetectionCategories, materialTypes: materialTypes, damageTypes: damageTypes, reportTemplates: [ReportTemplate(name: "Sign Installation Report", description: "Sign installation documentation", sections: [ReportSection(title: "Installation Details", content: "Sign specifications and placement", order: 1, required: true)], requiredPhotos: 10, includesMeasurements: false, includesMaterials: true, includesDamageAssessment: false, exportFormats: [.pdf])], measurementStandards: [MeasurementStandard.units, MeasurementStandard.squareFeet])
    }
}

// MARK: - Stone
struct StoneTemplateGenerator {
    static func generate() -> IndustryTemplate {
        let checklistItems = [
            IndustryChecklistItem(title: "Stone Selection", description: "Document stone type and specifications", category: "Design", required: true, estimatedDuration: 45, photoRequired: true),
            IndustryChecklistItem(title: "Area Measurement", description: "Measure installation area", category: "Measurement", required: true, aiAssisted: true, estimatedDuration: 60, photoRequired: true),
            IndustryChecklistItem(title: "Stone Count", description: "Count stones needed for project", category: "Material Planning", required: true, aiAssisted: true, estimatedDuration: 30, photoRequired: true),
            IndustryChecklistItem(title: "Mortar Estimation", description: "Calculate mortar quantity needed", category: "Material Planning", required: true, estimatedDuration: 20),
            IndustryChecklistItem(title: "Base Preparation", description: "Prepare surface for stone installation", category: "Preparation", required: true, estimatedDuration: 180, photoRequired: true),
            IndustryChecklistItem(title: "Stone Installation", description: "Install stone veneer or pavers", category: "Installation", required: true, estimatedDuration: 480, photoRequired: true, videoRequired: true)
        ]

        let aiDetectionCategories = [
            AIDetectionCategory(name: "Stone Counter", modelType: .materialCount, confidence: 0.86, tags: ["stone", "count", "material"], autoTag: true),
            AIDetectionCategory(name: "Coverage Area Measurement", modelType: .measurementEstimation, confidence: 0.85, tags: ["area", "coverage", "measurement"], autoTag: true)
        ]

        let naturalStone = IndustryMaterialType(
            name: "Natural Stone",
            category: "Stone",
            unit: MeasurementStandard.squareFeet,
            estimationMethod: EstimationMethod.area,
            aiDetectable: false
        )

        let stoneVeneer = IndustryMaterialType(
            name: "Stone Veneer",
            category: "Stone",
            unit: MeasurementStandard.squareFeet,
            estimationMethod: EstimationMethod.area,
            aiDetectable: false
        )

        let mortar = IndustryMaterialType(
            name: "Mortar",
            category: "Adhesive",
            unit: MeasurementStandard.pounds,
            estimationMethod: EstimationMethod.weight,
            aiDetectable: false
        )

        let grout = IndustryMaterialType(
            name: "Grout",
            category: "Finishing",
            unit: MeasurementStandard.pounds,
            estimationMethod: EstimationMethod.weight,
            aiDetectable: false
        )

        let materialTypes = [naturalStone, stoneVeneer, mortar, grout]

        let crackedStone = IndustryDamageType(
            name: "Cracked Stone",
            severity: SeverityLevel.medium,
            category: "Physical",
            description: "Stone pieces with cracks",
            aiDetectable: true
        )

        let poorAdhesion = IndustryDamageType(
            name: "Poor Adhesion",
            severity: SeverityLevel.high,
            category: "Installation",
            description: "Stone not properly adhered",
            aiDetectable: false
        )

        let damageTypes = [crackedStone, poorAdhesion]

        return IndustryTemplate(industryType: .stone, name: "Stone Installation", description: "Material counting and mortar estimation", checklistItems: checklistItems, aiDetectionCategories: aiDetectionCategories, materialTypes: materialTypes, damageTypes: damageTypes, reportTemplates: [ReportTemplate(name: "Stone Installation Report", description: "Stone project documentation", sections: [ReportSection(title: "Project Details", content: "Stone type and installation", order: 1, required: true)], requiredPhotos: 15, includesMeasurements: true, includesMaterials: true, includesDamageAssessment: false, exportFormats: [.pdf])], measurementStandards: [MeasurementStandard.squareFeet, MeasurementStandard.pounds])
    }
}

// MARK: - Windows & Doors
struct WindowsAndDoorsTemplateGenerator {
    static func generate() -> IndustryTemplate {
        let checklistItems = [
            IndustryChecklistItem(title: "Unit Count", description: "Count all windows and doors to be installed", category: "Planning", required: true, aiAssisted: true, estimatedDuration: 30, photoRequired: true),
            IndustryChecklistItem(title: "Measurement Verification", description: "Verify rough opening measurements", category: "Measurement", required: true, estimatedDuration: 60, photoRequired: true),
            IndustryChecklistItem(title: "Removal Documentation", description: "Document existing units before removal", category: "Documentation", required: true, estimatedDuration: 45, photoRequired: true),
            IndustryChecklistItem(title: "Installation Preparation", description: "Prepare openings for new units", category: "Preparation", required: true, estimatedDuration: 120, photoRequired: true),
            IndustryChecklistItem(title: "Unit Installation", description: "Install windows and doors", category: "Installation", required: true, estimatedDuration: 360, photoRequired: true),
            IndustryChecklistItem(title: "Seal & Insulation", description: "Apply weatherproofing and insulation", category: "Finishing", required: true, estimatedDuration: 90, photoRequired: true),
            IndustryChecklistItem(title: "Operation Test", description: "Test all units for proper operation", category: "Quality Control", required: true, estimatedDuration: 30, photoRequired: true, videoRequired: true)
        ]

        let aiDetectionCategories = [
            AIDetectionCategory(name: "Window/Door Counter", modelType: .materialCount, confidence: 0.90, tags: ["window", "door", "unit"], autoTag: true),
            AIDetectionCategory(name: "Installation Quality Check", modelType: .qualityAssurance, confidence: 0.84, tags: ["level", "plumb", "installation"], autoTag: true),
            AIDetectionCategory(name: "Damage Detection", modelType: .damageIdentification, confidence: 0.87, tags: ["damage", "crack", "defect"], autoTag: true)
        ]

        let windows = IndustryMaterialType(
            name: "Windows",
            category: "Fenestration",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let doors = IndustryMaterialType(
            name: "Doors",
            category: "Fenestration",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let trim = IndustryMaterialType(
            name: "Trim",
            category: "Finishing",
            unit: MeasurementStandard.linearFeet,
            estimationMethod: EstimationMethod.measurement,
            aiDetectable: false
        )

        let weatherstripping = IndustryMaterialType(
            name: "Weatherstripping",
            category: "Sealing",
            unit: MeasurementStandard.linearFeet,
            estimationMethod: EstimationMethod.measurement,
            aiDetectable: false
        )

        let materialTypes = [windows, doors, trim, weatherstripping]

        let sealFailure = IndustryDamageType(
            name: "Seal Failure",
            severity: SeverityLevel.medium,
            category: "Performance",
            description: "Failed seal causing energy loss",
            aiDetectable: true
        )

        let operationIssue = IndustryDamageType(
            name: "Operation Issue",
            severity: SeverityLevel.medium,
            category: "Mechanical",
            description: "Window or door not operating properly",
            aiDetectable: false
        )

        let installationDefect = IndustryDamageType(
            name: "Installation Defect",
            severity: SeverityLevel.high,
            category: "Installation",
            description: "Improper installation requiring correction",
            aiDetectable: true
        )

        let damageTypes = [sealFailure, operationIssue, installationDefect]

        return IndustryTemplate(industryType: .windowsAndDoors, name: "Windows & Doors Installation", description: "Unit counting and installation verification", checklistItems: checklistItems, aiDetectionCategories: aiDetectionCategories, materialTypes: materialTypes, damageTypes: damageTypes, reportTemplates: [ReportTemplate(name: "Window & Door Installation Report", description: "Installation documentation and verification", sections: [ReportSection(title: "Installation Summary", content: "Units installed and tested", order: 1, required: true)], requiredPhotos: 20, includesMeasurements: true, includesMaterials: true, includesDamageAssessment: true, exportFormats: [.pdf])], measurementStandards: [MeasurementStandard.units, MeasurementStandard.linearFeet])
    }
}
