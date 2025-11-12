//
//  RestorationTemplate.swift
//  CompanyCamProjectManagement
//
//  Restoration industry template with damage documentation, timeline tracking, and compliance checklists
//

import Foundation

struct RestorationTemplateGenerator {
    static func generate() -> IndustryTemplate {
        let checklistItems = [
            IndustryChecklistItem(
                title: "Initial Damage Assessment",
                description: "Complete comprehensive damage assessment and documentation",
                category: "Assessment",
                required: true,
                aiAssisted: true,
                estimatedDuration: 60,
                photoRequired: true,
                videoRequired: true
            ),
            IndustryChecklistItem(
                title: "Water Damage Documentation",
                description: "Document all water damage including moisture readings",
                category: "Damage Documentation",
                required: true,
                aiAssisted: true,
                estimatedDuration: 45,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Fire Damage Assessment",
                description: "Document fire damage, smoke damage, and soot",
                category: "Damage Documentation",
                required: false,
                aiAssisted: true,
                estimatedDuration: 60,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Mold Inspection",
                description: "Identify and document mold growth areas",
                category: "Health & Safety",
                required: true,
                aiAssisted: true,
                estimatedDuration: 30,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Structural Integrity Check",
                description: "Assess structural damage and safety concerns",
                category: "Safety",
                required: true,
                estimatedDuration: 45,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Emergency Mitigation",
                description: "Implement emergency water extraction and stabilization",
                category: "Mitigation",
                required: true,
                estimatedDuration: 120,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Content Inventory",
                description: "Document and inventory affected contents",
                category: "Documentation",
                required: true,
                estimatedDuration: 90,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Moisture Mapping",
                description: "Create moisture map with readings and affected areas",
                category: "Technical Assessment",
                required: true,
                aiAssisted: true,
                estimatedDuration: 40,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Drying Equipment Setup",
                description: "Position and document dehumidifiers and air movers",
                category: "Mitigation",
                required: true,
                estimatedDuration: 60,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Daily Moisture Monitoring",
                description: "Track daily moisture levels and drying progress",
                category: "Monitoring",
                required: true,
                estimatedDuration: 30,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "IICRC Compliance Check",
                description: "Verify all work meets IICRC standards",
                category: "Compliance",
                required: true,
                estimatedDuration: 20
            ),
            IndustryChecklistItem(
                title: "Final Clearance Testing",
                description: "Conduct final moisture and air quality testing",
                category: "Quality Control",
                required: true,
                estimatedDuration: 45,
                photoRequired: true
            )
        ]

        let aiDetectionCategories = [
            AIDetectionCategory(
                name: "Water Stain Detection",
                modelType: .damageIdentification,
                confidence: 0.89,
                tags: ["water", "stain", "moisture", "leak", "wet"],
                autoTag: true
            ),
            AIDetectionCategory(
                name: "Mold Detection",
                modelType: .damageIdentification,
                confidence: 0.86,
                tags: ["mold", "fungus", "growth", "mildew"],
                autoTag: true
            ),
            AIDetectionCategory(
                name: "Fire/Smoke Damage",
                modelType: .damageIdentification,
                confidence: 0.84,
                tags: ["fire", "smoke", "soot", "char", "burn"],
                autoTag: true
            ),
            AIDetectionCategory(
                name: "Structural Damage",
                modelType: .damageIdentification,
                confidence: 0.82,
                tags: ["crack", "structural", "damage", "collapse"],
                autoTag: true
            ),
            AIDetectionCategory(
                name: "Equipment Detection",
                modelType: .objectDetection,
                confidence: 0.91,
                tags: ["dehumidifier", "air mover", "equipment"],
                autoTag: true
            )
        ]

        let dehumidifiers = IndustryMaterialType(
            name: "Dehumidifiers",
            category: "Drying Equipment",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let airMovers = IndustryMaterialType(
            name: "Air Movers",
            category: "Drying Equipment",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let drywall = IndustryMaterialType(
            name: "Drywall",
            category: "Building Material",
            unit: MeasurementStandard.sheets,
            estimationMethod: EstimationMethod.area,
            aiDetectable: false
        )

        let insulation = IndustryMaterialType(
            name: "Insulation",
            category: "Building Material",
            unit: MeasurementStandard.squareFeet,
            estimationMethod: EstimationMethod.area,
            aiDetectable: false
        )

        let antimicrobialSolution = IndustryMaterialType(
            name: "Antimicrobial Solution",
            category: "Treatment",
            unit: MeasurementStandard.gallons,
            estimationMethod: EstimationMethod.volume,
            aiDetectable: false
        )

        let flooringReplacement = IndustryMaterialType(
            name: "Flooring Replacement",
            category: "Building Material",
            unit: MeasurementStandard.squareFeet,
            estimationMethod: EstimationMethod.area,
            aiDetectable: false
        )

        let materialTypes = [dehumidifiers, airMovers, drywall, insulation, antimicrobialSolution, flooringReplacement]

        let category1WaterDamage = IndustryDamageType(
            name: "Category 1 Water Damage",
            severity: SeverityLevel.medium,
            category: "Water Damage",
            description: "Clean water from sanitary source",
            aiDetectable: true
        )

        let category2WaterDamage = IndustryDamageType(
            name: "Category 2 Water Damage",
            severity: SeverityLevel.high,
            category: "Water Damage",
            description: "Gray water with contamination",
            aiDetectable: true
        )

        let category3WaterDamage = IndustryDamageType(
            name: "Category 3 Water Damage",
            severity: SeverityLevel.critical,
            category: "Water Damage",
            description: "Black water from sewage or flood",
            aiDetectable: true
        )

        let moldGrowth = IndustryDamageType(
            name: "Mold Growth",
            severity: SeverityLevel.high,
            category: "Biological",
            description: "Visible mold colonization",
            aiDetectable: true
        )

        let fireDamage = IndustryDamageType(
            name: "Fire Damage",
            severity: SeverityLevel.critical,
            category: "Fire",
            description: "Structural or cosmetic fire damage",
            aiDetectable: true
        )

        let smokeDamage = IndustryDamageType(
            name: "Smoke Damage",
            severity: SeverityLevel.high,
            category: "Fire",
            description: "Smoke residue and odor",
            aiDetectable: true
        )

        let structuralCompromise = IndustryDamageType(
            name: "Structural Compromise",
            severity: SeverityLevel.critical,
            category: "Structural",
            description: "Compromised structural integrity",
            aiDetectable: true
        )

        let damageTypes = [category1WaterDamage, category2WaterDamage, category3WaterDamage, moldGrowth, fireDamage, smokeDamage, structuralCompromise]

        let reportSections = [
            ReportSection(title: "Project Timeline", content: "Detailed timeline from initial contact to completion", order: 1, required: true),
            ReportSection(title: "Damage Documentation", content: "Comprehensive damage assessment with photos", order: 2, required: true),
            ReportSection(title: "Mitigation Steps", content: "Emergency mitigation actions taken", order: 3, required: true),
            ReportSection(title: "Moisture Logs", content: "Daily moisture readings and progress tracking", order: 4, required: true),
            ReportSection(title: "Equipment Log", content: "Equipment used and placement documentation", order: 5, required: true),
            ReportSection(title: "Compliance Certification", content: "IICRC and regulatory compliance documentation", order: 6, required: true)
        ]

        let reportTemplates = [
            ReportTemplate(
                name: "Restoration Project Report",
                description: "Complete restoration documentation for insurance and client",
                sections: reportSections,
                requiredPhotos: 20,
                includesMeasurements: true,
                includesMaterials: true,
                includesDamageAssessment: true,
                exportFormats: [.pdf, .json]
            ),
            ReportTemplate(
                name: "Daily Progress Report",
                description: "Daily monitoring and progress documentation",
                sections: [reportSections[3], reportSections[4]],
                requiredPhotos: 5,
                includesMeasurements: true,
                includesMaterials: false,
                includesDamageAssessment: false,
                exportFormats: [.pdf, .json]
            )
        ]

        return IndustryTemplate(
            industryType: .restoration,
            name: "Restoration & Remediation",
            description: "Comprehensive restoration template for damage documentation, timeline tracking, and compliance",
            checklistItems: checklistItems,
            aiDetectionCategories: aiDetectionCategories,
            materialTypes: materialTypes,
            damageTypes: damageTypes,
            reportTemplates: reportTemplates,
            measurementStandards: [.squareFeet, .units, .gallons]
        )
    }
}
