//
//  TemplateExporter.swift
//  CompanyCamProjectManagement
//
//  Utility for exporting industry templates to JSON and generating summaries
//

import Foundation

class TemplateExporter {

    static func exportAllTemplatesToJSON(basePath: String) throws {
        // TODO: Re-implement template export when IndustryTemplate supports Codable
        print("Template export not currently implemented")
        // let templates = IndustryTemplateFactory.getAllTemplates()
        //
        // for template in templates {
        //     let filename = "\(template.industryType.rawValue.replacingOccurrences(of: " ", with: ""))Template.json"
        //     let path = "\(basePath)/\(filename)"
        //     try IndustryTemplateFactory.exportTemplateToJSON(template, to: path)
        //     print("Exported: \(filename)")
        // }
    }

    static func generateTemplatesSummary() -> String {
        let templates = IndustryTemplateFactory.getAllTemplates()
        var summary = """
        # CompanyCam Industry Templates Summary

        Generated: \(Date())
        Total Industries: \(templates.count)

        ---

        """

        for template in templates.sorted(by: { $0.industryType.rawValue < $1.industryType.rawValue }) {
            summary += """

            ## \(template.industryType.rawValue)

            **Description:** \(template.description)

            ### Key Features
            - **Checklist Items:** \(template.checklistItems.count)
            - **AI Detection Categories:** \(template.aiDetectionCategories.count)
            - **Material Types:** \(template.materialTypes.count)
            - **Damage Types:** \(template.damageTypes.count)
            - **Report Templates:** \(template.reportTemplates.count)
            - **Measurement Standards:** \(template.measurementStandards.map { $0.rawValue }.joined(separator: ", "))

            ### Checklist Items
            """

            for (index, item) in template.checklistItems.enumerated() {
                summary += "\n\(index + 1). **\(item.title)** (\(item.category))"
                if item.aiAssisted {
                    summary += " [AI-Assisted]"
                }
                if item.photoRequired {
                    summary += " [Photo Required]"
                }
            }

            summary += "\n\n### AI Detection Capabilities\n"
            for category in template.aiDetectionCategories {
                summary += "- **\(category.name)** (\(category.modelType.rawValue)) - Confidence: \(Int(category.confidence * 100))%\n"
            }

            summary += "\n### Material Types\n"
            for material in template.materialTypes {
                let aiIndicator = material.aiDetectable ? " [AI Detectable]" : ""
                summary += "- **\(material.name)** (\(material.category)) - Unit: \(material.unit.rawValue)\(aiIndicator)\n"
            }

            summary += "\n### Common Issues/Damage Types\n"
            for damage in template.damageTypes {
                let aiIndicator = damage.aiDetectable ? " [AI Detectable]" : ""
                summary += "- **\(damage.name)** (Severity: \(damage.severity.rawValue))\(aiIndicator)\n"
                summary += "  - \(damage.description)\n"
            }

            summary += "\n### Report Templates\n"
            for report in template.reportTemplates {
                summary += "- **\(report.name)**: \(report.description)\n"
                summary += "  - Required Photos: \(report.requiredPhotos)\n"
                summary += "  - Export Formats: \(report.exportFormats.map { $0.rawValue }.joined(separator: ", "))\n"
            }

            summary += "\n---\n"
        }

        return summary
    }

    static func generateQuickReferenceTable() -> String {
        let templates = IndustryTemplateFactory.getAllTemplates()

        var table = """
        # Industry Templates Quick Reference

        | Industry | Checklist Items | AI Categories | Materials | Damage Types | Reports |
        |----------|----------------|---------------|-----------|--------------|---------|

        """

        for template in templates.sorted(by: { $0.industryType.rawValue < $1.industryType.rawValue }) {
            table += "| \(template.industryType.rawValue) | \(template.checklistItems.count) | \(template.aiDetectionCategories.count) | \(template.materialTypes.count) | \(template.damageTypes.count) | \(template.reportTemplates.count) |\n"
        }

        return table
    }

    static func getTemplateStatistics() -> [String: Any] {
        let templates = IndustryTemplateFactory.getAllTemplates()

        let totalChecklistItems = templates.reduce(0) { $0 + $1.checklistItems.count }
        let totalAICategories = templates.reduce(0) { $0 + $1.aiDetectionCategories.count }
        let totalMaterials = templates.reduce(0) { $0 + $1.materialTypes.count }
        let totalDamageTypes = templates.reduce(0) { $0 + $1.damageTypes.count }
        let totalReports = templates.reduce(0) { $0 + $1.reportTemplates.count }

        let aiAssistedItems = templates.reduce(0) { total, template in
            total + template.checklistItems.filter { $0.aiAssisted }.count
        }

        let aiDetectableMaterials = templates.reduce(0) { total, template in
            total + template.materialTypes.filter { $0.aiDetectable }.count
        }

        let aiDetectableDamage = templates.reduce(0) { total, template in
            total + template.damageTypes.filter { $0.aiDetectable }.count
        }

        return [
            "totalIndustries": templates.count,
            "totalChecklistItems": totalChecklistItems,
            "totalAICategories": totalAICategories,
            "totalMaterialTypes": totalMaterials,
            "totalDamageTypes": totalDamageTypes,
            "totalReportTemplates": totalReports,
            "aiAssistedChecklistItems": aiAssistedItems,
            "aiDetectableMaterials": aiDetectableMaterials,
            "aiDetectableDamageTypes": aiDetectableDamage,
            "averageChecklistItemsPerIndustry": totalChecklistItems / templates.count,
            "averageAICategoriesPerIndustry": totalAICategories / templates.count
        ]
    }

    static func printStatistics() {
        let stats = getTemplateStatistics()
        print("""

        ╔══════════════════════════════════════════════════════╗
        ║   CompanyCam Industry Templates - Statistics        ║
        ╚══════════════════════════════════════════════════════╝

        Total Industries: \(stats["totalIndustries"] ?? 0)

        Template Components:
        • Total Checklist Items: \(stats["totalChecklistItems"] ?? 0)
        • Total AI Detection Categories: \(stats["totalAICategories"] ?? 0)
        • Total Material Types: \(stats["totalMaterialTypes"] ?? 0)
        • Total Damage Types: \(stats["totalDamageTypes"] ?? 0)
        • Total Report Templates: \(stats["totalReportTemplates"] ?? 0)

        AI-Powered Features:
        • AI-Assisted Checklist Items: \(stats["aiAssistedChecklistItems"] ?? 0)
        • AI-Detectable Materials: \(stats["aiDetectableMaterials"] ?? 0)
        • AI-Detectable Damage Types: \(stats["aiDetectableDamageTypes"] ?? 0)

        Averages per Industry:
        • Checklist Items: \(stats["averageChecklistItemsPerIndustry"] ?? 0)
        • AI Categories: \(stats["averageAICategoriesPerIndustry"] ?? 0)

        """)
    }
}
