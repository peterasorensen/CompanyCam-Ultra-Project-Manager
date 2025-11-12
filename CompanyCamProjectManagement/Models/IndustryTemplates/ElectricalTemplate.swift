//
//  ElectricalTemplate.swift
//  CompanyCamProjectManagement
//

import Foundation

struct ElectricalTemplateGenerator {
    static func generate() -> IndustryTemplate {
        let checklistItems = [
            IndustryChecklistItem(title: "Panel Assessment", description: "Inspect electrical panel capacity and condition", category: "Inspection", required: true, aiAssisted: false, estimatedDuration: 30, photoRequired: true),
            IndustryChecklistItem(title: "Circuit Documentation", description: "Document all circuits and their loads", category: "Documentation", required: true, aiAssisted: false, estimatedDuration: 60, photoRequired: true),
            IndustryChecklistItem(title: "Voltage Testing", description: "Test voltage at all outlets and circuits", category: "Testing", required: true, aiAssisted: false, estimatedDuration: 45, photoRequired: true),
            IndustryChecklistItem(title: "Grounding Verification", description: "Verify proper grounding throughout system", category: "Safety", required: true, aiAssisted: false, estimatedDuration: 40, photoRequired: true),
            IndustryChecklistItem(title: "GFCI/AFCI Testing", description: "Test all GFCI and AFCI protection devices", category: "Safety", required: true, aiAssisted: false, estimatedDuration: 30, photoRequired: true),
            IndustryChecklistItem(title: "Code Compliance Check", description: "Verify NEC code compliance", category: "Compliance", required: true, aiAssisted: false, estimatedDuration: 60, photoRequired: true),
            IndustryChecklistItem(title: "Wire Gauge Verification", description: "Verify appropriate wire gauge for loads", category: "Safety", required: true, aiAssisted: false, estimatedDuration: 45, photoRequired: true),
            IndustryChecklistItem(title: "Junction Box Inspection", description: "Inspect all junction boxes for proper installation", category: "Inspection", required: true, aiAssisted: true, estimatedDuration: 30, photoRequired: true),
            IndustryChecklistItem(title: "Load Calculation", description: "Calculate total electrical load", category: "Analysis", required: true, aiAssisted: false, estimatedDuration: 45),
            IndustryChecklistItem(title: "Safety Inspection", description: "Complete comprehensive safety check", category: "Safety", required: true, aiAssisted: false, estimatedDuration: 60, photoRequired: true)
        ]

        let aiDetectionCategories = [
            AIDetectionCategory(name: "Panel Identification", modelType: .objectDetection, confidence: 0.91, tags: ["panel", "breaker", "electrical"], autoTag: true),
            AIDetectionCategory(name: "Wire Color Verification", modelType: .safetyCompliance, confidence: 0.87, tags: ["wire", "color", "coding"], autoTag: true),
            AIDetectionCategory(name: "Safety Violation Detection", modelType: .safetyCompliance, confidence: 0.84, tags: ["violation", "hazard", "unsafe"], autoTag: true)
        ]

        let copperWire = IndustryMaterialType(name: "Copper Wire", category: "Wiring", unit: .linearFeet, estimationMethod: .measurement, aiDetectable: false)
        let circuitBreakers = IndustryMaterialType(name: "Circuit Breakers", category: "Panel", unit: .units, estimationMethod: .count, aiDetectable: true)
        let outletsReceptacles = IndustryMaterialType(name: "Outlets/Receptacles", category: "Devices", unit: .units, estimationMethod: .count, aiDetectable: true)
        let conduit = IndustryMaterialType(name: "Conduit", category: "Protection", unit: .linearFeet, estimationMethod: .measurement, aiDetectable: false)

        let materialTypes: [IndustryMaterialType] = [
            copperWire,
            circuitBreakers,
            outletsReceptacles,
            conduit
        ]

        let overloadedCircuit = IndustryDamageType(name: "Overloaded Circuit", severity: .high, category: "Safety", description: "Circuit exceeding safe capacity", aiDetectable: false)
        let improperGrounding = IndustryDamageType(name: "Improper Grounding", severity: .critical, category: "Safety", description: "Inadequate or missing grounding", aiDetectable: false)
        let codeViolation = IndustryDamageType(name: "Code Violation", severity: .high, category: "Compliance", description: "Installation not meeting NEC requirements", aiDetectable: false)
        let damagedWiring = IndustryDamageType(name: "Damaged Wiring", severity: .critical, category: "Physical", description: "Exposed or damaged electrical wiring", aiDetectable: true)

        let damageTypes: [IndustryDamageType] = [
            overloadedCircuit,
            improperGrounding,
            codeViolation,
            damagedWiring
        ]

        let reportSections = [
            ReportSection(title: "System Overview", content: "Electrical system specifications", order: 1, required: true),
            ReportSection(title: "Safety Inspection Results", content: "Safety findings and recommendations", order: 2, required: true),
            ReportSection(title: "Code Compliance", content: "NEC compliance documentation", order: 3, required: true),
            ReportSection(title: "Circuit Documentation", content: "Complete circuit mapping", order: 4, required: true)
        ]

        let reportTemplates = [
            ReportTemplate(name: "Electrical Safety Inspection", description: "Comprehensive electrical safety and compliance report", sections: reportSections, requiredPhotos: 20, includesMeasurements: true, includesMaterials: true, includesDamageAssessment: true, exportFormats: [.pdf, .json])
        ]

        return IndustryTemplate(industryType: .electrical, name: "Electrical Inspection & Installation", description: "Safety inspections, code compliance, and circuit documentation", checklistItems: checklistItems, aiDetectionCategories: aiDetectionCategories, materialTypes: materialTypes, damageTypes: damageTypes, reportTemplates: reportTemplates, measurementStandards: [.amperes, .voltage, .linearFeet, .units])
    }
}
