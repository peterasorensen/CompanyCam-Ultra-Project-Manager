//
//  IndustryTemplateFactory.swift
//  CompanyCamProjectManagement
//
//  Factory for creating industry-specific templates
//

import Foundation

class IndustryTemplateFactory {
    static func createTemplate(for industry: IndustryType) -> IndustryTemplate {
        switch industry {
        case .roofing:
            return RoofingTemplateGenerator.generate()
        case .restoration:
            return RestorationTemplateGenerator.generate()
        case .hvac:
            return HVACTemplateGenerator.generate()
        case .solar:
            return SolarTemplateGenerator.generate()
        case .landscaping:
            return LandscapingTemplateGenerator.generate()
        case .generalContracting:
            return GeneralContractingTemplateGenerator.generate()
        case .distribution:
            return DistributionTemplateGenerator.generate()
        case .electrical:
            return ElectricalTemplateGenerator.generate()
        case .exteriors:
            return ExteriorsTemplateGenerator.generate()
        case .fencing:
            return FencingTemplateGenerator.generate()
        case .flooring:
            return FlooringTemplateGenerator.generate()
        case .painting:
            return PaintingTemplateGenerator.generate()
        case .plumbing:
            return PlumbingTemplateGenerator.generate()
        case .poolBuilding:
            return PoolBuildingTemplateGenerator.generate()
        case .propertyManagement:
            return PropertyManagementTemplateGenerator.generate()
        case .security:
            return SecurityTemplateGenerator.generate()
        case .signInstallation:
            return SignInstallationTemplateGenerator.generate()
        case .stone:
            return StoneTemplateGenerator.generate()
        case .windowsAndDoors:
            return WindowsAndDoorsTemplateGenerator.generate()
        }
    }

    static func getAllTemplates() -> [IndustryTemplate] {
        return IndustryType.allCases.map { createTemplate(for: $0) }
    }

    // TODO: Implement JSON export/import for IndustryTemplate
    // static func exportTemplateToJSON(_ template: IndustryTemplate, to path: String) throws {
    //     let encoder = JSONEncoder()
    //     encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    //     encoder.dateEncodingStrategy = .iso8601
    //     let data = try encoder.encode(template)
    //     try data.write(to: URL(fileURLWithPath: path))
    // }

    // static func loadTemplateFromJSON(from path: String) throws -> IndustryTemplate {
    //     let data = try Data(contentsOf: URL(fileURLWithPath: path))
    //     let decoder = JSONDecoder()
    //     decoder.dateDecodingStrategy = .iso8601
    //     return try decoder.decode(IndustryTemplate.self, from: data)
    // }
}
