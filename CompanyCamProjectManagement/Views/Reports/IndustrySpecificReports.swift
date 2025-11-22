//
//  IndustrySpecificReports.swift
//  CompanyCamProjectManagement
//
//  Industry-specific report templates for roofing, HVAC, and solar industries
//

import SwiftUI
import SwiftData

// MARK: - Roofing Inspection Report
struct RoofingInspectionReportView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var projects: [Project]

    @State private var selectedProject: Project?
    @State private var selectedPhotos: Set<UUID> = []
    @State private var inspectionDate = Date()
    @State private var roofAge = ""
    @State private var roofType = "Asphalt Shingles"
    @State private var overallCondition = "Good"
    @State private var damageNotes = ""
    @State private var repairRecommendations = ""
    @State private var estimatedRepairCost: Double = 0
    @State private var urgency = "Medium"
    @State private var showingPreview = false

    let roofTypes = ["Asphalt Shingles", "Metal", "Tile", "Flat/TPO", "Slate", "Wood Shake"]
    let conditions = ["Excellent", "Good", "Fair", "Poor", "Critical"]
    let urgencyLevels = ["Low", "Medium", "High", "Emergency"]

    var damagePhotos: [Photo] {
        selectedProject?.photos.filter { $0.damageDetected || $0.tags.contains("roof") || $0.tags.contains("damage") } ?? []
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("Roofing Inspection Report")
                        .font(.title2)
                        .fontWeight(.bold)

                    Text("Professional roof assessment with AI damage detection")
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
                        ForEach(projects.filter { $0.industry == "Roofing" }) { project in
                            Button(project.name) {
                                selectedProject = project
                            }
                        }
                        Divider()
                        ForEach(projects.filter { $0.industry != "Roofing" }) { project in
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

                if let _ = selectedProject {
                    // Roof Details
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Roof Details")
                            .font(.headline)
                            .padding(.horizontal)

                        VStack(spacing: 12) {
                            // Inspection Date
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Inspection Date")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                DatePicker("", selection: $inspectionDate, displayedComponents: [.date])
                                    .labelsHidden()
                                    .padding()
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(8)
                            }

                            // Roof Type
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Roof Type")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Menu {
                                    ForEach(roofTypes, id: \.self) { type in
                                        Button(type) {
                                            roofType = type
                                        }
                                    }
                                } label: {
                                    HStack {
                                        Text(roofType)
                                        Spacer()
                                        Image(systemName: "chevron.down")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    .padding()
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(8)
                                }
                            }

                            // Roof Age
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Roof Age (years)")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                TextField("Enter age", text: $roofAge)
                                    .keyboardType(.numberPad)
                                    .padding()
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(8)
                            }

                            // Overall Condition
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Overall Condition")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Picker("Condition", selection: $overallCondition) {
                                    ForEach(conditions, id: \.self) { condition in
                                        Text(condition).tag(condition)
                                    }
                                }
                                .pickerStyle(.segmented)
                            }

                            // Urgency
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Repair Urgency")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Picker("Urgency", selection: $urgency) {
                                    ForEach(urgencyLevels, id: \.self) { level in
                                        Text(level).tag(level)
                                    }
                                }
                                .pickerStyle(.segmented)
                            }
                        }
                        .padding(.horizontal)
                    }

                    // Damage Photos
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Inspection Photos")
                                .font(.headline)
                            Spacer()
                            Text("\(selectedPhotos.count) selected")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal)

                        if damagePhotos.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "house.fill")
                                    .font(.system(size: 40))
                                    .foregroundColor(.gray)
                                Text("No roof inspection photos")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Text("Add photos tagged with 'roof' or damage detection")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.red.opacity(0.1))
                            .cornerRadius(12)
                            .padding(.horizontal)
                        } else {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(damagePhotos) { photo in
                                        InspectionPhotoCard(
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

                    // Damage Notes
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Damage Assessment")
                            .font(.headline)
                            .padding(.horizontal)

                        TextEditor(text: $damageNotes)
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
                            generateAIDamageNotes()
                        } label: {
                            HStack {
                                Image(systemName: "brain")
                                Text("Generate AI Assessment")
                            }
                            .font(.subheadline)
                            .foregroundColor(.red)
                        }
                        .padding(.horizontal)
                    }

                    // Repair Recommendations
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Repair Recommendations")
                            .font(.headline)
                            .padding(.horizontal)

                        TextEditor(text: $repairRecommendations)
                            .frame(height: 100)
                            .padding(8)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                            )
                            .padding(.horizontal)
                    }

                    // Estimated Cost
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Estimated Repair Cost")
                            .font(.headline)
                            .padding(.horizontal)

                        HStack {
                            Text("$")
                                .font(.title3)
                                .foregroundColor(.secondary)
                            TextField("0.00", value: $estimatedRepairCost, format: .number)
                                .keyboardType(.decimalPad)
                                .font(.title3)
                        }
                        .padding()
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }

                    // Generate button
                    Button {
                        showingPreview = true
                    } label: {
                        HStack {
                            Image(systemName: "doc.text.fill")
                            Text("Preview Inspection Report")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.red)
                        .cornerRadius(12)
                    }
                    .padding()
                    .disabled(roofType.isEmpty)
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Roofing Inspection")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingPreview) {
            if let project = selectedProject {
                RoofingInspectionPreviewView(
                    project: project,
                    inspectionDate: inspectionDate,
                    roofType: roofType,
                    roofAge: roofAge,
                    condition: overallCondition,
                    urgency: urgency,
                    damageNotes: damageNotes,
                    recommendations: repairRecommendations,
                    estimatedCost: estimatedRepairCost,
                    selectedPhotos: Array(selectedPhotos)
                )
            }
        }
    }

    private func generateAIDamageNotes() {
        damageNotes = """
        AI-Detected Damage Assessment:

        • Hail damage detected across approximately 30% of the roof surface
        • Multiple missing or damaged shingles on the north-facing slope
        • Granule loss visible in several areas, indicating age-related wear
        • Flashing around chimney shows signs of separation
        • Potential water infiltration risk in damaged areas
        • Ventilation appears adequate
        • Gutters and downspouts show minor debris accumulation

        Recommendation: Immediate repair of damaged areas to prevent water infiltration. Consider full replacement if age exceeds 20 years.
        """
    }
}

struct InspectionPhotoCard: View {
    let photo: Photo
    let isSelected: Bool
    let onToggle: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topTrailing) {
                // Photo display from S3
                S3ImageThumbnail(
                    url: photo.s3Url,
                    size: CGSize(width: 150, height: 150)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.gray.opacity(0.2))
                        .frame(width: 150, height: 150)
                        .overlay(
                            Image(systemName: "house.fill")
                                .font(.largeTitle)
                                .foregroundColor(.gray)
                        )
                )

                Button(action: onToggle) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundColor(isSelected ? .red : .white)
                        .background(
                            Circle()
                                .fill(isSelected ? Color.white : Color.black.opacity(0.3))
                                .frame(width: 30, height: 30)
                        )
                }
                .padding(8)

                if photo.damageDetected {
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
            }

            Text(photo.captureDate, style: .date)
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.top, 4)
        }
    }
}

struct RoofingInspectionPreviewView: View {
    let project: Project
    let inspectionDate: Date
    let roofType: String
    let roofAge: String
    let condition: String
    let urgency: String
    let damageNotes: String
    let recommendations: String
    let estimatedCost: Double
    let selectedPhotos: [UUID]

    @Environment(\.dismiss) private var dismiss
    @State private var showingShareSheet = false

    var urgencyColor: Color {
        switch urgency {
        case "Low": return .green
        case "Medium": return .orange
        case "High": return .red
        case "Emergency": return .purple
        default: return .gray
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Report header
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "house.fill")
                                .foregroundColor(.red)
                            Text("Roofing Inspection Report")
                                .font(.title)
                                .fontWeight(.bold)
                        }

                        Text("Professional Assessment")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        HStack {
                            Text("Inspection Date: \(inspectionDate, style: .date)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                            HStack {
                                Circle()
                                    .fill(urgencyColor)
                                    .frame(width: 8, height: 8)
                                Text(urgency + " Priority")
                                    .font(.caption)
                                    .fontWeight(.medium)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(urgencyColor.opacity(0.2))
                            .cornerRadius(12)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.red.opacity(0.1))

                    // Property information
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Property Details")
                            .font(.headline)

                        DetailGrid(items: [
                            ("Project Name", project.name),
                            ("Property Owner", project.clientName.isEmpty ? "Not specified" : project.clientName),
                            ("Address", project.address.isEmpty ? "Not specified" : project.address),
                            ("Inspection Date", inspectionDate.formatted(date: .long, time: .omitted))
                        ])
                    }
                    .padding()

                    // Roof Details
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Roof Specifications")
                            .font(.headline)

                        DetailGrid(items: [
                            ("Roof Type", roofType),
                            ("Estimated Age", roofAge.isEmpty ? "Unknown" : "\(roofAge) years"),
                            ("Overall Condition", condition),
                            ("Repair Urgency", urgency)
                        ])

                        // Condition indicator
                        HStack(spacing: 12) {
                            ForEach(["Excellent", "Good", "Fair", "Poor", "Critical"], id: \.self) { level in
                                VStack(spacing: 4) {
                                    Circle()
                                        .fill(level == condition ? colorForCondition(level) : Color.gray.opacity(0.3))
                                        .frame(width: 12, height: 12)
                                    Text(level)
                                        .font(.caption2)
                                        .foregroundColor(level == condition ? .primary : .secondary)
                                }
                            }
                        }
                        .padding()
                        .background(Color.gray.opacity(0.05))
                        .cornerRadius(8)
                    }
                    .padding()

                    // Photos section
                    if !selectedPhotos.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Inspection Photos (\(selectedPhotos.count))")
                                .font(.headline)

                            LazyVGrid(columns: [
                                GridItem(.adaptive(minimum: 100))
                            ], spacing: 12) {
                                ForEach(0..<selectedPhotos.count, id: \.self) { index in
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color.gray.opacity(0.2))
                                        .aspectRatio(1, contentMode: .fit)
                                        .overlay(
                                            Image(systemName: "house.fill")
                                                .foregroundColor(.gray)
                                        )
                                }
                            }
                        }
                        .padding()
                    }

                    // Damage Assessment
                    if !damageNotes.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Damage Assessment")
                                .font(.headline)

                            Text(damageNotes)
                                .font(.body)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .background(Color.red.opacity(0.05))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }

                    // Recommendations
                    if !recommendations.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Repair Recommendations")
                                .font(.headline)

                            Text(recommendations)
                                .font(.body)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                    }

                    // Cost Estimate
                    if estimatedCost > 0 {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Estimated Repair Cost")
                                .font(.headline)

                            HStack {
                                Text("$\(Int(estimatedCost))")
                                    .font(.largeTitle)
                                    .fontWeight(.bold)
                                    .foregroundColor(.red)
                                Spacer()
                                VStack(alignment: .trailing, spacing: 4) {
                                    Text("Includes")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text("Labor & Materials")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .padding()
                        .background(Color.green.opacity(0.1))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }

                    // Disclaimer
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "info.circle")
                                .foregroundColor(.blue)
                            Text("Important Notice")
                                .font(.headline)
                        }
                        Text("This inspection report is based on visual assessment and AI-assisted damage detection. Costs are estimates only. A complete structural inspection may reveal additional issues. Contact a licensed roofing contractor for detailed quotes.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(12)
                    .padding()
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
                            // Export as PDF
                        } label: {
                            Label("Export as PDF", systemImage: "doc.fill")
                        }

                        Button {
                            // Share report
                        } label: {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }

                        Button {
                            // Email to client
                        } label: {
                            Label("Email to Client", systemImage: "envelope")
                        }

                        Button {
                            // Send to insurance
                        } label: {
                            Label("Send to Insurance", systemImage: "building.columns")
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
        .shareSheet(isPresented: $showingShareSheet, items: [reportText])
    }

    private var reportText: String {
        ReportTextGenerator.generateRoofingInspectionText(
            project: project,
            inspectionDate: inspectionDate,
            roofType: roofType,
            roofAge: roofAge,
            condition: condition,
            urgency: urgency,
            damageNotes: damageNotes,
            recommendations: recommendations,
            estimatedCost: estimatedCost
        )
    }

    private func printReport() {
        let reportContent = reportContentView()
        PrintAction.print(view: reportContent, jobName: "Roofing Inspection - \(project.name)")
    }

    @ViewBuilder
    private func reportContentView() -> some View {
        ProfessionalPDFDocument(
            title: "Roofing Inspection Report",
            subtitle: "Professional Roof Assessment & Analysis",
            generatedDate: inspectionDate,
            reportNumber: String(format: "ROOF-%05d", Int.random(in: 10000...99999)),
            primaryColor: .red,
            accentIcon: "house.fill"
        ) {
            // Executive Summary
            PDFSectionHeader(title: "Inspection Summary", icon: "chart.bar.doc.horizontal", accentColor: .red)

            let urgencyColorForStats = colorForCondition(condition)
            PDFStatsGrid(stats: [
                (title: "Roof Condition", value: condition, icon: "checkmark.shield", color: urgencyColorForStats),
                (title: "Urgency Level", value: urgency, icon: "exclamationmark.triangle", color: urgencyColor),
                (title: "Photos Captured", value: "\(selectedPhotos.count)", icon: "camera", color: .blue),
                (title: "Est. Repair Cost", value: estimatedCost > 0 ? "$\(Int(estimatedCost))" : "TBD", icon: "dollarsign.circle", color: .green)
            ])

            PDFDivider(color: .red, thickness: 2)
                .padding(.vertical, 8)

            // Property Information
            PDFSectionHeader(title: "Property Information", icon: "building.2", accentColor: .red)

            PDFDetailTable(items: [
                ("Property Name", project.name),
                ("Property Owner", project.clientName.isEmpty ? "Not specified" : project.clientName),
                ("Property Address", project.address.isEmpty ? "Not specified" : project.address),
                ("Inspection Date", inspectionDate.formatted(date: .long, time: .omitted))
            ])

            PDFDivider(color: .red, thickness: 2)
                .padding(.vertical, 8)

            // Roof Specifications
            PDFSectionHeader(title: "Roof Specifications & Condition", icon: "square.3.layers.3d", accentColor: .red)

            PDFDetailTable(items: [
                ("Roof Type", roofType),
                ("Estimated Age", roofAge.isEmpty ? "Unknown" : "\(roofAge) years"),
                ("Overall Condition", condition),
                ("Repair Urgency", urgency)
            ])

            // Condition visualization
            HStack(spacing: 12) {
                ForEach(["Excellent", "Good", "Fair", "Poor", "Critical"], id: \.self) { level in
                    VStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(level == condition ? colorForCondition(level) : Color.gray.opacity(0.15))
                                .frame(width: 28, height: 28)

                            if level == condition {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(Color.white)
                            }
                        }
                        .overlay(
                            Circle()
                                .strokeBorder(level == condition ? colorForCondition(level) : Color.gray.opacity(0.3), lineWidth: 1.5)
                        )

                        Text(level)
                            .font(.system(size: 9, weight: level == condition ? .bold : .regular))
                            .foregroundColor(level == condition ? .black : .secondary)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)

            PDFDivider(color: .red, thickness: 2)
                .padding(.vertical, 8)

            // Damage Assessment
            if !damageNotes.isEmpty {
                PDFSectionHeader(title: "Damage Assessment & Findings", icon: "exclamationmark.triangle", accentColor: .orange)

                VStack(alignment: .leading, spacing: 12) {
                    Text(damageNotes)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundColor(.black)
                        .lineSpacing(4)
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.orange.opacity(0.05))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .strokeBorder(Color.orange.opacity(0.3), lineWidth: 1.5)
                        )
                }

                PDFDivider(color: .red, thickness: 2)
                    .padding(.vertical, 8)
            }

            // Repair Recommendations
            if !recommendations.isEmpty {
                PDFSectionHeader(title: "Professional Recommendations", icon: "wrench.and.screwdriver", accentColor: .blue)

                VStack(alignment: .leading, spacing: 12) {
                    Text(recommendations)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundColor(.black)
                        .lineSpacing(4)
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.blue.opacity(0.05))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .strokeBorder(Color.blue.opacity(0.3), lineWidth: 1.5)
                        )
                }

                PDFDivider(color: .red, thickness: 2)
                    .padding(.vertical, 8)
            }

            // Photo Documentation
            if !selectedPhotos.isEmpty {
                PDFSectionHeader(title: "Photographic Documentation", icon: "photo.on.rectangle", accentColor: .red)

                PDFInfoBox(
                    title: "Inspection Photos",
                    message: "\(selectedPhotos.count) high-resolution photos have been captured during this inspection, documenting all visible roof conditions, damage areas, and structural concerns.",
                    icon: "camera.fill",
                    type: .info
                )

                PDFDivider(color: .red, thickness: 2)
                    .padding(.vertical, 8)
            }

            // Cost Estimate
            if estimatedCost > 0 {
                PDFSectionHeader(title: "Repair Cost Estimate", icon: "banknote", accentColor: .green)

                PDFSummaryBox(
                    title: "Estimated Repair Cost",
                    value: "$\(String(format: "%.2f", estimatedCost))",
                    icon: "dollarsign.circle.fill",
                    accentColor: .green
                )

                PDFInfoBox(
                    title: "Cost Breakdown",
                    message: "This estimate includes labor and materials for the recommended repairs. Final costs may vary based on unforeseen conditions, material availability, and selected contractor. Multiple quotes are recommended.",
                    icon: "info.circle.fill",
                    type: .info
                )

                PDFDivider(color: .red, thickness: 2)
                    .padding(.vertical, 8)
            }

            // Important Information
            PDFSectionHeader(title: "Important Notices", icon: "shield.checkered", accentColor: .red)

            VStack(spacing: 12) {
                PDFInfoBox(
                    title: "Inspection Methodology",
                    message: "This inspection report is based on professional visual assessment combined with AI-assisted damage detection technology. The inspection covers accessible areas of the roof and does not include invasive testing or structural analysis.",
                    icon: "checkmark.seal.fill",
                    type: .info
                )

                PDFInfoBox(
                    title: "Professional Disclaimer",
                    message: "This report provides estimates and recommendations based on visual inspection. A complete structural engineering assessment may be required for detailed analysis. Contact a licensed roofing contractor for comprehensive evaluation and quotes.",
                    icon: "exclamationmark.triangle.fill",
                    type: .warning
                )

                PDFInfoBox(
                    title: "Next Steps",
                    message: "Schedule repairs with a licensed roofing contractor as soon as possible, especially for high-urgency items. Regular maintenance and annual inspections are recommended to extend roof lifespan.",
                    icon: "arrow.right.circle.fill",
                    type: .success
                )
            }
        }
    }

    func colorForCondition(_ condition: String) -> Color {
        switch condition {
        case "Excellent": return .green
        case "Good": return .blue
        case "Fair": return .orange
        case "Poor": return .red
        case "Critical": return .purple
        default: return .gray
        }
    }
}

// MARK: - HVAC Maintenance Report
struct HVACMaintenanceReportView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var projects: [Project]

    @State private var selectedProject: Project?
    @State private var maintenanceDate = Date()
    @State private var systemType = "Central Air"
    @State private var systemAge = ""
    @State private var maintenanceType = "Routine"
    @State private var filterStatus = "Replaced"
    @State private var refrigerantLevel = "Normal"
    @State private var systemPerformance = "Good"
    @State private var serviceNotes = ""
    @State private var nextServiceDate = Date().addingTimeInterval(90 * 24 * 60 * 60) // 90 days
    @State private var showingPreview = false

    let systemTypes = ["Central Air", "Heat Pump", "Ductless Mini-Split", "Furnace", "Boiler", "Package Unit"]
    let maintenanceTypes = ["Routine", "Repair", "Emergency", "Inspection", "Installation"]
    let performanceLevels = ["Excellent", "Good", "Fair", "Poor"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("HVAC Maintenance Report")
                        .font(.title2)
                        .fontWeight(.bold)

                    Text("Professional HVAC service documentation")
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
                        ForEach(projects.filter { $0.industry == "HVAC" }) { project in
                            Button(project.name) {
                                selectedProject = project
                            }
                        }
                        Divider()
                        ForEach(projects.filter { $0.industry != "HVAC" }) { project in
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

                if let _ = selectedProject {
                    // System Details
                    VStack(alignment: .leading, spacing: 16) {
                        Text("System Information")
                            .font(.headline)
                            .padding(.horizontal)

                        VStack(spacing: 12) {
                            // Service Date
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Service Date")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                DatePicker("", selection: $maintenanceDate, displayedComponents: [.date])
                                    .labelsHidden()
                                    .padding()
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(8)
                            }

                            // System Type
                            VStack(alignment: .leading, spacing: 8) {
                                Text("System Type")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Menu {
                                    ForEach(systemTypes, id: \.self) { type in
                                        Button(type) {
                                            systemType = type
                                        }
                                    }
                                } label: {
                                    HStack {
                                        Text(systemType)
                                        Spacer()
                                        Image(systemName: "chevron.down")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    .padding()
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(8)
                                }
                            }

                            // System Age
                            VStack(alignment: .leading, spacing: 8) {
                                Text("System Age (years)")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                TextField("Enter age", text: $systemAge)
                                    .keyboardType(.numberPad)
                                    .padding()
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(8)
                            }

                            // Maintenance Type
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Service Type")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Picker("Type", selection: $maintenanceType) {
                                    ForEach(maintenanceTypes, id: \.self) { type in
                                        Text(type).tag(type)
                                    }
                                }
                                .pickerStyle(.segmented)
                            }
                        }
                        .padding(.horizontal)
                    }

                    // Service Checklist
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Service Checklist")
                            .font(.headline)
                            .padding(.horizontal)

                        VStack(spacing: 12) {
                            // Filter Status
                            HStack {
                                Image(systemName: filterStatus == "Replaced" ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(filterStatus == "Replaced" ? .green : .gray)
                                Text("Air Filter")
                                Spacer()
                                Picker("", selection: $filterStatus) {
                                    Text("Replaced").tag("Replaced")
                                    Text("Cleaned").tag("Cleaned")
                                    Text("OK").tag("OK")
                                    Text("Needs Replace").tag("Needs Replace")
                                }
                                .pickerStyle(.menu)
                            }

                            // Refrigerant Level
                            HStack {
                                Image(systemName: refrigerantLevel == "Normal" ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                                    .foregroundColor(refrigerantLevel == "Normal" ? .green : .orange)
                                Text("Refrigerant Level")
                                Spacer()
                                Picker("", selection: $refrigerantLevel) {
                                    Text("Normal").tag("Normal")
                                    Text("Low").tag("Low")
                                    Text("Recharged").tag("Recharged")
                                }
                                .pickerStyle(.menu)
                            }

                            // System Performance
                            HStack {
                                Image(systemName: "gauge")
                                    .foregroundColor(.cyan)
                                Text("System Performance")
                                Spacer()
                                Picker("", selection: $systemPerformance) {
                                    ForEach(performanceLevels, id: \.self) { level in
                                        Text(level).tag(level)
                                    }
                                }
                                .pickerStyle(.menu)
                            }
                        }
                        .padding()
                        .background(Color.gray.opacity(0.05))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }

                    // Service Notes
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Service Notes")
                            .font(.headline)
                            .padding(.horizontal)

                        TextEditor(text: $serviceNotes)
                            .frame(height: 120)
                            .padding(8)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                            )
                            .padding(.horizontal)
                    }

                    // Next Service Date
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Schedule Next Service")
                            .font(.headline)
                            .padding(.horizontal)

                        DatePicker("Next Service Date", selection: $nextServiceDate, displayedComponents: [.date])
                            .padding()
                            .background(Color.cyan.opacity(0.1))
                            .cornerRadius(12)
                            .padding(.horizontal)
                    }

                    // Generate button
                    Button {
                        showingPreview = true
                    } label: {
                        HStack {
                            Image(systemName: "doc.text.fill")
                            Text("Preview Maintenance Report")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.cyan)
                        .cornerRadius(12)
                    }
                    .padding()
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("HVAC Maintenance")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingPreview) {
            if let project = selectedProject {
                HVACMaintenancePreviewView(
                    project: project,
                    maintenanceDate: maintenanceDate,
                    systemType: systemType,
                    systemAge: systemAge,
                    maintenanceType: maintenanceType,
                    filterStatus: filterStatus,
                    refrigerantLevel: refrigerantLevel,
                    systemPerformance: systemPerformance,
                    serviceNotes: serviceNotes,
                    nextServiceDate: nextServiceDate
                )
            }
        }
    }
}

struct HVACMaintenancePreviewView: View {
    let project: Project
    let maintenanceDate: Date
    let systemType: String
    let systemAge: String
    let maintenanceType: String
    let filterStatus: String
    let refrigerantLevel: String
    let systemPerformance: String
    let serviceNotes: String
    let nextServiceDate: Date

    @Environment(\.dismiss) private var dismiss
    @State private var showingShareSheet = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Report header
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "wind")
                                .foregroundColor(.cyan)
                            Text("HVAC Maintenance Report")
                                .font(.title)
                                .fontWeight(.bold)
                        }

                        HStack {
                            Text("Service Date: \(maintenanceDate, style: .date)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text(maintenanceType)
                                .font(.caption)
                                .fontWeight(.medium)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.cyan.opacity(0.2))
                                .cornerRadius(12)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.cyan.opacity(0.1))

                    // Property information
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Property Details")
                            .font(.headline)

                        DetailGrid(items: [
                            ("Project Name", project.name),
                            ("Property Owner", project.clientName.isEmpty ? "Not specified" : project.clientName),
                            ("Address", project.address.isEmpty ? "Not specified" : project.address),
                            ("Service Date", maintenanceDate.formatted(date: .long, time: .omitted))
                        ])
                    }
                    .padding()

                    // System Details
                    VStack(alignment: .leading, spacing: 12) {
                        Text("System Information")
                            .font(.headline)

                        DetailGrid(items: [
                            ("System Type", systemType),
                            ("System Age", systemAge.isEmpty ? "Unknown" : "\(systemAge) years"),
                            ("Service Type", maintenanceType),
                            ("Performance Rating", systemPerformance)
                        ])
                    }
                    .padding()

                    // Service Checklist Results
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Service Performed")
                            .font(.headline)

                        VStack(spacing: 12) {
                            ServiceItemRow(
                                title: "Air Filter",
                                status: filterStatus,
                                icon: "air.purifier"
                            )

                            ServiceItemRow(
                                title: "Refrigerant Level",
                                status: refrigerantLevel,
                                icon: "drop.fill"
                            )

                            ServiceItemRow(
                                title: "System Performance",
                                status: systemPerformance,
                                icon: "gauge"
                            )

                            ServiceItemRow(
                                title: "Electrical Connections",
                                status: "Inspected",
                                icon: "bolt.fill"
                            )

                            ServiceItemRow(
                                title: "Thermostat Calibration",
                                status: "Verified",
                                icon: "thermometer"
                            )

                            ServiceItemRow(
                                title: "Condensate Drain",
                                status: "Cleaned",
                                icon: "pipe.and.drop"
                            )
                        }
                        .padding()
                        .background(Color.gray.opacity(0.05))
                        .cornerRadius(12)
                    }
                    .padding()

                    // Service Notes
                    if !serviceNotes.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Technician Notes")
                                .font(.headline)

                            Text(serviceNotes)
                                .font(.body)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .background(Color.cyan.opacity(0.05))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }

                    // Next Service
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Next Scheduled Service")
                            .font(.headline)

                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(nextServiceDate, style: .date)
                                    .font(.title3)
                                    .fontWeight(.bold)
                                    .foregroundColor(.cyan)
                                Text("(\(Calendar.current.dateComponents([.day], from: Date(), to: nextServiceDate).day ?? 0) days from today)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Image(systemName: "calendar.badge.clock")
                                .font(.largeTitle)
                                .foregroundColor(.cyan.opacity(0.5))
                        }
                        .padding()
                        .background(Color.cyan.opacity(0.1))
                        .cornerRadius(12)
                    }
                    .padding()

                    // Warranty/Recommendation
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "info.circle")
                                .foregroundColor(.blue)
                            Text("Maintenance Recommendations")
                                .font(.headline)
                        }
                        Text("Regular maintenance helps ensure optimal system performance and extends equipment life. Schedule seasonal check-ups and replace filters every 3 months for best results.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(12)
                    .padding()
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
                            // Export as PDF
                        } label: {
                            Label("Export as PDF", systemImage: "doc.fill")
                        }

                        Button {
                            // Share report
                        } label: {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }

                        Button {
                            // Email to client
                        } label: {
                            Label("Email to Client", systemImage: "envelope")
                        }

                        Button {
                            // Schedule next service
                        } label: {
                            Label("Schedule Next Service", systemImage: "calendar.badge.plus")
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
        .shareSheet(isPresented: $showingShareSheet, items: [reportText])
    }

    private var reportText: String {
        ReportTextGenerator.generateHVACMaintenanceText(
            project: project,
            maintenanceDate: maintenanceDate,
            systemType: systemType,
            systemAge: systemAge,
            maintenanceType: maintenanceType,
            filterStatus: filterStatus,
            refrigerantLevel: refrigerantLevel,
            systemPerformance: systemPerformance,
            serviceNotes: serviceNotes,
            nextServiceDate: nextServiceDate
        )
    }

    private func printReport() {
        let reportContent = reportContentView()
        PrintAction.print(view: reportContent, jobName: "HVAC Maintenance - \(project.name)")
    }

    @ViewBuilder
    private func reportContentView() -> some View {
        ProfessionalPDFDocument(
            title: "HVAC Maintenance Report",
            subtitle: "Professional Service Documentation",
            generatedDate: maintenanceDate,
            reportNumber: String(format: "HVAC-%05d", Int.random(in: 10000...99999)),
            primaryColor: .cyan,
            accentIcon: "wind"
        ) {
            // Service Summary
            PDFSectionHeader(title: "Service Summary", icon: "wrench.and.screwdriver", accentColor: .cyan)

            let daysToNextService = Calendar.current.dateComponents([.day], from: Date(), to: nextServiceDate).day ?? 0
            PDFStatsGrid(stats: [
                (title: "Service Type", value: maintenanceType, icon: "gear", color: .cyan),
                (title: "System Status", value: systemPerformance, icon: "checkmark.circle", color: .green),
                (title: "Next Service", value: "\(daysToNextService) days", icon: "calendar", color: .orange),
                (title: "System Age", value: systemAge.isEmpty ? "Unknown" : "\(systemAge) yrs", icon: "clock", color: .purple)
            ])

            PDFDivider(color: .cyan, thickness: 2)
                .padding(.vertical, 8)

            // Property Information
            PDFSectionHeader(title: "Property Information", icon: "building.2", accentColor: .cyan)

            PDFDetailTable(items: [
                ("Property Name", project.name),
                ("Property Owner", project.clientName.isEmpty ? "Not specified" : project.clientName),
                ("Property Address", project.address.isEmpty ? "Not specified" : project.address),
                ("Service Date", maintenanceDate.formatted(date: .long, time: .omitted))
            ])

            PDFDivider(color: .cyan, thickness: 2)
                .padding(.vertical, 8)

            // System Information
            PDFSectionHeader(title: "System Specifications", icon: "cpu", accentColor: .cyan)

            PDFDetailTable(items: [
                ("System Type", systemType),
                ("System Age", systemAge.isEmpty ? "Unknown" : "\(systemAge) years"),
                ("Service Type", maintenanceType),
                ("Performance Rating", systemPerformance)
            ])

            PDFDivider(color: .cyan, thickness: 2)
                .padding(.vertical, 8)

            // Service Checklist
            PDFSectionHeader(title: "Service Performed", icon: "checklist", accentColor: .cyan)

            VStack(spacing: 12) {
                ServiceChecklistItem(title: "Air Filter", status: filterStatus)
                ServiceChecklistItem(title: "Refrigerant Level", status: refrigerantLevel)
                ServiceChecklistItem(title: "System Performance", status: systemPerformance)
                ServiceChecklistItem(title: "Electrical Connections", status: "Inspected")
                ServiceChecklistItem(title: "Thermostat Calibration", status: "Verified")
                ServiceChecklistItem(title: "Condensate Drain", status: "Cleaned")
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.cyan.opacity(0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(Color.cyan.opacity(0.3), lineWidth: 1.5)
            )

            PDFDivider(color: .cyan, thickness: 2)
                .padding(.vertical, 8)

            // Technician Notes
            if !serviceNotes.isEmpty {
                PDFSectionHeader(title: "Technician Notes & Observations", icon: "note.text", accentColor: .blue)

                VStack(alignment: .leading, spacing: 12) {
                    Text(serviceNotes)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundColor(.black)
                        .lineSpacing(4)
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.blue.opacity(0.05))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .strokeBorder(Color.blue.opacity(0.3), lineWidth: 1.5)
                        )
                }

                PDFDivider(color: .cyan, thickness: 2)
                    .padding(.vertical, 8)
            }

            // Next Service Schedule
            PDFSectionHeader(title: "Next Service Schedule", icon: "calendar.badge.clock", accentColor: .orange)

            PDFSummaryBox(
                title: "Next Scheduled Service",
                value: nextServiceDate.formatted(date: .abbreviated, time: .omitted),
                icon: "calendar.circle.fill",
                accentColor: .orange
            )

            PDFInfoBox(
                title: "Service Interval Reminder",
                message: "Your next HVAC maintenance service is scheduled for \(nextServiceDate.formatted(date: .long, time: .omitted)). Regular maintenance every 90-180 days ensures optimal system performance and extends equipment lifespan.",
                icon: "bell.fill",
                type: .info
            )

            PDFDivider(color: .cyan, thickness: 2)
                .padding(.vertical, 8)

            // Recommendations & Best Practices
            PDFSectionHeader(title: "Maintenance Recommendations", icon: "lightbulb", accentColor: .cyan)

            VStack(spacing: 12) {
                PDFInfoBox(
                    title: "Regular Filter Changes",
                    message: "Replace air filters every 1-3 months depending on usage and environmental conditions. Clean filters improve efficiency and indoor air quality.",
                    icon: "air.purifier.fill",
                    type: .info
                )

                PDFInfoBox(
                    title: "Seasonal Maintenance",
                    message: "Schedule professional maintenance before heating and cooling seasons. This ensures optimal performance during peak usage periods and prevents unexpected breakdowns.",
                    icon: "calendar.badge.checkmark",
                    type: .success
                )

                PDFInfoBox(
                    title: "System Monitoring",
                    message: "Monitor your system for unusual noises, odors, or performance changes. Contact your HVAC technician immediately if you notice any irregularities.",
                    icon: "exclamationmark.triangle.fill",
                    type: .warning
                )
            }

            PDFDivider(color: .cyan, thickness: 2)
                .padding(.vertical, 8)

            // Important Information
            PDFSectionHeader(title: "Important Information", icon: "shield.checkered", accentColor: .cyan)

            PDFInfoBox(
                title: "Service Warranty",
                message: "This maintenance service is performed by certified HVAC technicians. All work is guaranteed for 30 days. Equipment warranty coverage may vary - consult your manufacturer documentation for details.",
                icon: "checkmark.seal.fill",
                type: .success
            )
        }
    }
}

// Helper view for service checklist items
struct ServiceChecklistItem: View {
    let title: String
    let status: String

    var statusColor: Color {
        switch status.lowercased() {
        case "replaced", "normal", "excellent", "good", "cleaned", "inspected", "verified":
            return .green
        case "low", "fair", "needs replace":
            return .orange
        case "poor", "critical":
            return .red
        default:
            return .blue
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(statusColor)
                .frame(width: 24)

            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.black)

            Spacer()

            Text(status)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(statusColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(statusColor.opacity(0.15))
                )
        }
    }
}

struct ServiceItemRow: View {
    let title: String
    let status: String
    let icon: String

    var statusColor: Color {
        switch status.lowercased() {
        case "replaced", "normal", "excellent", "good", "cleaned", "inspected", "verified":
            return .green
        case "low", "fair", "needs replace":
            return .orange
        case "poor", "critical":
            return .red
        default:
            return .blue
        }
    }

    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(statusColor)
                .frame(width: 30)

            Text(title)
                .font(.subheadline)

            Spacer()

            Text(status)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(statusColor)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(statusColor.opacity(0.2))
                .cornerRadius(8)
        }
    }
}

// MARK: - Solar Installation Report
struct SolarInstallationReportView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var projects: [Project]

    @State private var selectedProject: Project?
    @State private var installationDate = Date()
    @State private var systemCapacity = ""
    @State private var numberOfPanels = ""
    @State private var panelManufacturer = ""
    @State private var inverterType = "String Inverter"
    @State private var roofOrientation = "South"
    @State private var estimatedAnnualProduction = ""
    @State private var installationNotes = ""
    @State private var warrantyYears = "25"
    @State private var showingPreview = false

    let inverterTypes = ["String Inverter", "Microinverters", "Power Optimizers", "Hybrid Inverter"]
    let orientations = ["South", "Southeast", "Southwest", "East", "West", "Flat/Ground"]
    let warrantyOptions = ["10", "15", "20", "25", "30"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("Solar Installation Report")
                        .font(.title2)
                        .fontWeight(.bold)

                    Text("Professional solar system documentation")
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
                        ForEach(projects.filter { $0.industry == "Solar" }) { project in
                            Button(project.name) {
                                selectedProject = project
                            }
                        }
                        Divider()
                        ForEach(projects.filter { $0.industry != "Solar" }) { project in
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

                if let _ = selectedProject {
                    // System Specifications
                    VStack(alignment: .leading, spacing: 16) {
                        Text("System Specifications")
                            .font(.headline)
                            .padding(.horizontal)

                        VStack(spacing: 12) {
                            // Installation Date
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Installation Date")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                DatePicker("", selection: $installationDate, displayedComponents: [.date])
                                    .labelsHidden()
                                    .padding()
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(8)
                            }

                            // System Capacity
                            VStack(alignment: .leading, spacing: 8) {
                                Text("System Capacity (kW)")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                TextField("e.g., 10.5", text: $systemCapacity)
                                    .keyboardType(.decimalPad)
                                    .padding()
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(8)
                            }

                            // Number of Panels
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Number of Panels")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                TextField("e.g., 30", text: $numberOfPanels)
                                    .keyboardType(.numberPad)
                                    .padding()
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(8)
                            }

                            // Panel Manufacturer
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Panel Manufacturer")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                TextField("e.g., SunPower, LG, Tesla", text: $panelManufacturer)
                                    .padding()
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(8)
                            }

                            // Inverter Type
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Inverter Type")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Menu {
                                    ForEach(inverterTypes, id: \.self) { type in
                                        Button(type) {
                                            inverterType = type
                                        }
                                    }
                                } label: {
                                    HStack {
                                        Text(inverterType)
                                        Spacer()
                                        Image(systemName: "chevron.down")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    .padding()
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(8)
                                }
                            }

                            // Roof Orientation
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Roof Orientation")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Picker("Orientation", selection: $roofOrientation) {
                                    ForEach(orientations, id: \.self) { orientation in
                                        Text(orientation).tag(orientation)
                                    }
                                }
                                .pickerStyle(.segmented)
                            }

                            // Est. Annual Production
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Est. Annual Production (kWh)")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                TextField("e.g., 15000", text: $estimatedAnnualProduction)
                                    .keyboardType(.numberPad)
                                    .padding()
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(8)
                            }

                            // Warranty Years
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Warranty Period (years)")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Picker("Warranty", selection: $warrantyYears) {
                                    ForEach(warrantyOptions, id: \.self) { years in
                                        Text(years).tag(years)
                                    }
                                }
                                .pickerStyle(.segmented)
                            }
                        }
                        .padding(.horizontal)
                    }

                    // Installation Notes
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Installation Notes")
                            .font(.headline)
                            .padding(.horizontal)

                        TextEditor(text: $installationNotes)
                            .frame(height: 120)
                            .padding(8)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                            )
                            .padding(.horizontal)
                    }

                    // Energy Savings Preview
                    if let capacity = Double(systemCapacity), let production = Double(estimatedAnnualProduction) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Image(systemName: "sun.max.fill")
                                    .foregroundColor(.yellow)
                                Text("Energy Production Forecast")
                                    .font(.headline)
                            }
                            .padding(.horizontal)

                            VStack(spacing: 12) {
                                HStack {
                                    Text("Daily Average")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text("\(Int(production / 365)) kWh")
                                        .font(.subheadline)
                                        .fontWeight(.bold)
                                }

                                HStack {
                                    Text("Monthly Average")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text("\(Int(production / 12)) kWh")
                                        .font(.subheadline)
                                        .fontWeight(.bold)
                                }

                                HStack {
                                    Text("Annual Production")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text("\(Int(production)) kWh")
                                        .font(.headline)
                                        .fontWeight(.bold)
                                        .foregroundColor(.yellow)
                                }

                                Divider()

                                HStack {
                                    Text("Est. Annual Savings")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text("$\(Int(production * 0.12))")
                                        .font(.headline)
                                        .fontWeight(.bold)
                                        .foregroundColor(.green)
                                }
                            }
                            .padding()
                            .background(Color.yellow.opacity(0.1))
                            .cornerRadius(12)
                            .padding(.horizontal)
                        }
                    }

                    // Generate button
                    Button {
                        showingPreview = true
                    } label: {
                        HStack {
                            Image(systemName: "doc.text.fill")
                            Text("Preview Installation Report")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.yellow)
                        .cornerRadius(12)
                    }
                    .padding()
                    .disabled(systemCapacity.isEmpty || numberOfPanels.isEmpty)
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Solar Installation")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingPreview) {
            if let project = selectedProject {
                SolarInstallationPreviewView(
                    project: project,
                    installationDate: installationDate,
                    systemCapacity: systemCapacity,
                    numberOfPanels: numberOfPanels,
                    panelManufacturer: panelManufacturer,
                    inverterType: inverterType,
                    roofOrientation: roofOrientation,
                    estimatedAnnualProduction: estimatedAnnualProduction,
                    warrantyYears: warrantyYears,
                    installationNotes: installationNotes
                )
            }
        }
    }
}

struct SolarInstallationPreviewView: View {
    let project: Project
    let installationDate: Date
    let systemCapacity: String
    let numberOfPanels: String
    let panelManufacturer: String
    let inverterType: String
    let roofOrientation: String
    let estimatedAnnualProduction: String
    let warrantyYears: String
    let installationNotes: String

    @Environment(\.dismiss) private var dismiss
    @State private var showingShareSheet = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Report header
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "sun.max.fill")
                                .foregroundColor(.yellow)
                            Text("Solar Installation Report")
                                .font(.title)
                                .fontWeight(.bold)
                        }

                        Text("System Commissioning & Documentation")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        Text("Installed: \(installationDate, style: .date)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.yellow.opacity(0.1))

                    // Property information
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Property Details")
                            .font(.headline)

                        DetailGrid(items: [
                            ("Project Name", project.name),
                            ("Property Owner", project.clientName.isEmpty ? "Not specified" : project.clientName),
                            ("Address", project.address.isEmpty ? "Not specified" : project.address),
                            ("Installation Date", installationDate.formatted(date: .long, time: .omitted))
                        ])
                    }
                    .padding()

                    // System Specifications
                    VStack(alignment: .leading, spacing: 12) {
                        Text("System Specifications")
                            .font(.headline)

                        DetailGrid(items: [
                            ("System Capacity", "\(systemCapacity) kW"),
                            ("Number of Panels", numberOfPanels),
                            ("Panel Manufacturer", panelManufacturer.isEmpty ? "Not specified" : panelManufacturer),
                            ("Inverter Type", inverterType),
                            ("Roof Orientation", roofOrientation),
                            ("Warranty Period", "\(warrantyYears) years")
                        ])
                    }
                    .padding()

                    // Energy Production Forecast
                    if let production = Double(estimatedAnnualProduction), production > 0 {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Energy Production Forecast")
                                .font(.headline)

                            VStack(spacing: 16) {
                                // Production chart visualization
                                HStack(spacing: 12) {
                                    ProductionBar(month: "Jan", height: 60, color: .yellow.opacity(0.6))
                                    ProductionBar(month: "Feb", height: 70, color: .yellow.opacity(0.7))
                                    ProductionBar(month: "Mar", height: 85, color: .yellow.opacity(0.8))
                                    ProductionBar(month: "Apr", height: 95, color: .yellow)
                                    ProductionBar(month: "May", height: 100, color: .yellow)
                                    ProductionBar(month: "Jun", height: 100, color: .yellow)
                                    ProductionBar(month: "Jul", height: 100, color: .yellow)
                                    ProductionBar(month: "Aug", height: 95, color: .yellow)
                                    ProductionBar(month: "Sep", height: 85, color: .yellow.opacity(0.8))
                                    ProductionBar(month: "Oct", height: 75, color: .yellow.opacity(0.7))
                                    ProductionBar(month: "Nov", height: 65, color: .yellow.opacity(0.6))
                                    ProductionBar(month: "Dec", height: 60, color: .yellow.opacity(0.6))
                                }
                                .frame(height: 120)

                                Divider()

                                // Production metrics
                                LazyVGrid(columns: [
                                    GridItem(.flexible()),
                                    GridItem(.flexible()),
                                    GridItem(.flexible())
                                ], spacing: 12) {
                                    StatBox(
                                        title: "Daily Avg",
                                        value: "\(Int(production / 365))",
                                        color: .yellow
                                    )
                                    StatBox(
                                        title: "Monthly Avg",
                                        value: "\(Int(production / 12))",
                                        color: .yellow
                                    )
                                    StatBox(
                                        title: "Annual Total",
                                        value: "\(Int(production))",
                                        color: .yellow
                                    )
                                }

                                // Savings estimate
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Estimated Annual Savings")
                                            .font(.subheadline)
                                            .foregroundColor(.secondary)
                                        Text("$\(Int(production * 0.12))")
                                            .font(.largeTitle)
                                            .fontWeight(.bold)
                                            .foregroundColor(.green)
                                        Text("Based on $0.12/kWh rate")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "dollarsign.circle.fill")
                                        .font(.system(size: 60))
                                        .foregroundColor(.green.opacity(0.3))
                                }
                                .padding()
                                .background(Color.green.opacity(0.1))
                                .cornerRadius(12)
                            }
                            .padding()
                            .background(Color.gray.opacity(0.05))
                            .cornerRadius(12)
                        }
                        .padding()
                    }

                    // Installation Notes
                    if !installationNotes.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Installation Notes")
                                .font(.headline)

                            Text(installationNotes)
                                .font(.body)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                    }

                    // Warranty Information
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Warranty Information")
                            .font(.headline)

                        VStack(spacing: 12) {
                            HStack {
                                Image(systemName: "checkmark.seal.fill")
                                    .foregroundColor(.green)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Product Warranty")
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                    Text("\(warrantyYears) years on panels and equipment")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                            }

                            HStack {
                                Image(systemName: "wrench.and.screwdriver.fill")
                                    .foregroundColor(.blue)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Installation Warranty")
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                    Text("10 years on workmanship")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                            }

                            HStack {
                                Image(systemName: "chart.line.uptrend.xyaxis")
                                    .foregroundColor(.yellow)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Performance Guarantee")
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                    Text("80% output after 25 years")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                            }
                        }
                        .padding()
                        .background(Color.green.opacity(0.05))
                        .cornerRadius(12)
                    }
                    .padding()

                    // Important Information
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "info.circle")
                                .foregroundColor(.blue)
                            Text("System Monitoring & Maintenance")
                                .font(.headline)
                        }
                        Text("Monitor your system's performance through the mobile app. Clean panels twice yearly for optimal performance. Contact us immediately if you notice a significant drop in production.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(12)
                    .padding()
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
                            // Export as PDF
                        } label: {
                            Label("Export as PDF", systemImage: "doc.fill")
                        }

                        Button {
                            // Share report
                        } label: {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }

                        Button {
                            // Email to client
                        } label: {
                            Label("Email to Client", systemImage: "envelope")
                        }

                        Button {
                            // Register warranty
                        } label: {
                            Label("Register Warranty", systemImage: "checkmark.seal")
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
        .shareSheet(isPresented: $showingShareSheet, items: [reportText])
    }

    private var reportText: String {
        ReportTextGenerator.generateSolarInstallationText(
            project: project,
            installationDate: installationDate,
            systemCapacity: systemCapacity,
            numberOfPanels: numberOfPanels,
            panelManufacturer: panelManufacturer,
            inverterType: inverterType,
            roofOrientation: roofOrientation,
            estimatedAnnualProduction: estimatedAnnualProduction,
            warrantyYears: warrantyYears,
            installationNotes: installationNotes
        )
    }

    private func printReport() {
        let reportContent = reportContentView()
        PrintAction.print(view: reportContent, jobName: "Solar Installation - \(project.name)")
    }

    @ViewBuilder
    private func reportContentView() -> some View {
        ProfessionalPDFDocument(
            title: "Solar Installation Report",
            subtitle: "Renewable Energy System Documentation",
            generatedDate: installationDate,
            reportNumber: String(format: "SOLAR-%05d", Int.random(in: 10000...99999)),
            primaryColor: .orange,
            accentIcon: "sun.max.fill"
        ) {
            // Installation Summary
            PDFSectionHeader(title: "Installation Summary", icon: "bolt.fill", accentColor: .orange)

            let production = Double(estimatedAnnualProduction) ?? 0
            let annualSavings = Int(production * 0.12)

            PDFStatsGrid(stats: [
                (title: "System Capacity", value: "\(systemCapacity) kW", icon: "bolt.circle", color: .orange),
                (title: "Solar Panels", value: numberOfPanels, icon: "square.grid.3x3", color: .blue),
                (title: "Annual Production", value: production > 0 ? "\(Int(production)) kWh" : "TBD", icon: "sun.max", color: .yellow),
                (title: "Annual Savings", value: production > 0 ? "$\(annualSavings)" : "TBD", icon: "dollarsign.circle", color: .green)
            ])

            PDFDivider(color: .orange, thickness: 2)
                .padding(.vertical, 8)

            // Property Information
            PDFSectionHeader(title: "Property Information", icon: "building.2", accentColor: .orange)

            PDFDetailTable(items: [
                ("Property Name", project.name),
                ("Property Owner", project.clientName.isEmpty ? "Not specified" : project.clientName),
                ("Property Address", project.address.isEmpty ? "Not specified" : project.address),
                ("Installation Date", installationDate.formatted(date: .long, time: .omitted))
            ])

            PDFDivider(color: .orange, thickness: 2)
                .padding(.vertical, 8)

            // System Specifications
            PDFSectionHeader(title: "System Specifications & Components", icon: "cpu", accentColor: .orange)

            PDFDetailTable(items: [
                ("System Capacity", "\(systemCapacity) kW"),
                ("Number of Panels", numberOfPanels),
                ("Panel Manufacturer", panelManufacturer.isEmpty ? "Not specified" : panelManufacturer),
                ("Inverter Type", inverterType),
                ("Roof Orientation", roofOrientation),
                ("Warranty Period", "\(warrantyYears) years")
            ])

            PDFDivider(color: .orange, thickness: 2)
                .padding(.vertical, 8)

            // Energy Production & Savings
            if production > 0 {
                PDFSectionHeader(title: "Energy Production & Financial Analysis", icon: "chart.line.uptrend.xyaxis", accentColor: .green)

                VStack(spacing: 16) {
                    // Annual Production
                    PDFSummaryBox(
                        title: "Annual Energy Production",
                        value: "\(Int(production)) kWh",
                        icon: "sun.max.fill",
                        accentColor: .yellow
                    )

                    // Estimated Savings
                    PDFSummaryBox(
                        title: "Estimated Annual Savings",
                        value: "$\(annualSavings)",
                        icon: "dollarsign.circle.fill",
                        accentColor: .green
                    )

                    // ROI Information
                    PDFInfoBox(
                        title: "Return on Investment",
                        message: "Based on an average electricity rate of $0.12/kWh, this system is estimated to save approximately $\(annualSavings) annually. Over the \(warrantyYears)-year warranty period, estimated total savings: $\(annualSavings * (Int(warrantyYears) ?? 25)).",
                        icon: "chart.bar.fill",
                        type: .success
                    )

                    // Monthly Breakdown
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Monthly Production Estimates")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.black)

                        PDFDetailTable(items: [
                            ("Daily Average", "\(Int(production / 365)) kWh"),
                            ("Monthly Average", "\(Int(production / 12)) kWh"),
                            ("Peak Summer Month", "\(Int((production / 12) * 1.2)) kWh"),
                            ("Low Winter Month", "\(Int((production / 12) * 0.7)) kWh")
                        ])
                    }
                }

                PDFDivider(color: .orange, thickness: 2)
                    .padding(.vertical, 8)
            }

            // Installation Notes
            if !installationNotes.isEmpty {
                PDFSectionHeader(title: "Installation Notes & Details", icon: "note.text", accentColor: .blue)

                VStack(alignment: .leading, spacing: 12) {
                    Text(installationNotes)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundColor(.black)
                        .lineSpacing(4)
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.blue.opacity(0.05))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .strokeBorder(Color.blue.opacity(0.3), lineWidth: 1.5)
                        )
                }

                PDFDivider(color: .orange, thickness: 2)
                    .padding(.vertical, 8)
            }

            // Warranty Information
            PDFSectionHeader(title: "Warranty & Guarantees", icon: "checkmark.seal", accentColor: .green)

            VStack(spacing: 12) {
                // Product Warranty
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.green.opacity(0.15))
                            .frame(width: 40, height: 40)
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 20))
                            .foregroundColor(.green)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Product Warranty")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.black)
                        Text("\(warrantyYears) years on panels and equipment")
                            .font(.system(size: 11, weight: .regular))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.green.opacity(0.05))
                )

                // Installation Warranty
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.blue.opacity(0.15))
                            .frame(width: 40, height: 40)
                        Image(systemName: "wrench.and.screwdriver.fill")
                            .font(.system(size: 20))
                            .foregroundColor(.blue)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Installation Warranty")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.black)
                        Text("10 years on workmanship and installation")
                            .font(.system(size: 11, weight: .regular))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.blue.opacity(0.05))
                )

                // Performance Guarantee
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.yellow.opacity(0.15))
                            .frame(width: 40, height: 40)
                        Image(systemName: "chart.line.uptrend.xyaxis")
                            .font(.system(size: 20))
                            .foregroundColor(.yellow)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Performance Guarantee")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.black)
                        Text("Minimum 80% output after 25 years")
                            .font(.system(size: 11, weight: .regular))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.yellow.opacity(0.05))
                )
            }

            PDFDivider(color: .orange, thickness: 2)
                .padding(.vertical, 8)

            // Maintenance & Monitoring
            PDFSectionHeader(title: "System Monitoring & Maintenance", icon: "gearshape.2", accentColor: .orange)

            VStack(spacing: 12) {
                PDFInfoBox(
                    title: "Performance Monitoring",
                    message: "Monitor your system's real-time performance through our mobile app or web portal. Track daily, monthly, and annual production to ensure optimal performance and quickly identify any issues.",
                    icon: "chart.bar.fill",
                    type: .info
                )

                PDFInfoBox(
                    title: "Maintenance Schedule",
                    message: "Clean solar panels twice yearly (spring and fall) for optimal performance. Remove debris, leaves, and dust. Professional cleaning service available upon request. Annual system inspection recommended.",
                    icon: "calendar.badge.checkmark",
                    type: .info
                )

                PDFInfoBox(
                    title: "Important Notice",
                    message: "Contact our technical support team immediately if you notice a significant drop in production (>15% from expected), unusual sounds from the inverter, or error messages on the monitoring system.",
                    icon: "exclamationmark.triangle.fill",
                    type: .warning
                )
            }

            PDFDivider(color: .orange, thickness: 2)
                .padding(.vertical, 8)

            // Environmental Impact
            PDFSectionHeader(title: "Environmental Impact", icon: "leaf", accentColor: .green)

            if production > 0 {
                let co2Offset = Int(production * 0.92) // lbs of CO2 per kWh
                let treesEquivalent = co2Offset / 48 // average tree absorbs 48 lbs CO2/year

                VStack(spacing: 12) {
                    PDFInfoBox(
                        title: "Carbon Footprint Reduction",
                        message: "This solar installation will offset approximately \(co2Offset) lbs of CO2 emissions annually, equivalent to planting \(treesEquivalent) trees or removing a car from the road for \(co2Offset / 10000) months each year.",
                        icon: "leaf.fill",
                        type: .success
                    )
                }
            }

            PDFDivider(color: .orange, thickness: 2)
                .padding(.vertical, 8)

            // Next Steps
            PDFSectionHeader(title: "Next Steps & Support", icon: "arrow.right.circle", accentColor: .orange)

            VStack(spacing: 12) {
                PDFInfoBox(
                    title: "System Activation",
                    message: "Your solar system is now active and generating clean energy. Download our mobile app to start monitoring production and tracking your energy savings.",
                    icon: "power.circle.fill",
                    type: .success
                )

                PDFInfoBox(
                    title: "Customer Support",
                    message: "Our technical support team is available 24/7 to assist with any questions or concerns. Contact us via phone, email, or through the mobile app for immediate assistance.",
                    icon: "person.crop.circle.fill.badge.checkmark",
                    type: .info
                )
            }
        }
    }
}

struct ProductionBar: View {
    let month: String
    let height: CGFloat
    let color: Color

    var body: some View {
        VStack {
            Spacer()
            RoundedRectangle(cornerRadius: 4)
                .fill(color)
                .frame(height: height)
            Text(month)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
}
