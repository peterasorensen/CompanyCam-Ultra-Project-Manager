//
//  WorkflowManager.swift
//  CompanyCamProjectManagement
//
//  Manages industry-specific workflows and phase management
//

import Foundation

class WorkflowManager {

    // Create industry-specific workflows
    static func createWorkflowForIndustry(_ industryType: IndustryType) -> IndustryWorkflowData {
        switch industryType {
        case .roofing:
            return createRoofingWorkflow()
        case .restoration:
            return createRestorationWorkflow()
        case .hvac:
            return createHVACWorkflow()
        case .solar:
            return createSolarWorkflow()
        case .generalContracting:
            return createGeneralContractingWorkflow()
        default:
            return createDefaultWorkflow(for: industryType)
        }
    }

    // MARK: - Roofing Workflow
    private static func createRoofingWorkflow() -> IndustryWorkflowData {
        let template = RoofingTemplateGenerator.generate()

        let phases = [
            WorkflowPhase(
                name: "Initial Inspection",
                description: "Complete roof inspection and damage assessment",
                order: 1,
                checklistItems: Array(template.checklistItems.prefix(5)),
                requiredApprovals: ["Project Manager"],
                estimatedDuration: 1
            ),
            WorkflowPhase(
                name: "Material Procurement",
                description: "Order and receive materials",
                order: 2,
                checklistItems: [template.checklistItems[5]],
                requiredApprovals: [],
                estimatedDuration: 3
            ),
            WorkflowPhase(
                name: "Installation",
                description: "Complete roof installation",
                order: 3,
                checklistItems: Array(template.checklistItems.suffix(3)),
                requiredApprovals: ["Client", "Inspector"],
                estimatedDuration: 5
            )
        ]

        return IndustryWorkflowData(
            industryType: IndustryType.roofing,
            name: "Standard Roofing Project",
            description: "Complete roofing inspection through installation",
            phases: phases,
            estimatedDuration: 9,
            requiresApproval: true
        )
    }

    // MARK: - Restoration Workflow
    private static func createRestorationWorkflow() -> IndustryWorkflowData {
        let template = RestorationTemplateGenerator.generate()

        let phases = [
            WorkflowPhase(
                name: "Emergency Response",
                description: "Initial assessment and emergency mitigation",
                order: 1,
                checklistItems: Array(template.checklistItems.prefix(6)),
                requiredApprovals: ["Property Owner"],
                estimatedDuration: 1
            ),
            WorkflowPhase(
                name: "Drying & Monitoring",
                description: "Active drying and daily monitoring",
                order: 2,
                checklistItems: [template.checklistItems[8], template.checklistItems[9]],
                requiredApprovals: [],
                estimatedDuration: 5
            ),
            WorkflowPhase(
                name: "Restoration",
                description: "Complete restoration work",
                order: 3,
                checklistItems: Array(template.checklistItems.suffix(2)),
                requiredApprovals: ["Insurance Adjuster", "Property Owner"],
                estimatedDuration: 7
            )
        ]

        return IndustryWorkflowData(
            industryType: IndustryType.restoration,
            name: "Water Damage Restoration",
            description: "Emergency response through final restoration",
            phases: phases,
            estimatedDuration: 13,
            requiresApproval: true
        )
    }

    // MARK: - HVAC Workflow
    private static func createHVACWorkflow() -> IndustryWorkflowData {
        let template = HVACTemplateGenerator.generate()

        let phases = [
            WorkflowPhase(
                name: "System Assessment",
                description: "Complete HVAC system evaluation",
                order: 1,
                checklistItems: Array(template.checklistItems.prefix(4)),
                requiredApprovals: [],
                estimatedDuration: 1
            ),
            WorkflowPhase(
                name: "Maintenance Service",
                description: "Perform maintenance and repairs",
                order: 2,
                checklistItems: Array(template.checklistItems[4...9]),
                requiredApprovals: [],
                estimatedDuration: 1
            ),
            WorkflowPhase(
                name: "Testing & Verification",
                description: "System testing and efficiency verification",
                order: 3,
                checklistItems: Array(template.checklistItems.suffix(2)),
                requiredApprovals: ["Customer"],
                estimatedDuration: 1
            )
        ]

        return IndustryWorkflowData(
            industryType: IndustryType.hvac,
            name: "Seasonal HVAC Maintenance",
            description: "Complete seasonal maintenance service",
            phases: phases,
            estimatedDuration: 3,
            requiresApproval: false
        )
    }

    // MARK: - Solar Workflow
    private static func createSolarWorkflow() -> IndustryWorkflowData {
        let template = SolarTemplateGenerator.generate()

        let phases = [
            WorkflowPhase(
                name: "Site Assessment",
                description: "Solar potential and structural evaluation",
                order: 1,
                checklistItems: Array(template.checklistItems.prefix(5)),
                requiredApprovals: ["Homeowner"],
                estimatedDuration: 3
            ),
            WorkflowPhase(
                name: "Installation",
                description: "Mount panels and install equipment",
                order: 2,
                checklistItems: Array(template.checklistItems[5...9]),
                requiredApprovals: [],
                estimatedDuration: 5
            ),
            WorkflowPhase(
                name: "Commissioning",
                description: "System testing and activation",
                order: 3,
                checklistItems: Array(template.checklistItems.suffix(2)),
                requiredApprovals: ["Utility Company", "Inspector"],
                estimatedDuration: 2
            )
        ]

        return IndustryWorkflowData(
            industryType: IndustryType.solar,
            name: "Solar Panel Installation",
            description: "Complete solar installation project",
            phases: phases,
            estimatedDuration: 10,
            requiresApproval: true
        )
    }

    // MARK: - General Contracting Workflow
    private static func createGeneralContractingWorkflow() -> IndustryWorkflowData {
        let template = GeneralContractingTemplateGenerator.generate()

        let phases = [
            WorkflowPhase(
                name: "Pre-Construction",
                description: "Planning and site preparation",
                order: 1,
                checklistItems: [template.checklistItems[0], template.checklistItems[1]],
                requiredApprovals: ["Client", "Architect"],
                estimatedDuration: 7
            ),
            WorkflowPhase(
                name: "Foundation & Framing",
                description: "Foundation and structural framing",
                order: 2,
                checklistItems: [template.checklistItems[2], template.checklistItems[3]],
                requiredApprovals: ["Building Inspector"],
                estimatedDuration: 21
            ),
            WorkflowPhase(
                name: "Rough-Ins",
                description: "Mechanical, electrical, and plumbing rough-ins",
                order: 3,
                checklistItems: [template.checklistItems[4], template.checklistItems[6]],
                requiredApprovals: ["Building Inspector"],
                estimatedDuration: 14
            ),
            WorkflowPhase(
                name: "Finishing",
                description: "Interior finishing work",
                order: 4,
                checklistItems: [template.checklistItems[5]],
                requiredApprovals: [],
                estimatedDuration: 28
            ),
            WorkflowPhase(
                name: "Final Inspection & Closeout",
                description: "Final inspections and punch list",
                order: 5,
                checklistItems: Array(template.checklistItems.suffix(2)),
                requiredApprovals: ["Building Inspector", "Client"],
                estimatedDuration: 7
            )
        ]

        return IndustryWorkflowData(
            industryType: IndustryType.generalContracting,
            name: "Multi-Phase Construction Project",
            description: "Complete construction project from start to finish",
            phases: phases,
            estimatedDuration: 77,
            requiresApproval: true
        )
    }

    // MARK: - Default Workflow
    private static func createDefaultWorkflow(for industryType: IndustryType) -> IndustryWorkflowData {
        let template = IndustryTemplateFactory.createTemplate(for: industryType)

        let midpoint = template.checklistItems.count / 2

        let phases = [
            WorkflowPhase(
                name: "Assessment & Planning",
                description: "Initial assessment and project planning",
                order: 1,
                checklistItems: Array(template.checklistItems.prefix(midpoint)),
                requiredApprovals: [],
                estimatedDuration: 2
            ),
            WorkflowPhase(
                name: "Execution & Completion",
                description: "Complete project work and final verification",
                order: 2,
                checklistItems: Array(template.checklistItems.suffix(template.checklistItems.count - midpoint)),
                requiredApprovals: ["Customer"],
                estimatedDuration: 3
            )
        ]

        return IndustryWorkflowData(
            industryType: industryType,
            name: "\(industryType.rawValue) Project",
            description: "Standard \(industryType.rawValue.lowercased()) workflow",
            phases: phases,
            estimatedDuration: 5,
            requiresApproval: false
        )
    }

    // MARK: - Workflow Utilities
    static func getAllWorkflows() -> [IndustryWorkflowData] {
        return IndustryType.allCases.map { createWorkflowForIndustry($0) }
    }

    static func getWorkflowSummary(for workflow: IndustryWorkflowData) -> String {
        """
        Workflow: \(workflow.name)
        Industry: \(workflow.industryType.rawValue)
        Description: \(workflow.description)
        Estimated Duration: \(workflow.estimatedDuration) days
        Total Phases: \(workflow.phases.count)
        Requires Approval: \(workflow.requiresApproval ? "Yes" : "No")

        Phases:
        \(workflow.phases.map { "  - \($0.name) (\($0.estimatedDuration) days)" }.joined(separator: "\n"))
        """
    }
}
