//
//  SolarTemplate.swift
//  CompanyCamProjectManagement
//
//  Solar industry template with installation planning, panel tracking, and energy production estimates
//

import Foundation

struct SolarTemplateGenerator {
    static func generate() -> IndustryTemplate {
        let checklistItems = [
            IndustryChecklistItem(
                title: "Site Survey & Analysis",
                description: "Assess roof condition, orientation, and solar potential",
                category: "Pre-Installation",
                required: true,
                aiAssisted: true,
                estimatedDuration: 60,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Shading Analysis",
                description: "Document shading patterns and obstructions",
                category: "Pre-Installation",
                required: true,
                aiAssisted: true,
                estimatedDuration: 45,
                photoRequired: true,
                videoRequired: true
            ),
            IndustryChecklistItem(
                title: "Panel Layout Planning",
                description: "Design optimal panel arrangement and configuration",
                category: "Design",
                required: true,
                aiAssisted: true,
                estimatedDuration: 90,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Structural Assessment",
                description: "Verify roof can support solar panel weight",
                category: "Safety",
                required: true,
                estimatedDuration: 30,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Electrical Panel Evaluation",
                description: "Assess electrical panel capacity for solar integration",
                category: "Electrical",
                required: true,
                estimatedDuration: 30,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Mounting System Installation",
                description: "Install and verify mounting rails and hardware",
                category: "Installation",
                required: true,
                estimatedDuration: 240,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Solar Panel Installation",
                description: "Mount and secure solar panels to racking system",
                category: "Installation",
                required: true,
                aiAssisted: true,
                estimatedDuration: 300,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Panel Count Verification",
                description: "Verify all panels installed and properly oriented",
                category: "Quality Control",
                required: true,
                aiAssisted: true,
                estimatedDuration: 20,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Inverter Installation",
                description: "Install and configure inverter system",
                category: "Electrical",
                required: true,
                estimatedDuration: 120,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Wiring & Connections",
                description: "Complete all electrical wiring and connections",
                category: "Electrical",
                required: true,
                estimatedDuration: 180,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "System Testing",
                description: "Test system performance and energy production",
                category: "Commissioning",
                required: true,
                estimatedDuration: 60,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Production Estimate Calculation",
                description: "Calculate expected annual energy production",
                category: "Performance",
                required: true,
                aiAssisted: true,
                estimatedDuration: 30
            )
        ]

        let aiDetectionCategories = [
            AIDetectionCategory(
                name: "Solar Panel Counter",
                modelType: .materialCount,
                confidence: 0.94,
                tags: ["solar panel", "photovoltaic", "PV", "module"],
                autoTag: true
            ),
            AIDetectionCategory(
                name: "Roof Orientation Detection",
                modelType: .measurementEstimation,
                confidence: 0.88,
                tags: ["roof", "orientation", "angle", "azimuth"],
                autoTag: true
            ),
            AIDetectionCategory(
                name: "Shading Object Detection",
                modelType: .objectDetection,
                confidence: 0.86,
                tags: ["tree", "chimney", "vent", "obstruction"],
                autoTag: true
            ),
            AIDetectionCategory(
                name: "Panel Defect Detection",
                modelType: .damageIdentification,
                confidence: 0.82,
                tags: ["crack", "damage", "defect", "hotspot"],
                autoTag: true
            ),
            AIDetectionCategory(
                name: "Installation Quality Check",
                modelType: .qualityAssurance,
                confidence: 0.85,
                tags: ["alignment", "spacing", "installation"],
                autoTag: true
            )
        ]

        let monoPanels = IndustryMaterialType(
            name: "Solar Panels (Monocrystalline)",
            category: "PV Modules",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let polyPanels = IndustryMaterialType(
            name: "Solar Panels (Polycrystalline)",
            category: "PV Modules",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let stringInverter = IndustryMaterialType(
            name: "String Inverter",
            category: "Power Electronics",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let microinverters = IndustryMaterialType(
            name: "Microinverters",
            category: "Power Electronics",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: true
        )

        let mountingRails = IndustryMaterialType(
            name: "Mounting Rails",
            category: "Racking",
            unit: MeasurementStandard.linearFeet,
            estimationMethod: EstimationMethod.measurement,
            aiDetectable: false
        )

        let roofAttachments = IndustryMaterialType(
            name: "Roof Attachments",
            category: "Racking",
            unit: MeasurementStandard.units,
            estimationMethod: EstimationMethod.count,
            aiDetectable: false
        )

        let pvWire = IndustryMaterialType(
            name: "PV Wire",
            category: "Electrical",
            unit: MeasurementStandard.linearFeet,
            estimationMethod: EstimationMethod.measurement,
            aiDetectable: false
        )

        let conduit = IndustryMaterialType(
            name: "Conduit",
            category: "Electrical",
            unit: MeasurementStandard.linearFeet,
            estimationMethod: EstimationMethod.measurement,
            aiDetectable: false
        )

        let materialTypes = [monoPanels, polyPanels, stringInverter, microinverters, mountingRails, roofAttachments, pvWire, conduit]

        let panelCrack = IndustryDamageType(
            name: "Panel Crack",
            severity: SeverityLevel.high,
            category: "Physical Damage",
            description: "Cracked solar panel reducing efficiency",
            aiDetectable: true
        )

        let hotSpot = IndustryDamageType(
            name: "Hot Spot",
            severity: SeverityLevel.medium,
            category: "Performance Issue",
            description: "Localized heating affecting panel performance",
            aiDetectable: true
        )

        let delamination = IndustryDamageType(
            name: "Delamination",
            severity: SeverityLevel.high,
            category: "Manufacturing Defect",
            description: "Layer separation in panel construction",
            aiDetectable: true
        )

        let soiling = IndustryDamageType(
            name: "Soiling",
            severity: SeverityLevel.low,
            category: "Maintenance",
            description: "Dirt or debris reducing panel efficiency",
            aiDetectable: true
        )

        let inverterFailure = IndustryDamageType(
            name: "Inverter Failure",
            severity: SeverityLevel.critical,
            category: "Equipment Failure",
            description: "Inverter not converting DC to AC",
            aiDetectable: false
        )

        let wiringIssue = IndustryDamageType(
            name: "Wiring Issue",
            severity: SeverityLevel.high,
            category: "Electrical",
            description: "Faulty connections or damaged wiring",
            aiDetectable: false
        )

        let damageTypes = [panelCrack, hotSpot, delamination, soiling, inverterFailure, wiringIssue]

        let reportSections = [
            ReportSection(title: "Site Analysis", content: "Solar potential and site conditions", order: 1, required: true),
            ReportSection(title: "System Design", content: "Panel layout and electrical design", order: 2, required: true),
            ReportSection(title: "Installation Documentation", content: "Photo documentation of installation process", order: 3, required: true),
            ReportSection(title: "Energy Production Estimate", content: "Expected annual kWh production", order: 4, required: true),
            ReportSection(title: "System Specifications", content: "Equipment specifications and warranties", order: 5, required: true)
        ]

        let reportTemplates = [
            ReportTemplate(
                name: "Solar Installation Report",
                description: "Complete documentation of solar installation project",
                sections: reportSections,
                requiredPhotos: 25,
                includesMeasurements: true,
                includesMaterials: true,
                includesDamageAssessment: false,
                exportFormats: [.pdf, .json]
            ),
            ReportTemplate(
                name: "Production Estimate Report",
                description: "Energy production forecast and ROI analysis",
                sections: [reportSections[0], reportSections[3]],
                requiredPhotos: 8,
                includesMeasurements: true,
                includesMaterials: false,
                includesDamageAssessment: false,
                exportFormats: [.pdf]
            )
        ]

        return IndustryTemplate(
            industryType: .solar,
            name: "Solar Installation & Tracking",
            description: "Comprehensive solar template for installation planning, panel tracking, and energy production estimates",
            checklistItems: checklistItems,
            aiDetectionCategories: aiDetectionCategories,
            materialTypes: materialTypes,
            damageTypes: damageTypes,
            reportTemplates: reportTemplates,
            measurementStandards: [MeasurementStandard.units, MeasurementStandard.kilowattHours, MeasurementStandard.squareFeet, MeasurementStandard.linearFeet]
        )
    }
}
