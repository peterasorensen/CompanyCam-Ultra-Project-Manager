//
//  RoofingTemplate.swift
//  CompanyCamProjectManagement
//
//  Roofing industry template with damage assessment, material estimates, and insurance reporting
//

import Foundation

struct RoofingTemplateGenerator {
    static func generate() -> IndustryTemplate {
        let checklistItems = [
            IndustryChecklistItem(
                title: "Initial Roof Inspection",
                description: "Complete comprehensive roof inspection documenting current condition",
                category: "Inspection",
                required: true,
                aiAssisted: true,
                estimatedDuration: 45,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Hail Damage Assessment",
                description: "Document all hail impact damage using AI detection",
                category: "Damage Assessment",
                required: true,
                aiAssisted: true,
                estimatedDuration: 30,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Wind/Storm Damage Assessment",
                description: "Identify and document wind and storm-related damage",
                category: "Damage Assessment",
                required: true,
                aiAssisted: true,
                estimatedDuration: 30,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Missing Shingles Documentation",
                description: "Document all missing or displaced shingles",
                category: "Damage Assessment",
                required: true,
                aiAssisted: true,
                estimatedDuration: 20,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Measurement Verification",
                description: "Measure roof square footage and verify calculations",
                category: "Measurement",
                required: true,
                aiAssisted: true,
                estimatedDuration: 60,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Material Delivery Verification",
                description: "Verify shingle bundles and materials delivered match order",
                category: "Material Management",
                required: true,
                aiAssisted: true,
                estimatedDuration: 15,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Underlayment Inspection",
                description: "Inspect and document underlayment condition",
                category: "Inspection",
                required: true,
                estimatedDuration: 20,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Flashing Assessment",
                description: "Check all flashing for damage or deterioration",
                category: "Inspection",
                required: true,
                estimatedDuration: 25,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Ventilation Check",
                description: "Verify proper roof ventilation systems",
                category: "Inspection",
                required: true,
                estimatedDuration: 15,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Gutter System Inspection",
                description: "Inspect gutters and downspouts for damage",
                category: "Inspection",
                required: false,
                estimatedDuration: 20,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Insurance Report Generation",
                description: "Generate comprehensive insurance claim report",
                category: "Documentation",
                required: true,
                aiAssisted: true,
                estimatedDuration: 45,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Final Quality Check",
                description: "Complete final inspection and quality verification",
                category: "Quality Control",
                required: true,
                estimatedDuration: 30,
                photoRequired: true,
                videoRequired: true
            )
        ]

        let aiDetectionCategories = [
            AIDetectionCategory(
                name: "Hail Impact Detection",
                modelType: .damageIdentification,
                confidence: 0.88,
                tags: ["hail", "impact", "damage", "dent", "bruise"],
                autoTag: true
            ),
            AIDetectionCategory(
                name: "Missing Shingles Detection",
                modelType: .damageIdentification,
                confidence: 0.92,
                tags: ["missing", "shingle", "gap", "exposed"],
                autoTag: true
            ),
            AIDetectionCategory(
                name: "Wind Damage Detection",
                modelType: .damageIdentification,
                confidence: 0.85,
                tags: ["wind", "lifted", "torn", "damaged"],
                autoTag: true
            ),
            AIDetectionCategory(
                name: "Shingle Bundle Counter",
                modelType: .materialCount,
                confidence: 0.90,
                tags: ["shingle", "bundle", "material", "delivery"],
                autoTag: true
            ),
            AIDetectionCategory(
                name: "Roof Measurement",
                modelType: .measurementEstimation,
                confidence: 0.87,
                tags: ["square", "area", "measurement", "footage"],
                autoTag: true
            ),
            AIDetectionCategory(
                name: "Leak Detection",
                modelType: .damageIdentification,
                confidence: 0.83,
                tags: ["leak", "water", "stain", "moisture"],
                autoTag: true
            )
        ]

        let asphaltShingles = IndustryMaterialType(
            name: "Asphalt Shingles",
            category: "Roofing Material",
            unit: MeasurementStandard.bundles,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let architecturalShingles = IndustryMaterialType(
            name: "Architectural Shingles",
            category: "Roofing Material",
            unit: MeasurementStandard.bundles,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let underlayment = IndustryMaterialType(
            name: "Underlayment",
            category: "Roofing Material",
            unit: MeasurementStandard.rolls,
            estimationMethod: EstimationMethod.area,
            aiDetectable: true
        )

        let iceWaterShield = IndustryMaterialType(
            name: "Ice & Water Shield",
            category: "Roofing Material",
            unit: MeasurementStandard.rolls,
            estimationMethod: EstimationMethod.area,
            aiDetectable: false
        )

        let dripEdge = IndustryMaterialType(
            name: "Drip Edge",
            category: "Flashing",
            unit: MeasurementStandard.linearFeet,
            estimationMethod: EstimationMethod.measurement,
            aiDetectable: false
        )

        let valleyFlashing = IndustryMaterialType(
            name: "Valley Flashing",
            category: "Flashing",
            unit: MeasurementStandard.linearFeet,
            estimationMethod: EstimationMethod.measurement,
            aiDetectable: false
        )

        let roofVents = IndustryMaterialType(
            name: "Roof Vents",
            category: "Ventilation",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let ridgeCapShingles = IndustryMaterialType(
            name: "Ridge Cap Shingles",
            category: "Roofing Material",
            unit: MeasurementStandard.linearFeet,
            estimationMethod: EstimationMethod.measurement,
            aiDetectable: false
        )

        let roofingNails = IndustryMaterialType(
            name: "Roofing Nails",
            category: "Fasteners",
            unit: MeasurementStandard.pounds,
            estimationMethod: EstimationMethod.weight,
            aiDetectable: false
        )

        let materialTypes = [asphaltShingles, architecturalShingles, underlayment, iceWaterShield, dripEdge, valleyFlashing, roofVents, ridgeCapShingles, roofingNails]

        let hailImpact = IndustryDamageType(
            name: "Hail Impact",
            severity: SeverityLevel.high,
            category: "Weather Damage",
            description: "Circular impact marks or dents on shingles caused by hail",
            aiDetectable: true
        )

        let windDamage = IndustryDamageType(
            name: "Wind Damage",
            severity: SeverityLevel.high,
            category: "Weather Damage",
            description: "Lifted, torn, or missing shingles due to wind",
            aiDetectable: true
        )

        let missingShingles = IndustryDamageType(
            name: "Missing Shingles",
            severity: SeverityLevel.critical,
            category: "Physical Damage",
            description: "Complete absence of shingles exposing underlayment",
            aiDetectable: true
        )

        let granuleLoss = IndustryDamageType(
            name: "Granule Loss",
            severity: SeverityLevel.medium,
            category: "Wear & Tear",
            description: "Loss of protective granules from shingle surface",
            aiDetectable: true
        )

        let thermalCracking = IndustryDamageType(
            name: "Thermal Cracking",
            severity: SeverityLevel.medium,
            category: "Environmental Damage",
            description: "Cracks in shingles from temperature expansion/contraction",
            aiDetectable: true
        )

        let activeLeak = IndustryDamageType(
            name: "Active Leak",
            severity: SeverityLevel.critical,
            category: "Water Damage",
            description: "Evidence of water penetration into structure",
            aiDetectable: true
        )

        let flashingFailure = IndustryDamageType(
            name: "Flashing Failure",
            severity: SeverityLevel.high,
            category: "Installation Issue",
            description: "Damaged or improperly installed flashing",
            aiDetectable: false
        )

        let pondingWater = IndustryDamageType(
            name: "Ponding Water",
            severity: SeverityLevel.medium,
            category: "Drainage Issue",
            description: "Standing water on roof surface indicating poor drainage",
            aiDetectable: true
        )

        let mossAlgaeGrowth = IndustryDamageType(
            name: "Moss/Algae Growth",
            severity: SeverityLevel.low,
            category: "Biological",
            description: "Organic growth on roof surface",
            aiDetectable: true
        )

        let damageTypes = [hailImpact, windDamage, missingShingles, granuleLoss, thermalCracking, activeLeak, flashingFailure, pondingWater, mossAlgaeGrowth]

        let reportSections = [
            ReportSection(title: "Executive Summary", content: "Overview of inspection findings", order: 1, required: true),
            ReportSection(title: "Damage Assessment", content: "Detailed documentation of all identified damage", order: 2, required: true),
            ReportSection(title: "Material Estimates", content: "Breakdown of materials needed for repairs", order: 3, required: true),
            ReportSection(title: "Photographic Evidence", content: "Annotated photos showing damage locations", order: 4, required: true),
            ReportSection(title: "Scope of Work", content: "Detailed repair recommendations", order: 5, required: true),
            ReportSection(title: "Cost Estimate", content: "Itemized cost breakdown", order: 6, required: true)
        ]

        let reportTemplates = [
            ReportTemplate(
                name: "Insurance Claim Report",
                description: "Comprehensive report for insurance claim submission",
                sections: reportSections,
                requiredPhotos: 15,
                includesMeasurements: true,
                includesMaterials: true,
                includesDamageAssessment: true,
                exportFormats: [.pdf, .json]
            ),
            ReportTemplate(
                name: "Quick Damage Assessment",
                description: "Rapid damage documentation for initial estimate",
                sections: Array(reportSections.prefix(3)),
                requiredPhotos: 8,
                includesMeasurements: true,
                includesMaterials: false,
                includesDamageAssessment: true,
                exportFormats: [.pdf]
            ),
            ReportTemplate(
                name: "Material Delivery Report",
                description: "Documentation of materials received for project",
                sections: [reportSections[2]],
                requiredPhotos: 5,
                includesMeasurements: false,
                includesMaterials: true,
                includesDamageAssessment: false,
                exportFormats: [.pdf, .csv]
            )
        ]

        return IndustryTemplate(
            industryType: .roofing,
            name: "Roofing Inspection & Repair",
            description: "Comprehensive roofing template for damage assessment, material estimation, and insurance reporting",
            checklistItems: checklistItems,
            aiDetectionCategories: aiDetectionCategories,
            materialTypes: materialTypes,
            damageTypes: damageTypes,
            reportTemplates: reportTemplates,
            measurementStandards: [.squareFeet, .bundles, .rolls, .linearFeet, .units]
        )
    }
}
