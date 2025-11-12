//
//  HVACTemplate.swift
//  CompanyCamProjectManagement
//
//  HVAC industry template with maintenance checklists, equipment inspection, and efficiency reporting
//

import Foundation

struct HVACTemplateGenerator {
    static func generate() -> IndustryTemplate {
        let checklistItems = [
            IndustryChecklistItem(
                title: "System Information Recording",
                description: "Document make, model, serial numbers of all HVAC equipment",
                category: "Initial Assessment",
                required: true,
                estimatedDuration: 20,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Air Filter Inspection",
                description: "Check and document air filter condition",
                category: "Maintenance",
                required: true,
                aiAssisted: true,
                estimatedDuration: 10,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Thermostat Calibration",
                description: "Test and calibrate thermostat settings",
                category: "Controls",
                required: true,
                estimatedDuration: 15,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Refrigerant Level Check",
                description: "Measure and document refrigerant levels",
                category: "System Performance",
                required: true,
                estimatedDuration: 20,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Condenser Coil Inspection",
                description: "Inspect and clean condenser coils",
                category: "Maintenance",
                required: true,
                aiAssisted: true,
                estimatedDuration: 25,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Evaporator Coil Inspection",
                description: "Inspect evaporator coil for dirt and damage",
                category: "Maintenance",
                required: true,
                aiAssisted: true,
                estimatedDuration: 25,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Electrical Connections Check",
                description: "Inspect all electrical connections and measure voltage",
                category: "Safety",
                required: true,
                estimatedDuration: 30,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Condensate Drain Check",
                description: "Verify condensate drain is clear and functioning",
                category: "Maintenance",
                required: true,
                estimatedDuration: 15,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Blower Motor Inspection",
                description: "Check blower motor operation and bearings",
                category: "Equipment",
                required: true,
                estimatedDuration: 20,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Ductwork Inspection",
                description: "Inspect ductwork for leaks and damage",
                category: "Air Distribution",
                required: true,
                aiAssisted: true,
                estimatedDuration: 45,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Efficiency Testing",
                description: "Measure system efficiency and performance metrics",
                category: "Performance",
                required: true,
                estimatedDuration: 30,
                photoRequired: true
            ),
            IndustryChecklistItem(
                title: "Safety Controls Test",
                description: "Test all safety switches and controls",
                category: "Safety",
                required: true,
                estimatedDuration: 25
            )
        ]

        let aiDetectionCategories = [
            AIDetectionCategory(
                name: "Filter Condition Assessment",
                modelType: .qualityAssurance,
                confidence: 0.87,
                tags: ["filter", "dirty", "clogged", "clean"],
                autoTag: true
            ),
            AIDetectionCategory(
                name: "Coil Cleanliness Check",
                modelType: .qualityAssurance,
                confidence: 0.84,
                tags: ["coil", "condenser", "evaporator", "dirty"],
                autoTag: true
            ),
            AIDetectionCategory(
                name: "Duct Leak Detection",
                modelType: .damageIdentification,
                confidence: 0.81,
                tags: ["duct", "leak", "gap", "disconnected"],
                autoTag: true
            ),
            AIDetectionCategory(
                name: "Equipment Identification",
                modelType: .objectDetection,
                confidence: 0.93,
                tags: ["furnace", "air handler", "condenser", "heat pump"],
                autoTag: true
            ),
            AIDetectionCategory(
                name: "Corrosion Detection",
                modelType: .damageIdentification,
                confidence: 0.86,
                tags: ["rust", "corrosion", "deterioration"],
                autoTag: true
            )
        ]

        let consumablesMaterials = [
            IndustryMaterialType(
                name: "Air Filters",
                category: "Consumables",
                unit: .units,
                estimationMethod: .count,
                aiDetectable: true
            )
        ]

        let refrigerantMaterials = [
            IndustryMaterialType(
                name: "Refrigerant R-410A",
                category: "Refrigerant",
                unit: .pounds,
                estimationMethod: .weight,
                aiDetectable: false
            ),
            IndustryMaterialType(
                name: "Refrigerant R-22",
                category: "Refrigerant",
                unit: .pounds,
                estimationMethod: .weight,
                aiDetectable: false
            )
        ]

        let distributionMaterials = [
            IndustryMaterialType(
                name: "Ductwork",
                category: "Air Distribution",
                unit: .linearFeet,
                estimationMethod: .measurement,
                aiDetectable: false
            ),
            IndustryMaterialType(
                name: "Insulation",
                category: "Efficiency",
                unit: .squareFeet,
                estimationMethod: .area,
                aiDetectable: false
            )
        ]

        let equipmentMaterials = [
            IndustryMaterialType(
                name: "Condensate Pump",
                category: "Equipment",
                unit: .units,
                estimationMethod: .count,
                aiDetectable: true
            ),
            IndustryMaterialType(
                name: "Thermostat",
                category: "Controls",
                unit: .units,
                estimationMethod: .count,
                aiDetectable: true
            )
        ]

        let materialTypes = consumablesMaterials + refrigerantMaterials + distributionMaterials + equipmentMaterials

        let systemFailures = [
            IndustryDamageType(
                name: "Refrigerant Leak",
                severity: .high,
                category: "System Failure",
                description: "Loss of refrigerant affecting system performance",
                aiDetectable: false
            ),
            IndustryDamageType(
                name: "Compressor Failure",
                severity: .critical,
                category: "Equipment Failure",
                description: "Compressor not functioning properly",
                aiDetectable: false
            ),
            IndustryDamageType(
                name: "Blower Motor Failure",
                severity: .high,
                category: "Equipment Failure",
                description: "Blower motor not operating correctly",
                aiDetectable: false
            )
        ]

        let efficiencyIssues = [
            IndustryDamageType(
                name: "Duct Leakage",
                severity: .medium,
                category: "Efficiency Loss",
                description: "Air leakage in ductwork reducing efficiency",
                aiDetectable: true
            ),
            IndustryDamageType(
                name: "Dirty Coils",
                severity: .medium,
                category: "Maintenance Issue",
                description: "Coils heavily soiled affecting heat transfer",
                aiDetectable: true
            )
        ]

        let safetyIssues = [
            IndustryDamageType(
                name: "Electrical Issues",
                severity: .high,
                category: "Safety",
                description: "Faulty wiring or electrical connections",
                aiDetectable: false
            ),
            IndustryDamageType(
                name: "Condensate Drain Clog",
                severity: .medium,
                category: "Maintenance Issue",
                description: "Blocked condensate drain causing overflow",
                aiDetectable: false
            )
        ]

        let damageTypes = systemFailures + efficiencyIssues + safetyIssues

        let reportSections = [
            ReportSection(title: "Equipment Summary", content: "Overview of HVAC equipment and specifications", order: 1, required: true),
            ReportSection(title: "Inspection Results", content: "Detailed findings from maintenance inspection", order: 2, required: true),
            ReportSection(title: "Performance Metrics", content: "Efficiency measurements and BTU ratings", order: 3, required: true),
            ReportSection(title: "Maintenance Recommendations", content: "Recommended maintenance and repairs", order: 4, required: true),
            ReportSection(title: "Parts Replacement", content: "Parts that need replacement", order: 5, required: false)
        ]

        let reportTemplates = [
            ReportTemplate(
                name: "Seasonal Maintenance Report",
                description: "Comprehensive seasonal HVAC maintenance documentation",
                sections: reportSections,
                requiredPhotos: 12,
                includesMeasurements: true,
                includesMaterials: true,
                includesDamageAssessment: true,
                exportFormats: [.pdf, .json]
            ),
            ReportTemplate(
                name: "Efficiency Assessment Report",
                description: "System efficiency and performance evaluation",
                sections: [reportSections[0], reportSections[2]],
                requiredPhotos: 8,
                includesMeasurements: true,
                includesMaterials: false,
                includesDamageAssessment: false,
                exportFormats: [.pdf]
            )
        ]

        return IndustryTemplate(
            industryType: .hvac,
            name: "HVAC Maintenance & Inspection",
            description: "Comprehensive HVAC template for maintenance checklists, equipment inspection, and efficiency reporting",
            checklistItems: checklistItems,
            aiDetectionCategories: aiDetectionCategories,
            materialTypes: materialTypes,
            damageTypes: damageTypes,
            reportTemplates: reportTemplates,
            measurementStandards: [.btus, .amperes, .voltage, .squareFeet, .pounds]
        )
    }
}
