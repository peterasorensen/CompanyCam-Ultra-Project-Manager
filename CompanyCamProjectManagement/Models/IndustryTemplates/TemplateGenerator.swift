//
//  TemplateGenerator.swift
//  CompanyCamProjectManagement
//
//  Main generator for creating all industry templates, JSON configs, and documentation
//

import Foundation

class TemplateGenerator {

    static func generateAllTemplates() {
        print("🚀 Starting CompanyCam Industry Template Generation...\n")

        // Generate all templates
        let templates = IndustryTemplateFactory.getAllTemplates()
        print("✅ Generated \(templates.count) industry templates\n")

        // Export to JSON
        let resourcesPath = "/Users/Apple/workspace/gauntlet/CompanyCamProjectManagement/CompanyCamProjectManagement/Resources/IndustryConfigs"

        do {
            try TemplateExporter.exportAllTemplatesToJSON(basePath: resourcesPath)
            print("\n✅ Exported all templates to JSON\n")
        } catch {
            print("❌ Error exporting templates: \(error)\n")
        }

        // Generate summary
        let summary = TemplateExporter.generateTemplatesSummary()
        let summaryPath = "/Users/Apple/workspace/gauntlet/CompanyCamProjectManagement/IndustryTemplatesSummary.md"

        do {
            try summary.write(toFile: summaryPath, atomically: true, encoding: .utf8)
            print("✅ Generated summary document at: \(summaryPath)\n")
        } catch {
            print("❌ Error writing summary: \(error)\n")
        }

        // Generate quick reference
        let quickRef = TemplateExporter.generateQuickReferenceTable()
        let quickRefPath = "/Users/Apple/workspace/gauntlet/CompanyCamProjectManagement/IndustryTemplatesQuickReference.md"

        do {
            try quickRef.write(toFile: quickRefPath, atomically: true, encoding: .utf8)
            print("✅ Generated quick reference at: \(quickRefPath)\n")
        } catch {
            print("❌ Error writing quick reference: \(error)\n")
        }

        // Print statistics
        TemplateExporter.printStatistics()

        print("✨ Template generation complete!\n")
    }
}

// Uncomment to run:
// TemplateGenerator.generateAllTemplates()
