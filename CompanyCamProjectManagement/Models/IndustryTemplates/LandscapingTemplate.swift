//
//  LandscapingTemplate.swift
//  CompanyCamProjectManagement
//
//  Landscaping industry template with project planning, material sizing, and seasonal maintenance
//

import Foundation

struct LandscapingTemplateGenerator {
    static func generate() -> IndustryTemplate {
        let checklistItems = [
            IndustryChecklistItem(title: "Site Survey", description: "Measure and document property dimensions", category: "Planning", required: true, aiAssisted: true, estimatedDuration: 60, photoRequired: true),
            IndustryChecklistItem(title: "Soil Analysis", description: "Test soil composition and drainage", category: "Assessment", required: true, estimatedDuration: 30, photoRequired: true),
            IndustryChecklistItem(title: "Existing Vegetation Inventory", description: "Document all existing plants and trees", category: "Assessment", required: true, aiAssisted: true, estimatedDuration: 45, photoRequired: true),
            IndustryChecklistItem(title: "Grading Assessment", description: "Check slopes and drainage patterns", category: "Assessment", required: true, estimatedDuration: 40, photoRequired: true),
            IndustryChecklistItem(title: "Material Volume Calculation", description: "Calculate mulch, gravel, and soil volumes needed", category: "Planning", required: true, aiAssisted: true, estimatedDuration: 30),
            IndustryChecklistItem(title: "Plant Selection", description: "Choose appropriate plants for site conditions", category: "Design", required: true, estimatedDuration: 45, photoRequired: true),
            IndustryChecklistItem(title: "Irrigation Planning", description: "Design irrigation system layout", category: "Design", required: false, estimatedDuration: 60, photoRequired: true),
            IndustryChecklistItem(title: "Hardscape Installation", description: "Install patios, walkways, or retaining walls", category: "Installation", required: false, estimatedDuration: 480, photoRequired: true, videoRequired: true),
            IndustryChecklistItem(title: "Planting Installation", description: "Plant trees, shrubs, and perennials", category: "Installation", required: true, estimatedDuration: 240, photoRequired: true),
            IndustryChecklistItem(title: "Mulch Application", description: "Apply mulch to specified areas", category: "Installation", required: true, aiAssisted: true, estimatedDuration: 120, photoRequired: true),
            IndustryChecklistItem(title: "Final Grading", description: "Complete final grading and cleanup", category: "Finishing", required: true, estimatedDuration: 180, photoRequired: true),
            IndustryChecklistItem(title: "Seasonal Maintenance Plan", description: "Create maintenance schedule for client", category: "Maintenance", required: true, estimatedDuration: 30)
        ]

        let aiDetectionCategories = [
            AIDetectionCategory(name: "Area Measurement", modelType: .measurementEstimation, confidence: 0.86, tags: ["lawn", "bed", "area", "measurement"], autoTag: true),
            AIDetectionCategory(name: "Plant Identification", modelType: .objectDetection, confidence: 0.83, tags: ["plant", "tree", "shrub", "flower"], autoTag: true),
            AIDetectionCategory(name: "Mulch Coverage Estimation", modelType: .measurementEstimation, confidence: 0.84, tags: ["mulch", "coverage", "volume"], autoTag: true),
            AIDetectionCategory(name: "Hardscape Detection", modelType: .objectDetection, confidence: 0.88, tags: ["patio", "walkway", "wall", "hardscape"], autoTag: true),
            AIDetectionCategory(name: "Weed Detection", modelType: .damageIdentification, confidence: 0.79, tags: ["weed", "invasive", "unwanted"], autoTag: true)
        ]

        let materialTypes = [
            IndustryMaterialType(name: "Mulch", category: "Ground Cover", unit: .cubicYards, estimationMethod: .volume, aiDetectable: true),
            IndustryMaterialType(name: "Topsoil", category: "Soil", unit: .cubicYards, estimationMethod: .volume, aiDetectable: true),
            IndustryMaterialType(name: "Gravel", category: "Ground Cover", unit: .cubicYards, estimationMethod: .volume, aiDetectable: true),
            IndustryMaterialType(name: "Plants/Shrubs", category: "Vegetation", unit: .units, estimationMethod: .count, aiDetectable: true),
            IndustryMaterialType(name: "Trees", category: "Vegetation", unit: .units, estimationMethod: .count, aiDetectable: true),
            IndustryMaterialType(name: "Pavers", category: "Hardscape", unit: .squareFeet, estimationMethod: .area, aiDetectable: false),
            IndustryMaterialType(name: "Landscape Fabric", category: "Installation", unit: .squareFeet, estimationMethod: .area, aiDetectable: false),
            IndustryMaterialType(name: "Fertilizer", category: "Maintenance", unit: .pounds, estimationMethod: .weight, aiDetectable: false)
        ]

        let damageTypes = [
            IndustryDamageType(name: "Disease", severity: .high, category: "Plant Health", description: "Plant disease affecting vegetation", aiDetectable: true),
            IndustryDamageType(name: "Pest Infestation", severity: .medium, category: "Plant Health", description: "Insect or pest damage to plants", aiDetectable: true),
            IndustryDamageType(name: "Drought Stress", severity: .medium, category: "Environmental", description: "Water stress affecting plant health", aiDetectable: true),
            IndustryDamageType(name: "Poor Drainage", severity: .medium, category: "Site Condition", description: "Standing water or drainage issues", aiDetectable: true),
            IndustryDamageType(name: "Erosion", severity: .high, category: "Site Condition", description: "Soil erosion affecting landscape", aiDetectable: true)
        ]

        let reportSections = [
            ReportSection(title: "Site Analysis", content: "Current conditions and measurements", order: 1, required: true),
            ReportSection(title: "Design Plan", content: "Proposed landscape design with materials", order: 2, required: true),
            ReportSection(title: "Installation Documentation", content: "Photo documentation of work completed", order: 3, required: true),
            ReportSection(title: "Maintenance Schedule", content: "Seasonal maintenance recommendations", order: 4, required: true)
        ]

        let reportTemplates = [
            ReportTemplate(name: "Landscape Installation Report", description: "Complete landscaping project documentation", sections: reportSections, requiredPhotos: 15, includesMeasurements: true, includesMaterials: true, includesDamageAssessment: false, exportFormats: [.pdf, .json])
        ]

        return IndustryTemplate(industryType: IndustryType.landscaping, name: "Landscaping & Maintenance", description: "Comprehensive landscaping template for project planning, material sizing, and seasonal maintenance", checklistItems: checklistItems, aiDetectionCategories: aiDetectionCategories, materialTypes: materialTypes, damageTypes: damageTypes, reportTemplates: reportTemplates, measurementStandards: [.squareFeet, .cubicYards, .units])
    }
}
