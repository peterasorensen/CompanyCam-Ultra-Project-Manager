//
//  IndustryWorkflowsView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI

struct IndustryWorkflowsView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Industry Workflows")
                            .font(.title2)
                            .fontWeight(.bold)

                        Text("Pre-configured workflows optimized for your industry")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()

                    // Main industries
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Main Industries")
                            .font(.headline)
                            .padding(.horizontal)

                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 16) {
                            WorkflowCard(
                                title: "Roofing",
                                icon: "house.fill",
                                color: .red,
                                workflow: .roofing
                            )

                            WorkflowCard(
                                title: "HVAC",
                                icon: "wind",
                                color: .blue,
                                workflow: .hvac
                            )

                            WorkflowCard(
                                title: "Solar",
                                icon: "sun.max.fill",
                                color: .yellow,
                                workflow: .solar
                            )

                            WorkflowCard(
                                title: "Landscaping",
                                icon: "leaf.fill",
                                color: .green,
                                workflow: .landscaping
                            )

                            WorkflowCard(
                                title: "Restoration",
                                icon: "wrench.and.screwdriver.fill",
                                color: .orange,
                                workflow: .restoration
                            )

                            WorkflowCard(
                                title: "General",
                                icon: "hammer.fill",
                                color: .gray,
                                workflow: .generalContracting
                            )
                        }
                        .padding(.horizontal)
                    }

                    // Quick actions
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Quick Actions")
                            .font(.headline)
                            .padding(.horizontal)

                        VStack(spacing: 12) {
                            QuickActionRow(
                                icon: "camera.fill",
                                title: "Start Inspection",
                                description: "Begin a new inspection with photos",
                                color: .blue
                            )

                            QuickActionRow(
                                icon: "checklist",
                                title: "Create Checklist",
                                description: "Start from industry template",
                                color: .green
                            )

                            QuickActionRow(
                                icon: "doc.text.fill",
                                title: "Generate Report",
                                description: "Create industry-specific report",
                                color: .purple
                            )
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Workflows")
        }
    }
}

struct WorkflowCard: View {
    let title: String
    let icon: String
    let color: Color
    let workflow: IndustryWorkflow

    var body: some View {
        NavigationLink(destination: WorkflowDetailView(workflow: workflow)) {
            VStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 40))
                    .foregroundColor(color)
                    .frame(height: 60)

                Text(title)
                    .font(.headline)
                    .foregroundColor(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(color.opacity(0.1))
            .cornerRadius(16)
        }
    }
}

struct QuickActionRow: View {
    let icon: String
    let title: String
    let description: String
    let color: Color

    var body: some View {
        Button {
            // Perform action
        } label: {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)
                    .frame(width: 50, height: 50)
                    .background(color.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .foregroundColor(.primary)

                    Text(description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color.gray.opacity(0.05))
            .cornerRadius(12)
        }
    }
}

struct WorkflowDetailView: View {
    let workflow: IndustryWorkflow

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: workflow.icon)
                            .font(.largeTitle)
                            .foregroundColor(Color(workflow.color))

                        VStack(alignment: .leading, spacing: 4) {
                            Text(workflow.title)
                                .font(.title)
                                .fontWeight(.bold)

                            Text(workflow.subtitle)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(workflow.color).opacity(0.1))

                // Key features
                VStack(alignment: .leading, spacing: 16) {
                    Text("Key Features")
                        .font(.headline)
                        .padding(.horizontal)

                    VStack(spacing: 12) {
                        ForEach(workflow.keyFeatures, id: \.self) { feature in
                            HStack(spacing: 12) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)

                                Text(feature)
                                    .font(.subheadline)

                                Spacer()
                            }
                            .padding()
                            .background(Color.gray.opacity(0.05))
                            .cornerRadius(8)
                        }
                    }
                    .padding(.horizontal)
                }

                // Workflow steps
                VStack(alignment: .leading, spacing: 16) {
                    Text("Workflow Steps")
                        .font(.headline)
                        .padding(.horizontal)

                    VStack(spacing: 16) {
                        ForEach(Array(workflow.steps.enumerated()), id: \.offset) { index, step in
                            WorkflowStepRow(
                                stepNumber: index + 1,
                                title: step.title,
                                description: step.description,
                                icon: step.icon
                            )
                        }
                    }
                    .padding(.horizontal)
                }

                // Start workflow button
                Button {
                    // Start workflow
                } label: {
                    HStack {
                        Image(systemName: "play.fill")
                        Text("Start \(workflow.title) Workflow")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color(workflow.color))
                    .cornerRadius(12)
                }
                .padding()
            }
        }
        .navigationTitle(workflow.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct WorkflowStepRow: View {
    let stepNumber: Int
    let title: String
    let description: String
    let icon: String

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // Step number
            ZStack {
                Circle()
                    .fill(Color.blue)
                    .frame(width: 40, height: 40)

                Text("\(stepNumber)")
                    .font(.headline)
                    .foregroundColor(.white)
            }

            // Content
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: icon)
                        .foregroundColor(.blue)

                    Text(title)
                        .font(.headline)
                }

                Text(description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(12)
    }
}

enum IndustryWorkflow {
    case roofing
    case hvac
    case solar
    case landscaping
    case restoration
    case generalContracting

    var title: String {
        switch self {
        case .roofing: return "Roofing Inspection"
        case .hvac: return "HVAC Maintenance"
        case .solar: return "Solar Installation"
        case .landscaping: return "Landscaping Project"
        case .restoration: return "Restoration Documentation"
        case .generalContracting: return "General Contracting"
        }
    }

    var subtitle: String {
        switch self {
        case .roofing: return "Complete roof assessment workflow"
        case .hvac: return "System maintenance and inspection"
        case .solar: return "Solar panel installation tracking"
        case .landscaping: return "Landscape project planning"
        case .restoration: return "Damage documentation and restoration"
        case .generalContracting: return "General construction workflow"
        }
    }

    var icon: String {
        switch self {
        case .roofing: return "house.fill"
        case .hvac: return "wind"
        case .solar: return "sun.max.fill"
        case .landscaping: return "leaf.fill"
        case .restoration: return "wrench.and.screwdriver.fill"
        case .generalContracting: return "hammer.fill"
        }
    }

    var color: String {
        switch self {
        case .roofing: return "red"
        case .hvac: return "blue"
        case .solar: return "yellow"
        case .landscaping: return "green"
        case .restoration: return "orange"
        case .generalContracting: return "gray"
        }
    }

    var keyFeatures: [String] {
        switch self {
        case .roofing:
            return [
                "AI-powered damage detection",
                "Hail impact identification",
                "Automated measurement tools",
                "Insurance report generation"
            ]
        case .hvac:
            return [
                "Equipment inspection checklist",
                "Maintenance history tracking",
                "Performance diagnostics",
                "Service report generation"
            ]
        case .solar:
            return [
                "Panel layout planning",
                "Installation progress tracking",
                "System performance monitoring",
                "Electrical compliance documentation"
            ]
        case .landscaping:
            return [
                "Site measurement tools",
                "Material quantity estimation",
                "Plant identification",
                "Before/after photo comparison"
            ]
        case .restoration:
            return [
                "Damage assessment and documentation",
                "Moisture level tracking",
                "Material restoration planning",
                "Insurance coordination"
            ]
        case .generalContracting:
            return [
                "Daily progress documentation",
                "Safety compliance checklist",
                "Material delivery verification",
                "Client communication tools"
            ]
        }
    }

    var steps: [WorkflowStep] {
        switch self {
        case .roofing:
            return [
                WorkflowStep(
                    title: "Initial Assessment",
                    description: "Capture photos of entire roof area",
                    icon: "camera.fill"
                ),
                WorkflowStep(
                    title: "Damage Detection",
                    description: "AI analyzes photos for damage",
                    icon: "brain"
                ),
                WorkflowStep(
                    title: "Documentation",
                    description: "Complete inspection checklist",
                    icon: "checklist"
                ),
                WorkflowStep(
                    title: "Generate Report",
                    description: "Create insurance claim report",
                    icon: "doc.text.fill"
                )
            ]
        case .hvac:
            return [
                WorkflowStep(
                    title: "Equipment Inspection",
                    description: "Inspect HVAC components",
                    icon: "magnifyingglass"
                ),
                WorkflowStep(
                    title: "Maintenance Tasks",
                    description: "Complete maintenance checklist",
                    icon: "checklist"
                ),
                WorkflowStep(
                    title: "Performance Test",
                    description: "Test system performance",
                    icon: "gauge"
                ),
                WorkflowStep(
                    title: "Service Report",
                    description: "Generate maintenance report",
                    icon: "doc.text.fill"
                )
            ]
        case .solar:
            return [
                WorkflowStep(
                    title: "Site Survey",
                    description: "Assess installation location",
                    icon: "location.fill"
                ),
                WorkflowStep(
                    title: "Installation",
                    description: "Document panel installation",
                    icon: "hammer.fill"
                ),
                WorkflowStep(
                    title: "Electrical Connection",
                    description: "Wire and connect system",
                    icon: "bolt.fill"
                ),
                WorkflowStep(
                    title: "System Testing",
                    description: "Verify system operation",
                    icon: "checkmark.circle.fill"
                )
            ]
        case .landscaping:
            return [
                WorkflowStep(
                    title: "Site Measurement",
                    description: "Measure project area",
                    icon: "ruler.fill"
                ),
                WorkflowStep(
                    title: "Design Planning",
                    description: "Plan landscape layout",
                    icon: "pencil.and.outline"
                ),
                WorkflowStep(
                    title: "Material Estimation",
                    description: "Calculate material needs",
                    icon: "cube.fill"
                ),
                WorkflowStep(
                    title: "Implementation",
                    description: "Document installation process",
                    icon: "photo.fill"
                )
            ]
        case .restoration:
            return [
                WorkflowStep(
                    title: "Damage Assessment",
                    description: "Document all damage",
                    icon: "exclamationmark.triangle.fill"
                ),
                WorkflowStep(
                    title: "Moisture Testing",
                    description: "Check moisture levels",
                    icon: "drop.fill"
                ),
                WorkflowStep(
                    title: "Restoration Plan",
                    description: "Create restoration strategy",
                    icon: "list.bullet"
                ),
                WorkflowStep(
                    title: "Progress Tracking",
                    description: "Document restoration work",
                    icon: "camera.fill"
                )
            ]
        case .generalContracting:
            return [
                WorkflowStep(
                    title: "Site Setup",
                    description: "Initial site documentation",
                    icon: "photo.fill"
                ),
                WorkflowStep(
                    title: "Daily Progress",
                    description: "Document work completed",
                    icon: "checklist"
                ),
                WorkflowStep(
                    title: "Quality Control",
                    description: "Inspection and verification",
                    icon: "checkmark.seal.fill"
                ),
                WorkflowStep(
                    title: "Client Approval",
                    description: "Final walkthrough and sign-off",
                    icon: "person.fill.checkmark"
                )
            ]
        }
    }
}

struct WorkflowStep {
    let title: String
    let description: String
    let icon: String
}

#Preview {
    IndustryWorkflowsView()
}
