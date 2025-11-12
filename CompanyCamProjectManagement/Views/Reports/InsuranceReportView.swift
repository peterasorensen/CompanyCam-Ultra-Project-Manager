//
//  InsuranceReportView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI
import SwiftData

struct InsuranceReportView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var projects: [Project]

    @State private var selectedProject: Project?
    @State private var selectedPhotos: Set<UUID> = []
    @State private var damageDescription = ""
    @State private var estimatedCost: Double = 0
    @State private var showingPreview = false

    var damagePhotos: [Photo] {
        selectedProject?.photos.filter { $0.damageDetected } ?? []
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("Insurance Claim Report")
                        .font(.title2)
                        .fontWeight(.bold)

                    Text("Generate a comprehensive insurance claim with AI-detected damage")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding()

                // Project selection
                VStack(alignment: .leading, spacing: 12) {
                    Text("Select Project")
                        .font(.headline)
                        .padding(.horizontal)

                    Menu {
                        ForEach(projects) { project in
                            Button(project.name) {
                                selectedProject = project
                            }
                        }
                    } label: {
                        HStack {
                            Text(selectedProject?.name ?? "Choose a project")
                                .foregroundColor(selectedProject == nil ? .secondary : .primary)
                            Spacer()
                            Image(systemName: "chevron.down")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }
                }

                if let project = selectedProject {
                    // Damage photos
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Damage Photos")
                                .font(.headline)
                            Spacer()
                            Text("\(selectedPhotos.count) selected")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal)

                        if damagePhotos.isEmpty {
                            Text("No damage detected in project photos")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .padding()
                                .frame(maxWidth: .infinity)
                                .background(Color.orange.opacity(0.1))
                                .cornerRadius(12)
                                .padding(.horizontal)
                        } else {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(damagePhotos) { photo in
                                        DamagePhotoCard(
                                            photo: photo,
                                            isSelected: selectedPhotos.contains(photo.id),
                                            onToggle: {
                                                if selectedPhotos.contains(photo.id) {
                                                    selectedPhotos.remove(photo.id)
                                                } else {
                                                    selectedPhotos.insert(photo.id)
                                                }
                                            }
                                        )
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                    }

                    // Damage description
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Damage Description")
                            .font(.headline)
                            .padding(.horizontal)

                        TextEditor(text: $damageDescription)
                            .frame(height: 120)
                            .padding(8)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                            )
                            .padding(.horizontal)

                        Button {
                            generateAIDescription()
                        } label: {
                            HStack {
                                Image(systemName: "brain")
                                Text("Generate AI Description")
                            }
                            .font(.subheadline)
                            .foregroundColor(.blue)
                        }
                        .padding(.horizontal)
                    }

                    // Estimated cost
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Estimated Repair Cost")
                            .font(.headline)
                            .padding(.horizontal)

                        HStack {
                            Text("$")
                                .font(.title3)
                                .foregroundColor(.secondary)

                            TextField("0.00", value: $estimatedCost, format: .number)
                                .keyboardType(.decimalPad)
                                .font(.title3)
                        }
                        .padding()
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }

                    // Report summary
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Report Summary")
                            .font(.headline)
                            .padding(.horizontal)

                        VStack(spacing: 12) {
                            SummaryRow(label: "Project", value: project.name)
                            SummaryRow(label: "Client", value: project.clientName.isEmpty ? "Not specified" : project.clientName)
                            SummaryRow(label: "Photos Included", value: "\(selectedPhotos.count)")
                            SummaryRow(label: "Estimated Cost", value: "$\(Int(estimatedCost))")
                        }
                        .padding()
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }

                    // Generate button
                    Button {
                        showingPreview = true
                    } label: {
                        HStack {
                            Image(systemName: "doc.text.fill")
                            Text("Preview Report")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .cornerRadius(12)
                    }
                    .padding()
                    .disabled(selectedPhotos.isEmpty)
                }
            }
        }
        .navigationTitle("Insurance Report")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingPreview) {
            if let project = selectedProject {
                ReportPreviewView(
                    reportType: .insurance,
                    project: project,
                    selectedPhotos: Array(selectedPhotos),
                    description: damageDescription,
                    estimatedCost: estimatedCost
                )
            }
        }
    }

    private func generateAIDescription() {
        // Mock AI-generated description
        damageDescription = """
        Based on AI analysis of the selected photos, the following damage has been identified:

        • Hail impact damage across approximately 45 square feet of roofing surface
        • Multiple missing or damaged shingles requiring replacement
        • Potential water infiltration risk due to compromised roof integrity
        • Estimated affected area covers the north-facing slope

        Recommended action: Complete roof replacement in affected area to prevent further damage and ensure structural integrity.
        """
    }
}

struct DamagePhotoCard: View {
    let photo: Photo
    let isSelected: Bool
    let onToggle: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topTrailing) {
                // Photo placeholder
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: 150, height: 150)
                    .overlay(
                        Image(systemName: "photo")
                            .font(.largeTitle)
                            .foregroundColor(.gray)
                    )

                // Selection indicator
                Button(action: onToggle) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundColor(isSelected ? .blue : .white)
                        .background(
                            Circle()
                                .fill(isSelected ? Color.white : Color.black.opacity(0.3))
                                .frame(width: 30, height: 30)
                        )
                }
                .padding(8)

                // Damage badge
                VStack {
                    Spacer()
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption)
                        Text("Damage")
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.red)
                    .cornerRadius(6)
                    .padding(8)
                }
            }

            Text(photo.captureDate, style: .date)
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.top, 4)
        }
    }
}

struct SummaryRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
        }
    }
}

struct ReportPreviewView: View {
    let reportType: ReportType
    let project: Project
    let selectedPhotos: [UUID]
    let description: String
    let estimatedCost: Double

    @Environment(\.dismiss) private var dismiss
    @State private var isExporting = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Report header
                    VStack(alignment: .leading, spacing: 8) {
                        Text(reportType.title)
                            .font(.title)
                            .fontWeight(.bold)

                        Text("Generated: \(Date(), style: .date)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.blue.opacity(0.1))

                    // Project information
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Project Details")
                            .font(.headline)

                        DetailGrid(items: [
                            ("Project Name", project.name),
                            ("Client", project.clientName),
                            ("Address", project.address),
                            ("Industry", project.industry),
                            ("Date", project.createdDate.formatted(date: .long, time: .omitted))
                        ])
                    }
                    .padding()

                    // Photos section
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Documentation (\(selectedPhotos.count) photos)")
                            .font(.headline)

                        LazyVGrid(columns: [
                            GridItem(.adaptive(minimum: 100))
                        ], spacing: 12) {
                            ForEach(0..<selectedPhotos.count, id: \.self) { index in
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.gray.opacity(0.2))
                                    .aspectRatio(1, contentMode: .fit)
                                    .overlay(
                                        Image(systemName: "photo")
                                            .foregroundColor(.gray)
                                    )
                            }
                        }
                    }
                    .padding()

                    // Description
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Description")
                            .font(.headline)

                        Text(description)
                            .font(.body)
                            .foregroundColor(.secondary)
                    }
                    .padding()

                    // Cost
                    if estimatedCost > 0 {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Estimated Cost")
                                .font(.headline)

                            Text("$\(Int(estimatedCost))")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundColor(.blue)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.green.opacity(0.1))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button {
                            exportAsPDF()
                        } label: {
                            Label("Export as PDF", systemImage: "doc.fill")
                        }

                        Button {
                            shareReport()
                        } label: {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }

                        Button {
                            printReport()
                        } label: {
                            Label("Print", systemImage: "printer")
                        }
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
        }
    }

    private func exportAsPDF() {
        isExporting = true
        // PDF export logic would go here
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            isExporting = false
        }
    }

    private func shareReport() {
        // Share sheet logic
    }

    private func printReport() {
        // Print logic
    }
}

struct DetailGrid: View {
    let items: [(String, String)]

    var body: some View {
        VStack(spacing: 8) {
            ForEach(items, id: \.0) { item in
                HStack {
                    Text(item.0)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(item.1)
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(8)
    }
}

enum ReportType {
    case insurance
    case delivery
    case materials
    case projectSummary
    case roofingInspection
    case hvacMaintenance
    case solarInstallation

    var title: String {
        switch self {
        case .insurance: return "Insurance Claim Report"
        case .delivery: return "Delivery Confirmation Report"
        case .materials: return "Material Estimation Report"
        case .projectSummary: return "Project Summary Report"
        case .roofingInspection: return "Roofing Inspection Report"
        case .hvacMaintenance: return "HVAC Maintenance Report"
        case .solarInstallation: return "Solar Installation Report"
        }
    }
}

// Placeholder views for other report types
struct DeliveryConfirmationView: View {
    var body: some View {
        Text("Delivery Confirmation Report")
            .navigationTitle("Delivery Confirmation")
    }
}

struct MaterialEstimationView: View {
    var body: some View {
        Text("Material Estimation Report")
            .navigationTitle("Material Estimation")
    }
}

struct ProjectSummaryView: View {
    var body: some View {
        Text("Project Summary Report")
            .navigationTitle("Project Summary")
    }
}

struct RoofingInspectionReportView: View {
    var body: some View {
        Text("Roofing Inspection Report")
            .navigationTitle("Roofing Inspection")
    }
}

struct HVACMaintenanceReportView: View {
    var body: some View {
        Text("HVAC Maintenance Report")
            .navigationTitle("HVAC Maintenance")
    }
}

struct SolarInstallationReportView: View {
    var body: some View {
        Text("Solar Installation Report")
            .navigationTitle("Solar Installation")
    }
}

#Preview {
    NavigationStack {
        InsuranceReportView()
            .modelContainer(for: Project.self, inMemory: true)
    }
}
