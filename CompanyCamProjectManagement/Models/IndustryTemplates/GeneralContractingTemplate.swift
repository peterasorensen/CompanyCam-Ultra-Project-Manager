//
//  GeneralContractingTemplate.swift
//  CompanyCamProjectManagement
//

import Foundation

struct GeneralContractingTemplateGenerator {
    static func generate() -> IndustryTemplate {
        let checklistItems = [
            IndustryChecklistItem(title: "Pre-Construction Meeting", description: "Initial meeting with stakeholders and team", category: "Planning", required: true, aiAssisted: false, estimatedDuration: 120, photoRequired: false),
            IndustryChecklistItem(title: "Site Preparation", description: "Clear and prepare construction site", category: "Phase 1", required: true, aiAssisted: false, estimatedDuration: 480, photoRequired: true, videoRequired: true),
            IndustryChecklistItem(title: "Foundation Inspection", description: "Inspect foundation work before proceeding", category: "Phase 1", required: true, aiAssisted: true, estimatedDuration: 60, photoRequired: true),
            IndustryChecklistItem(title: "Framing Inspection", description: "Document framing completion", category: "Phase 2", required: true, aiAssisted: true, estimatedDuration: 90, photoRequired: true),
            IndustryChecklistItem(title: "Rough-In Inspections", description: "Electrical, plumbing, HVAC rough-ins", category: "Phase 3", required: true, aiAssisted: false, estimatedDuration: 120, photoRequired: true),
            IndustryChecklistItem(title: "Insulation & Drywall", description: "Install insulation and drywall", category: "Phase 4", required: true, aiAssisted: false, estimatedDuration: 480, photoRequired: true),
            IndustryChecklistItem(title: "Subcontractor Coordination", description: "Coordinate all subcontractor schedules", category: "Management", required: true, aiAssisted: false, estimatedDuration: 60),
            IndustryChecklistItem(title: "Material Delivery Verification", description: "Verify all materials delivered correctly", category: "Logistics", required: true, aiAssisted: true, estimatedDuration: 30, photoRequired: true),
            IndustryChecklistItem(title: "Safety Compliance Check", description: "Verify OSHA compliance and safety measures", category: "Safety", required: true, aiAssisted: false, estimatedDuration: 45, photoRequired: true),
            IndustryChecklistItem(title: "Final Walk-Through", description: "Complete final inspection with client", category: "Closeout", required: true, aiAssisted: false, estimatedDuration: 90, photoRequired: true, videoRequired: true),
            IndustryChecklistItem(title: "Punch List Items", description: "Document and complete punch list", category: "Closeout", required: true, aiAssisted: false, estimatedDuration: 240, photoRequired: true)
        ]

        let aiDetectionCategories = [
            AIDetectionCategory(name: "Construction Progress Tracking", modelType: .qualityAssurance, confidence: 0.85, tags: ["progress", "completion", "phase"], autoTag: true),
            AIDetectionCategory(name: "Safety Violation Detection", modelType: .safetyCompliance, confidence: 0.82, tags: ["safety", "hazard", "violation"], autoTag: true),
            AIDetectionCategory(name: "Material Count", modelType: .materialCount, confidence: 0.88, tags: ["lumber", "materials", "delivery"], autoTag: true),
            AIDetectionCategory(name: "Defect Detection", modelType: .damageIdentification, confidence: 0.80, tags: ["defect", "issue", "problem"], autoTag: true)
        ]

        let lumber = IndustryMaterialType(name: "Lumber", category: "Framing", unit: .pieces, estimationMethod: .count, aiDetectable: true)
        let concrete = IndustryMaterialType(name: "Concrete", category: "Foundation", unit: .cubicYards, estimationMethod: .volume, aiDetectable: false)
        let drywall = IndustryMaterialType(name: "Drywall", category: "Finishing", unit: .sheets, estimationMethod: .count, aiDetectable: true)
        let insulation = IndustryMaterialType(name: "Insulation", category: "Building Envelope", unit: .squareFeet, estimationMethod: .area, aiDetectable: false)

        let materialTypes: [IndustryMaterialType] = [
            lumber,
            concrete,
            drywall,
            insulation
        ]

        let constructionDefect = IndustryDamageType(name: "Construction Defect", severity: .high, category: "Quality", description: "Defect in construction requiring repair", aiDetectable: true)
        let safetyHazard = IndustryDamageType(name: "Safety Hazard", severity: .critical, category: "Safety", description: "Immediate safety concern on site", aiDetectable: true)
        let codeViolation = IndustryDamageType(name: "Code Violation", severity: .high, category: "Compliance", description: "Work not meeting building code", aiDetectable: false)

        let damageTypes: [IndustryDamageType] = [
            constructionDefect,
            safetyHazard,
            codeViolation
        ]

        let reportSections = [
            ReportSection(title: "Project Overview", content: "Scope and timeline summary", order: 1, required: true),
            ReportSection(title: "Phase Documentation", content: "Progress photos by phase", order: 2, required: true),
            ReportSection(title: "Subcontractor Reports", content: "Documentation from all trades", order: 3, required: true),
            ReportSection(title: "Final Deliverables", content: "As-built documentation and warranties", order: 4, required: true)
        ]

        let reportTemplates = [
            ReportTemplate(name: "Multi-Phase Construction Report", description: "Complete project documentation across all phases", sections: reportSections, requiredPhotos: 50, includesMeasurements: true, includesMaterials: true, includesDamageAssessment: true, exportFormats: [.pdf, .json])
        ]

        return IndustryTemplate(industryType: .generalContracting, name: "General Contracting Projects", description: "Multi-phase project management with subcontractor coordination", checklistItems: checklistItems, aiDetectionCategories: aiDetectionCategories, materialTypes: materialTypes, damageTypes: damageTypes, reportTemplates: reportTemplates, measurementStandards: [.squareFeet, .cubicYards, .pieces, .linearFeet])
    }
}
