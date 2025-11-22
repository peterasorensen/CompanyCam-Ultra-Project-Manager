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
        .scrollDismissesKeyboard(.interactively)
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
                // Photo display from S3
                S3ImageThumbnail(
                    url: photo.s3Url,
                    size: CGSize(width: 150, height: 150)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))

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
    @State private var showingPrintView = false
    @State private var showingShareSheet = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    reportHeaderSection
                    projectDetailsSection
                    photosSection
                    descriptionSection
                    costSection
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
        .shareSheet(isPresented: $showingShareSheet, items: [reportText])
        .overlay(pdfExportingOverlay)
    }

    @ViewBuilder
    private var reportHeaderSection: some View {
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
    }

    @ViewBuilder
    private var projectDetailsSection: some View {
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
    }

    @ViewBuilder
    private var photosSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Documentation (\(selectedPhotos.count) photos)")
                .font(.headline)

            if !selectedPhotos.isEmpty {
                photoGrid
                if selectedPhotos.count > 6 {
                    Text("+ \(selectedPhotos.count - 6) more photos")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            } else {
                Text("No photos selected")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
    }

    @ViewBuilder
    private var photoGrid: some View {
        let columns = [
            GridItem(.flexible()),
            GridItem(.flexible())
        ]

        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(Array(selectedPhotos.prefix(6)), id: \.self) { photoId in
                if let photo = project.photos.first(where: { $0.id == photoId }) {
                    photoCard(for: photo)
                }
            }
        }
    }

    @ViewBuilder
    private func photoCard(for photo: Photo) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            AsyncS3Image(url: photo.s3Url, contentMode: .fill)
                .frame(height: 120)
                .clipped()
                .cornerRadius(8)

            if photo.damageDetected {
                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption2)
                    Text("Damage")
                        .font(.caption2)
                }
                .foregroundColor(.red)
            }
        }
    }

    @ViewBuilder
    private var descriptionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Description")
                .font(.headline)

            Text(description)
                .font(.body)
                .foregroundColor(.secondary)
        }
        .padding()
    }

    @ViewBuilder
    private var costSection: some View {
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

    @ViewBuilder
    private var pdfExportingOverlay: some View {
        Group {
            if isExporting {
                ZStack {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()

                    VStack(spacing: 16) {
                        ProgressView()
                            .scaleEffect(1.5)
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))

                        Text("Generating PDF...")
                            .font(.headline)
                            .foregroundColor(.white)
                    }
                    .padding(30)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color(.systemGray))
                    )
                }
            }
        }
    }

    private func exportAsPDF() {
        isExporting = true

        Task { @MainActor in
            let reportContent = reportContentView()

            // Use multi-page PDF generation for better handling of long content
            guard let pdfData = PDFService.generateMultiPagePDF(from: reportContent) else {
                isExporting = false
                return
            }

            // Present share sheet
            guard let viewController = getTopViewController() else {
                isExporting = false
                return
            }

            let fileName = "\(reportType.title.replacingOccurrences(of: " ", with: "_"))_\(project.name)_\(Date().formatted(date: .abbreviated, time: .omitted))"
            PDFService.sharePDF(pdfData, fileName: fileName, from: viewController)

            isExporting = false
        }
    }

    private func shareReport() {
        showingShareSheet = true
    }

    private func printReport() {
        let reportContent = reportContentView()
        PrintAction.print(view: reportContent, jobName: "\(reportType.title) - \(project.name)")
    }

    var reportText: String {
        ReportTextGenerator.generateInsuranceReportText(
            reportType: reportType,
            project: project,
            selectedPhotos: selectedPhotos,
            description: description,
            estimatedCost: estimatedCost
        )
    }

    @ViewBuilder
    private func reportContentView() -> some View {
        ProfessionalPDFDocument(
            title: reportType.title,
            subtitle: "Professional Documentation Report",
            generatedDate: Date(),
            reportNumber: String(format: "INS-%05d", Int.random(in: 10000...99999)),
            primaryColor: .blue,
            accentIcon: "doc.text.fill"
        ) {
            // Executive Summary
            PDFSectionHeader(title: "Executive Summary", icon: "chart.bar.doc.horizontal", accentColor: .blue)

            PDFStatsGrid(stats: [
                (title: "Total Photos", value: "\(selectedPhotos.count)", icon: "photo.stack", color: .blue),
                (title: "Estimated Cost", value: "$\(Int(estimatedCost))", icon: "dollarsign.circle", color: .green),
                (title: "Report Date", value: Date().formatted(date: .abbreviated, time: .omitted), icon: "calendar", color: .orange),
                (title: "Status", value: "Pending Review", icon: "clock.badge.checkmark", color: .purple)
            ])

            PDFDivider(color: .blue, thickness: 2)
                .padding(.vertical, 8)

            // Project Information
            PDFSectionHeader(title: "Property & Project Information", icon: "building.2", accentColor: .blue)

            PDFDetailTable(items: [
                ("Project Name", project.name),
                ("Property Owner", project.clientName.isEmpty ? "Not specified" : project.clientName),
                ("Property Address", project.address.isEmpty ? "Not specified" : project.address),
                ("Industry Type", project.industry),
                ("Project Created", project.createdDate.formatted(date: .long, time: .omitted)),
                ("Report Generated", Date().formatted(date: .long, time: .omitted))
            ])

            PDFDivider(color: .blue, thickness: 2)
                .padding(.vertical, 8)

            // Damage Assessment
            if !description.isEmpty {
                PDFSectionHeader(title: "Damage Assessment & Analysis", icon: "exclamationmark.triangle", accentColor: .red)

                VStack(alignment: .leading, spacing: 12) {
                    Text(description)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundColor(.black)
                        .lineSpacing(4)
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.red.opacity(0.05))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .strokeBorder(Color.red.opacity(0.2), lineWidth: 1.5)
                        )
                }

                PDFDivider(color: .blue, thickness: 2)
                    .padding(.vertical, 8)
            }

            // Photo Documentation
            if !selectedPhotos.isEmpty {
                PDFSectionHeader(title: "Photographic Documentation", icon: "photo.on.rectangle", accentColor: .blue)

                PDFInfoBox(
                    title: "Documentation Overview",
                    message: "\(selectedPhotos.count) high-resolution photos have been included in this report to support the insurance claim. All photos include metadata such as timestamp, location, and AI-based damage detection analysis.",
                    icon: "info.circle.fill",
                    type: .info
                )

                let photosForGrid = selectedPhotos.prefix(6).compactMap { photoId -> (String?, String, Bool)? in
                    guard let photo = project.photos.first(where: { $0.id == photoId }) else { return nil }
                    return (
                        photo.s3Url,
                        "Captured: \(photo.captureDate.formatted(date: .abbreviated, time: .omitted))",
                        photo.damageDetected
                    )
                }

                PDFPhotoGrid(photos: photosForGrid, columns: 2)

                if selectedPhotos.count > 6 {
                    Text("+ \(selectedPhotos.count - 6) additional photos included in full documentation")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary)
                        .italic()
                        .padding(.top, 8)
                }

                PDFDivider(color: .blue, thickness: 2)
                    .padding(.vertical, 8)
            }

            // Cost Estimate
            if estimatedCost > 0 {
                PDFSectionHeader(title: "Financial Summary", icon: "banknote", accentColor: .green)

                PDFSummaryBox(
                    title: "Estimated Repair Cost",
                    value: "$\(String(format: "%.2f", estimatedCost))",
                    icon: "dollarsign.circle.fill",
                    accentColor: .green
                )

                PDFInfoBox(
                    title: "Cost Estimate Disclaimer",
                    message: "This is a preliminary cost estimate based on visual inspection and AI-assisted damage detection. Final repair costs may vary based on actual conditions discovered during work, material availability, and labor rates. A detailed contractor quote is recommended for accurate pricing.",
                    icon: "exclamationmark.triangle.fill",
                    type: .warning
                )

                PDFDivider(color: .blue, thickness: 2)
                    .padding(.vertical, 8)
            }

            // Legal & Compliance
            PDFSectionHeader(title: "Important Information", icon: "shield.checkered", accentColor: .blue)

            VStack(spacing: 12) {
                PDFInfoBox(
                    title: "Report Authenticity",
                    message: "This report has been generated using AI-assisted damage detection technology and professional documentation standards. All photos and assessments are authentic and timestamped for insurance verification purposes.",
                    icon: "checkmark.seal.fill",
                    type: .success
                )

                PDFInfoBox(
                    title: "Next Steps",
                    message: "Please submit this report to your insurance adjuster along with any additional documentation they may require. Contact your claims representative with questions or to schedule a property inspection.",
                    icon: "arrow.right.circle.fill",
                    type: .info
                )
            }
        }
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

// Delivery Confirmation Report
struct DeliveryConfirmationView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var projects: [Project]

    @State private var selectedProject: Project?
    @State private var selectedPhotos: Set<UUID> = []
    @State private var deliveryDate = Date()
    @State private var expectedQuantity = ""
    @State private var actualQuantity = ""
    @State private var materialType = ""
    @State private var supplierName = ""
    @State private var poNumber = ""
    @State private var deliveryNotes = ""
    @State private var showingPreview = false
    @State private var confirmationStatus: DeliveryStatus = .confirmed

    var materialPhotos: [Photo] {
        selectedProject?.photos.filter { $0.materialType != nil } ?? []
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("Delivery Confirmation Report")
                        .font(.title2)
                        .fontWeight(.bold)

                    Text("Document and verify material deliveries with photo evidence")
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

                if let _ = selectedProject {
                    // Delivery Information
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Delivery Information")
                            .font(.headline)
                            .padding(.horizontal)

                        VStack(spacing: 12) {
                            // Material Type
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Material Type")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                TextField("e.g., Shingles, Lumber, Concrete", text: $materialType)
                                    .padding()
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(8)
                            }

                            // Supplier Name
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Supplier Name")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                TextField("Supplier name", text: $supplierName)
                                    .padding()
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(8)
                            }

                            // PO Number
                            VStack(alignment: .leading, spacing: 8) {
                                Text("PO Number")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                TextField("Purchase order number", text: $poNumber)
                                    .padding()
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(8)
                            }

                            // Quantities
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Expected Qty")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                    TextField("0", text: $expectedQuantity)
                                        .keyboardType(.numberPad)
                                        .padding()
                                        .background(Color.gray.opacity(0.1))
                                        .cornerRadius(8)
                                }

                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Actual Qty")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                    TextField("0", text: $actualQuantity)
                                        .keyboardType(.numberPad)
                                        .padding()
                                        .background(Color.gray.opacity(0.1))
                                        .cornerRadius(8)
                                }
                            }

                            // Delivery Date
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Delivery Date")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                DatePicker("", selection: $deliveryDate, displayedComponents: [.date])
                                    .labelsHidden()
                                    .padding()
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(8)
                            }

                            // Status
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Status")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Picker("Status", selection: $confirmationStatus) {
                                    ForEach(DeliveryStatus.allCases, id: \.self) { status in
                                        Text(status.rawValue).tag(status)
                                    }
                                }
                                .pickerStyle(.segmented)
                            }
                        }
                        .padding(.horizontal)
                    }

                    // Material photos
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Delivery Photos")
                                .font(.headline)
                            Spacer()
                            Text("\(selectedPhotos.count) selected")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal)

                        if materialPhotos.isEmpty {
                            VStack(spacing: 12) {
                                Text("No material photos detected")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Text("Take photos of delivered materials to include in this report")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.orange.opacity(0.1))
                            .cornerRadius(12)
                            .padding(.horizontal)
                        } else {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(materialPhotos) { photo in
                                        MaterialPhotoCard(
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

                    // Delivery notes
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Delivery Notes")
                            .font(.headline)
                            .padding(.horizontal)

                        TextEditor(text: $deliveryNotes)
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

                    // AI Summary
                    if !materialPhotos.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Image(systemName: "brain")
                                    .foregroundColor(.blue)
                                Text("AI Detection Summary")
                                    .font(.headline)
                            }
                            .padding(.horizontal)

                            VStack(spacing: 8) {
                                ForEach(materialPhotos.prefix(3)) { photo in
                                    if let material = photo.materialType, let quantity = photo.estimatedQuantity {
                                        HStack {
                                            Image(systemName: "cube.fill")
                                                .foregroundColor(.green)
                                            Text("\(material): ~\(quantity) units detected")
                                                .font(.subheadline)
                                            Spacer()
                                        }
                                    }
                                }
                            }
                            .padding()
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(12)
                            .padding(.horizontal)
                        }
                    }

                    // Generate button
                    Button {
                        showingPreview = true
                    } label: {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Preview Delivery Report")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.green)
                        .cornerRadius(12)
                    }
                    .padding()
                    .disabled(materialType.isEmpty || supplierName.isEmpty)
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Delivery Confirmation")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingPreview) {
            if let project = selectedProject {
                DeliveryReportPreviewView(
                    project: project,
                    materialType: materialType,
                    supplierName: supplierName,
                    poNumber: poNumber,
                    expectedQuantity: expectedQuantity,
                    actualQuantity: actualQuantity,
                    deliveryDate: deliveryDate,
                    status: confirmationStatus,
                    selectedPhotos: Array(selectedPhotos),
                    notes: deliveryNotes
                )
            }
        }
    }
}

enum DeliveryStatus: String, CaseIterable {
    case confirmed = "Confirmed"
    case partial = "Partial"
    case discrepancy = "Discrepancy"
}

struct MaterialPhotoCard: View {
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

                Button(action: onToggle) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundColor(isSelected ? .green : .white)
                        .background(
                            Circle()
                                .fill(isSelected ? Color.white : Color.black.opacity(0.3))
                                .frame(width: 30, height: 30)
                        )
                }
                .padding(8)

                VStack {
                    Spacer()
                    if let material = photo.materialType {
                        HStack {
                            Image(systemName: "cube.fill")
                                .font(.caption)
                            Text(material)
                                .font(.caption)
                                .fontWeight(.medium)
                                .lineLimit(1)
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.green)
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

struct DeliveryReportPreviewView: View {
    let project: Project
    let materialType: String
    let supplierName: String
    let poNumber: String
    let expectedQuantity: String
    let actualQuantity: String
    let deliveryDate: Date
    let status: DeliveryStatus
    let selectedPhotos: [UUID]
    let notes: String

    @Environment(\.dismiss) private var dismiss
    @State private var showingShareSheet = false

    var statusColor: Color {
        switch status {
        case .confirmed: return .green
        case .partial: return .orange
        case .discrepancy: return .red
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Report header
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Delivery Confirmation Report")
                            .font(.title)
                            .fontWeight(.bold)

                        HStack {
                            Text("Generated: \(Date(), style: .date)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                            HStack {
                                Circle()
                                    .fill(statusColor)
                                    .frame(width: 8, height: 8)
                                Text(status.rawValue)
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundColor(statusColor)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(statusColor.opacity(0.2))
                            .cornerRadius(12)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.green.opacity(0.1))

                    // Project information
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Project Details")
                            .font(.headline)

                        DetailGrid(items: [
                            ("Project Name", project.name),
                            ("Client", project.clientName.isEmpty ? "Not specified" : project.clientName),
                            ("Address", project.address.isEmpty ? "Not specified" : project.address),
                            ("Industry", project.industry)
                        ])
                    }
                    .padding()

                    // Delivery information
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Delivery Details")
                            .font(.headline)

                        DetailGrid(items: [
                            ("Material Type", materialType),
                            ("Supplier", supplierName),
                            ("PO Number", poNumber.isEmpty ? "Not specified" : poNumber),
                            ("Delivery Date", deliveryDate.formatted(date: .long, time: .omitted)),
                            ("Expected Quantity", expectedQuantity.isEmpty ? "Not specified" : expectedQuantity),
                            ("Actual Quantity", actualQuantity.isEmpty ? "Not specified" : actualQuantity)
                        ])
                    }
                    .padding()

                    // Quantity comparison
                    if !expectedQuantity.isEmpty && !actualQuantity.isEmpty,
                       let expected = Int(expectedQuantity),
                       let actual = Int(actualQuantity) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Quantity Verification")
                                .font(.headline)

                            HStack(spacing: 20) {
                                VStack {
                                    Text("\(expected)")
                                        .font(.title)
                                        .fontWeight(.bold)
                                    Text("Expected")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.gray.opacity(0.1))
                                .cornerRadius(12)

                                Image(systemName: expected == actual ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                    .font(.title2)
                                    .foregroundColor(expected == actual ? .green : .orange)

                                VStack {
                                    Text("\(actual)")
                                        .font(.title)
                                        .fontWeight(.bold)
                                    Text("Actual")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.gray.opacity(0.1))
                                .cornerRadius(12)
                            }

                            if expected != actual {
                                HStack {
                                    Image(systemName: "info.circle")
                                        .foregroundColor(.orange)
                                    Text("Discrepancy of \(abs(expected - actual)) units detected")
                                        .font(.subheadline)
                                        .foregroundColor(.orange)
                                }
                                .padding()
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.orange.opacity(0.1))
                                .cornerRadius(8)
                            }
                        }
                        .padding()
                    }

                    // Photos section
                    if !selectedPhotos.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Delivery Documentation (\(selectedPhotos.count) photos)")
                                .font(.headline)

                            LazyVGrid(columns: [
                                GridItem(.adaptive(minimum: 100))
                            ], spacing: 12) {
                                ForEach(0..<selectedPhotos.count, id: \.self) { index in
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color.gray.opacity(0.2))
                                        .aspectRatio(1, contentMode: .fit)
                                        .overlay(
                                            Image(systemName: "cube.box.fill")
                                                .foregroundColor(.gray)
                                        )
                                }
                            }
                        }
                        .padding()
                    }

                    // Notes
                    if !notes.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Delivery Notes")
                                .font(.headline)

                            Text(notes)
                                .font(.body)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                    }

                    // Signature section
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Confirmation")
                            .font(.headline)

                        VStack(spacing: 16) {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text("Receiver Signature")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Rectangle()
                                        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                                        .frame(height: 60)
                                }

                                VStack(alignment: .leading) {
                                    Text("Date")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Rectangle()
                                        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                                        .frame(height: 60)
                                }
                                .frame(width: 120)
                            }
                        }
                        .padding()
                        .background(Color.gray.opacity(0.05))
                        .cornerRadius(8)
                    }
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
                            // Email to supplier
                        } label: {
                            Label("Email to Supplier", systemImage: "envelope")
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
        
        .shareSheet(isPresented: $showingShareSheet, items: [reportText])
    }

    var reportText: String {
        ReportTextGenerator.generateDeliveryReportText(
            project: project,
            materialType: materialType,
            supplierName: supplierName,
            poNumber: poNumber,
            expectedQuantity: expectedQuantity,
            actualQuantity: actualQuantity,
            deliveryDate: deliveryDate,
            status: status,
            notes: notes
        )
    }
    }

    private func printReport() {
        let reportContent = reportContentView()
        PrintAction.print(view: reportContent, jobName: "Delivery Confirmation - \(project.name)")
    }

    @ViewBuilder
    private func reportContentView() -> some View {
        VStack(alignment: .leading, spacing: 24) {
            // Report header
            VStack(alignment: .leading, spacing: 8) {
                Text("Delivery Confirmation Report")
                    .font(.title)
                    .fontWeight(.bold)

                HStack {
                    Text("Generated: \(Date(), style: .date)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                    HStack {
                        Circle()
                            .fill(statusColor)
                            .frame(width: 8, height: 8)
                        Text(status.rawValue)
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(statusColor)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(statusColor.opacity(0.2))
                    .cornerRadius(12)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.green.opacity(0.1))

            // Project information
            VStack(alignment: .leading, spacing: 12) {
                Text("Project Details")
                    .font(.headline)

                DetailGrid(items: [
                    ("Project Name", project.name),
                    ("Client", project.clientName.isEmpty ? "Not specified" : project.clientName),
                    ("Address", project.address.isEmpty ? "Not specified" : project.address),
                    ("Industry", project.industry)
                ])
            }
            .padding()

            // Delivery information
            VStack(alignment: .leading, spacing: 12) {
                Text("Delivery Details")
                    .font(.headline)

                DetailGrid(items: [
                    ("Material Type", materialType),
                    ("Supplier", supplierName),
                    ("PO Number", poNumber.isEmpty ? "Not specified" : poNumber),
                    ("Delivery Date", deliveryDate.formatted(date: .long, time: .omitted)),
                    ("Expected Quantity", expectedQuantity.isEmpty ? "Not specified" : expectedQuantity),
                    ("Actual Quantity", actualQuantity.isEmpty ? "Not specified" : actualQuantity)
                ])
            }
            .padding()

            // Quantity comparison
            if !expectedQuantity.isEmpty && !actualQuantity.isEmpty,
               let expected = Int(expectedQuantity),
               let actual = Int(actualQuantity) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Quantity Verification")
                        .font(.headline)

                    HStack(spacing: 20) {
                        VStack {
                            Text("\(expected)")
                                .font(.title)
                                .fontWeight(.bold)
                            Text("Expected")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(12)

                        Image(systemName: expected == actual ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .font(.title2)
                            .foregroundColor(expected == actual ? .green : .orange)

                        VStack {
                            Text("\(actual)")
                                .font(.title)
                                .fontWeight(.bold)
                            Text("Actual")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(12)
                    }

                    if expected != actual {
                        HStack {
                            Image(systemName: "info.circle")
                                .foregroundColor(.orange)
                            Text("Discrepancy of \(abs(expected - actual)) units detected")
                                .font(.subheadline)
                                .foregroundColor(.orange)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(8)
                    }
                }
                .padding()
            }

            // Photos section
            if !selectedPhotos.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Delivery Documentation (\(selectedPhotos.count) photos)")
                        .font(.headline)

                    Text("Photos are included in this report. See printed pages for photo documentation.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding()
            }

            // Notes
            if !notes.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Delivery Notes")
                        .font(.headline)

                    Text(notes)
                        .font(.body)
                        .foregroundColor(.secondary)
                }
                .padding()
            }

            // Signature section
            VStack(alignment: .leading, spacing: 12) {
                Text("Confirmation")
                    .font(.headline)

                VStack(spacing: 16) {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Receiver Signature")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Rectangle()
                                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                                .frame(height: 60)
                        }

                        VStack(alignment: .leading) {
                            Text("Date")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Rectangle()
                                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                                .frame(height: 60)
                        }
                        .frame(width: 120)
                    }
                }
                .padding()
                .background(Color.gray.opacity(0.05))
                .cornerRadius(8)
            }
            .padding()
        }
        .frame(maxWidth: 540)
    }
}

// Material Estimation Report
struct MaterialEstimationView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var projects: [Project]

    @State private var selectedProject: Project?
    @State private var selectedPhotos: Set<UUID> = []
    @State private var materialCategory = "Roofing"
    @State private var measurementUnit = "Square Feet"
    @State private var estimatedArea: Double = 0
    @State private var estimatedVolume: Double = 0
    @State private var wasteFactor: Double = 10
    @State private var additionalNotes = ""
    @State private var showingPreview = false

    let materialCategories = ["Roofing", "Siding", "Flooring", "Concrete", "Landscaping", "Other"]
    let units = ["Square Feet", "Linear Feet", "Cubic Yards", "Units", "Tons"]

    var relevantPhotos: [Photo] {
        selectedProject?.photos.filter { !$0.tags.isEmpty || $0.aiAnalysisComplete } ?? []
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("Material Estimation Report")
                        .font(.title2)
                        .fontWeight(.bold)

                    Text("AI-assisted material quantity estimation from photos")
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

                if let _ = selectedProject {
                    // Material Category
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Material Category")
                            .font(.headline)
                            .padding(.horizontal)

                        Picker("Material Category", selection: $materialCategory) {
                            ForEach(materialCategories, id: \.self) { category in
                                Text(category).tag(category)
                            }
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal)
                    }

                    // Measurements
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Measurements")
                            .font(.headline)
                            .padding(.horizontal)

                        VStack(spacing: 12) {
                            // Unit selection
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Measurement Unit")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Menu {
                                    ForEach(units, id: \.self) { unit in
                                        Button(unit) {
                                            measurementUnit = unit
                                        }
                                    }
                                } label: {
                                    HStack {
                                        Text(measurementUnit)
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

                            // Area
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Estimated Area/Length")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                HStack {
                                    TextField("0.0", value: $estimatedArea, format: .number)
                                        .keyboardType(.decimalPad)
                                    Text(measurementUnit)
                                        .foregroundColor(.secondary)
                                }
                                .padding()
                                .background(Color.gray.opacity(0.1))
                                .cornerRadius(8)
                            }

                            // Volume (if applicable)
                            if measurementUnit == "Cubic Yards" {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Estimated Volume")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                    HStack {
                                        TextField("0.0", value: $estimatedVolume, format: .number)
                                            .keyboardType(.decimalPad)
                                        Text("cubic yards")
                                            .foregroundColor(.secondary)
                                    }
                                    .padding()
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(8)
                                }
                            }

                            // Waste factor
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("Waste Factor")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text("\(Int(wasteFactor))%")
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                        .foregroundColor(.blue)
                                }
                                Slider(value: $wasteFactor, in: 0...30, step: 1)
                                    .tint(.blue)
                            }
                        }
                        .padding(.horizontal)
                    }

                    // Photo selection
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Reference Photos")
                                .font(.headline)
                            Spacer()
                            Text("\(selectedPhotos.count) selected")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal)

                        if relevantPhotos.isEmpty {
                            Text("No photos available for this project")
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
                                    ForEach(relevantPhotos) { photo in
                                        EstimationPhotoCard(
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

                    // AI Estimation Summary
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "brain")
                                .foregroundColor(.orange)
                            Text("AI Estimation Summary")
                                .font(.headline)
                        }
                        .padding(.horizontal)

                        VStack(spacing: 12) {
                            EstimationRow(
                                label: "Base Material",
                                value: "\(Int(estimatedArea)) \(measurementUnit)"
                            )
                            EstimationRow(
                                label: "Waste Allowance",
                                value: "+\(Int(estimatedArea * wasteFactor / 100)) \(measurementUnit)"
                            )
                            Divider()
                            EstimationRow(
                                label: "Total Required",
                                value: "\(Int(estimatedArea * (1 + wasteFactor / 100))) \(measurementUnit)",
                                highlighted: true
                            )
                        }
                        .padding()
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }

                    // Additional notes
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Additional Notes")
                            .font(.headline)
                            .padding(.horizontal)

                        TextEditor(text: $additionalNotes)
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

                    // Generate button
                    Button {
                        showingPreview = true
                    } label: {
                        HStack {
                            Image(systemName: "doc.text.fill")
                            Text("Preview Estimation Report")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.orange)
                        .cornerRadius(12)
                    }
                    .padding()
                    .disabled(estimatedArea == 0)
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Material Estimation")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingPreview) {
            if let project = selectedProject {
                MaterialEstimationPreviewView(
                    project: project,
                    materialCategory: materialCategory,
                    measurementUnit: measurementUnit,
                    estimatedArea: estimatedArea,
                    estimatedVolume: estimatedVolume,
                    wasteFactor: wasteFactor,
                    selectedPhotos: Array(selectedPhotos),
                    notes: additionalNotes
                )
            }
        }
    }
}

struct EstimationPhotoCard: View {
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

                Button(action: onToggle) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundColor(isSelected ? .orange : .white)
                        .background(
                            Circle()
                                .fill(isSelected ? Color.white : Color.black.opacity(0.3))
                                .frame(width: 30, height: 30)
                        )
                }
                .padding(8)
            }

            Text(photo.captureDate, style: .date)
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.top, 4)
        }
    }
}

struct EstimationRow: View {
    let label: String
    let value: String
    var highlighted: Bool = false

    var body: some View {
        HStack {
            Text(label)
                .font(highlighted ? .headline : .subheadline)
                .foregroundColor(highlighted ? .primary : .secondary)
            Spacer()
            Text(value)
                .font(highlighted ? .headline : .subheadline)
                .fontWeight(highlighted ? .bold : .medium)
                .foregroundColor(highlighted ? .orange : .primary)
        }
    }
}

struct MaterialEstimationPreviewView: View {
    let project: Project
    let materialCategory: String
    let measurementUnit: String
    let estimatedArea: Double
    let estimatedVolume: Double
    let wasteFactor: Double
    let selectedPhotos: [UUID]
    let notes: String

    @Environment(\.dismiss) private var dismiss
    @State private var showingShareSheet = false

    var totalWithWaste: Double {
        estimatedArea * (1 + wasteFactor / 100)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Report header
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Material Estimation Report")
                            .font(.title)
                            .fontWeight(.bold)

                        Text("Generated: \(Date(), style: .date)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.orange.opacity(0.1))

                    // Project information
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Project Details")
                            .font(.headline)

                        DetailGrid(items: [
                            ("Project Name", project.name),
                            ("Client", project.clientName.isEmpty ? "Not specified" : project.clientName),
                            ("Address", project.address.isEmpty ? "Not specified" : project.address),
                            ("Industry", project.industry)
                        ])
                    }
                    .padding()

                    // Material estimation
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Estimation Details")
                            .font(.headline)

                        DetailGrid(items: [
                            ("Material Category", materialCategory),
                            ("Measurement Unit", measurementUnit),
                            ("Base Quantity", String(format: "%.2f %@", estimatedArea, measurementUnit)),
                            ("Waste Factor", "\(Int(wasteFactor))%"),
                            ("Total Required", String(format: "%.2f %@", totalWithWaste, measurementUnit))
                        ])
                    }
                    .padding()

                    // Visual breakdown
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Quantity Breakdown")
                            .font(.headline)

                        VStack(spacing: 16) {
                            // Base material
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("Base Material")
                                        .font(.subheadline)
                                    Spacer()
                                    Text(String(format: "%.2f", estimatedArea))
                                        .font(.title3)
                                        .fontWeight(.bold)
                                }
                                ProgressView(value: estimatedArea, total: totalWithWaste)
                                    .tint(.blue)
                            }

                            // Waste allowance
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("Waste Allowance (\(Int(wasteFactor))%)")
                                        .font(.subheadline)
                                    Spacer()
                                    Text(String(format: "%.2f", estimatedArea * wasteFactor / 100))
                                        .font(.title3)
                                        .fontWeight(.bold)
                                }
                                ProgressView(value: estimatedArea * wasteFactor / 100, total: totalWithWaste)
                                    .tint(.orange)
                            }

                            Divider()

                            // Total
                            HStack {
                                Text("Total Required")
                                    .font(.headline)
                                Spacer()
                                VStack(alignment: .trailing) {
                                    Text(String(format: "%.2f", totalWithWaste))
                                        .font(.largeTitle)
                                        .fontWeight(.bold)
                                        .foregroundColor(.orange)
                                    Text(measurementUnit)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .padding()
                        .background(Color.gray.opacity(0.05))
                        .cornerRadius(12)
                    }
                    .padding()

                    // Photos section
                    if !selectedPhotos.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Reference Photos (\(selectedPhotos.count))")
                                .font(.headline)

                            LazyVGrid(columns: [
                                GridItem(.adaptive(minimum: 100))
                            ], spacing: 12) {
                                ForEach(0..<selectedPhotos.count, id: \.self) { index in
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color.gray.opacity(0.2))
                                        .aspectRatio(1, contentMode: .fit)
                                        .overlay(
                                            Image(systemName: "ruler")
                                                .foregroundColor(.gray)
                                        )
                                }
                            }
                        }
                        .padding()
                    }

                    // Notes
                    if !notes.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Additional Notes")
                                .font(.headline)

                            Text(notes)
                                .font(.body)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                    }

                    // Disclaimer
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "info.circle")
                                .foregroundColor(.blue)
                            Text("Estimation Disclaimer")
                                .font(.headline)
                        }
                        Text("This estimate is based on AI analysis and photo measurements. Actual material requirements may vary based on site conditions, installation method, and other factors. Professional verification is recommended.")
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
                            // Create order
                        } label: {
                            Label("Create Material Order", systemImage: "cart")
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
        
        .shareSheet(isPresented: $showingShareSheet, items: [reportText])
    }

    var reportText: String {
        ReportTextGenerator.generateMaterialEstimationText(
            project: project,
            materialCategory: materialCategory,
            measurementUnit: measurementUnit,
            estimatedArea: estimatedArea,
            wasteFactor: wasteFactor,
            notes: notes
        )
    }
}

    private func printReport() {
        let reportContent = reportContentView()
        PrintAction.print(view: reportContent, jobName: "Material Estimation - \(project.name)")
    }

    @ViewBuilder
    private func reportContentView() -> some View {
        VStack(alignment: .leading, spacing: 24) {
            // Report header
            VStack(alignment: .leading, spacing: 8) {
                Text("Material Estimation Report")
                    .font(.title)
                    .fontWeight(.bold)

                Text("Generated: \(Date(), style: .date)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.orange.opacity(0.1))

            // Project information
            VStack(alignment: .leading, spacing: 12) {
                Text("Project Details")
                    .font(.headline)

                DetailGrid(items: [
                    ("Project Name", project.name),
                    ("Client", project.clientName.isEmpty ? "Not specified" : project.clientName),
                    ("Address", project.address.isEmpty ? "Not specified" : project.address),
                    ("Industry", project.industry)
                ])
            }
            .padding()

            // Material estimation
            VStack(alignment: .leading, spacing: 12) {
                Text("Estimation Details")
                    .font(.headline)

                DetailGrid(items: [
                    ("Material Category", materialCategory),
                    ("Measurement Unit", measurementUnit),
                    ("Base Quantity", String(format: "%.2f %@", estimatedArea, measurementUnit)),
                    ("Waste Factor", "\(Int(wasteFactor))%"),
                    ("Total Required", String(format: "%.2f %@", totalWithWaste, measurementUnit))
                ])
            }
            .padding()

            // Visual breakdown
            VStack(alignment: .leading, spacing: 12) {
                Text("Quantity Breakdown")
                    .font(.headline)

                VStack(spacing: 16) {
                    // Base material
                    HStack {
                        Text("Base Material")
                            .font(.subheadline)
                        Spacer()
                        Text(String(format: "%.2f", estimatedArea))
                            .font(.title3)
                            .fontWeight(.bold)
                    }

                    // Waste allowance
                    HStack {
                        Text("Waste Allowance (\(Int(wasteFactor))%)")
                            .font(.subheadline)
                        Spacer()
                        Text(String(format: "%.2f", estimatedArea * wasteFactor / 100))
                            .font(.title3)
                            .fontWeight(.bold)
                    }

                    Divider()

                    // Total
                    HStack {
                        Text("Total Required")
                            .font(.headline)
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text(String(format: "%.2f", totalWithWaste))
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundColor(.orange)
                            Text(measurementUnit)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding()
                .background(Color.gray.opacity(0.05))
                .cornerRadius(12)
            }
            .padding()

            // Photos section
            if !selectedPhotos.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Reference Photos (\(selectedPhotos.count))")
                        .font(.headline)

                    Text("Photos are included in this report. See printed pages for photo documentation.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding()
            }

            // Notes
            if !notes.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Additional Notes")
                        .font(.headline)

                    Text(notes)
                        .font(.body)
                        .foregroundColor(.secondary)
                }
                .padding()
            }

            // Disclaimer
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "info.circle")
                        .foregroundColor(.blue)
                    Text("Estimation Disclaimer")
                        .font(.headline)
                }
                Text("This estimate is based on AI analysis and photo measurements. Actual material requirements may vary based on site conditions, installation method, and other factors. Professional verification is recommended.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color.blue.opacity(0.1))
            .cornerRadius(12)
            .padding()
        }
        .frame(maxWidth: 540)
    }
}

// Project Summary Report
struct ProjectSummaryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var projects: [Project]

    @State private var selectedProject: Project?
    @State private var selectedDateRange: DateRange = .lastMonth
    @State private var includePhotos = true
    @State private var includeChecklists = true
    @State private var includeFinancials = true
    @State private var showingPreview = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("Project Summary Report")
                        .font(.title2)
                        .fontWeight(.bold)

                    Text("Comprehensive overview of project progress and metrics")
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
                    // Date range
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Report Period")
                            .font(.headline)
                            .padding(.horizontal)

                        Picker("Date Range", selection: $selectedDateRange) {
                            ForEach(DateRange.allCases, id: \.self) { range in
                                Text(range.rawValue).tag(range)
                            }
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal)
                    }

                    // Quick metrics
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Quick Metrics")
                            .font(.headline)
                            .padding(.horizontal)

                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 12) {
                            MetricCard(
                                title: "Progress",
                                value: "\(Int(project.progressPercentage))%",
                                icon: "chart.line.uptrend.xyaxis",
                                color: .blue
                            )

                            MetricCard(
                                title: "Photos",
                                value: "\(project.photos.count)",
                                icon: "photo.stack",
                                color: .green
                            )

                            MetricCard(
                                title: "Checklists",
                                value: "\(project.checklists.count)",
                                icon: "checklist",
                                color: .orange
                            )

                            MetricCard(
                                title: "Status",
                                value: project.status.rawValue,
                                icon: project.status.icon,
                                color: statusColor(for: project.status)
                            )
                        }
                        .padding(.horizontal)
                    }

                    // Include options
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Include in Report")
                            .font(.headline)
                            .padding(.horizontal)

                        VStack(spacing: 12) {
                            Toggle(isOn: $includePhotos) {
                                HStack {
                                    Image(systemName: "photo.stack")
                                        .foregroundColor(.green)
                                    Text("Photo Gallery")
                                }
                            }

                            Toggle(isOn: $includeChecklists) {
                                HStack {
                                    Image(systemName: "checklist")
                                        .foregroundColor(.orange)
                                    Text("Checklist Progress")
                                }
                            }

                            Toggle(isOn: $includeFinancials) {
                                HStack {
                                    Image(systemName: "dollarsign.circle")
                                        .foregroundColor(.blue)
                                    Text("Financial Summary")
                                }
                            }
                        }
                        .padding()
                        .background(Color.gray.opacity(0.05))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }

                    // Preview sections
                    if includeChecklists && !project.checklists.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Checklist Overview")
                                .font(.headline)
                                .padding(.horizontal)

                            ForEach(project.checklists.prefix(3)) { checklist in
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(checklist.title)
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                        Text("\(checklist.completedItems) of \(checklist.totalItems) items")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    CircularProgressView(
                                        progress: checklist.progressPercentage / 100,
                                        color: .orange
                                    )
                                    .frame(width: 40, height: 40)
                                }
                                .padding()
                                .background(Color.gray.opacity(0.05))
                                .cornerRadius(8)
                            }
                            .padding(.horizontal)
                        }
                    }

                    // Generate button
                    Button {
                        showingPreview = true
                    } label: {
                        HStack {
                            Image(systemName: "doc.text.fill")
                            Text("Preview Summary Report")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.purple)
                        .cornerRadius(12)
                    }
                    .padding()
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Project Summary")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingPreview) {
            if let project = selectedProject {
                ProjectSummaryPreviewView(
                    project: project,
                    dateRange: selectedDateRange,
                    includePhotos: includePhotos,
                    includeChecklists: includeChecklists,
                    includeFinancials: includeFinancials
                )
            }
        }
    }

    func statusColor(for status: ProjectStatus) -> Color {
        switch status {
        case .active: return .green
        case .onHold: return .orange
        case .completed: return .blue
        case .archived: return .gray
        }
    }
}

enum DateRange: String, CaseIterable {
    case lastWeek = "Last Week"
    case lastMonth = "Last Month"
    case lastQuarter = "Last Quarter"
    case allTime = "All Time"
}

struct MetricCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)

            Text(value)
                .font(.title3)
                .fontWeight(.bold)

            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(12)
    }
}

struct CircularProgressView: View {
    let progress: Double
    let color: Color

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.2), lineWidth: 4)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(color, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))

            Text("\(Int(progress * 100))%")
                .font(.caption2)
                .fontWeight(.bold)
        }
    }
}

struct ProjectSummaryPreviewView: View {
    let project: Project
    let dateRange: DateRange
    let includePhotos: Bool
    let includeChecklists: Bool
    let includeFinancials: Bool

    @Environment(\.dismiss) private var dismiss
    @State private var showingShareSheet = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Report header
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Project Summary Report")
                            .font(.title)
                            .fontWeight(.bold)

                        HStack {
                            Text("Generated: \(Date(), style: .date)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                            HStack {
                                Circle()
                                    .fill(statusColor(for: project.status))
                                    .frame(width: 8, height: 8)
                                Text(project.status.rawValue)
                                    .font(.caption)
                                    .fontWeight(.medium)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(statusColor(for: project.status).opacity(0.2))
                            .cornerRadius(12)
                        }

                        Text("Period: \(dateRange.rawValue)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.purple.opacity(0.1))

                    // Project information
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Project Details")
                            .font(.headline)

                        DetailGrid(items: [
                            ("Project Name", project.name),
                            ("Client", project.clientName.isEmpty ? "Not specified" : project.clientName),
                            ("Address", project.address.isEmpty ? "Not specified" : project.address),
                            ("Industry", project.industry),
                            ("Created Date", project.createdDate.formatted(date: .long, time: .omitted)),
                            ("Overall Progress", "\(Int(project.progressPercentage))%")
                        ])
                    }
                    .padding()

                    // Progress overview
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Progress Overview")
                            .font(.headline)

                        VStack(spacing: 16) {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("Overall Completion")
                                        .font(.subheadline)
                                    Spacer()
                                    Text("\(Int(project.progressPercentage))%")
                                        .font(.title2)
                                        .fontWeight(.bold)
                                        .foregroundColor(.purple)
                                }
                                ProgressView(value: project.progressPercentage, total: 100)
                                    .tint(.purple)
                            }

                            LazyVGrid(columns: [
                                GridItem(.flexible()),
                                GridItem(.flexible()),
                                GridItem(.flexible())
                            ], spacing: 12) {
                                StatBox(title: "Photos", value: "\(project.photos.count)", color: .green)
                                StatBox(title: "Checklists", value: "\(project.checklists.count)", color: .orange)
                                StatBox(title: "Total Tasks", value: "\(project.checklists.reduce(0) { $0 + $1.totalItems })", color: .blue)
                            }
                        }
                        .padding()
                        .background(Color.gray.opacity(0.05))
                        .cornerRadius(12)
                    }
                    .padding()

                    // Checklists section
                    if includeChecklists && !project.checklists.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Checklist Status")
                                .font(.headline)

                            ForEach(project.checklists) { checklist in
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text(checklist.title)
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                        Spacer()
                                        Text("\(Int(checklist.progressPercentage))%")
                                            .font(.subheadline)
                                            .fontWeight(.bold)
                                            .foregroundColor(.orange)
                                    }

                                    ProgressView(value: checklist.progressPercentage, total: 100)
                                        .tint(.orange)

                                    HStack {
                                        Text("\(checklist.completedItems) of \(checklist.totalItems) tasks completed")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                        Spacer()
                                        if checklist.isArchived {
                                            Text("Archived")
                                                .font(.caption)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color.gray.opacity(0.2))
                                                .cornerRadius(4)
                                        }
                                    }
                                }
                                .padding()
                                .background(Color.orange.opacity(0.05))
                                .cornerRadius(8)
                            }
                        }
                        .padding()
                    }

                    // Photos section
                    if includePhotos && !project.photos.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Photo Documentation (\(project.photos.count) photos)")
                                .font(.headline)

                            LazyVGrid(columns: [
                                GridItem(.adaptive(minimum: 100))
                            ], spacing: 12) {
                                ForEach(project.photos.prefix(12)) { photo in
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color.gray.opacity(0.2))
                                        .aspectRatio(1, contentMode: .fit)
                                        .overlay(
                                            VStack {
                                                Image(systemName: photo.damageDetected ? "exclamationmark.triangle" : "photo")
                                                    .foregroundColor(photo.damageDetected ? .red : .gray)
                                                if photo.aiAnalysisComplete {
                                                    Image(systemName: "brain")
                                                        .font(.caption)
                                                        .foregroundColor(.blue)
                                                }
                                            }
                                        )
                                }
                            }

                            if project.photos.count > 12 {
                                Text("+ \(project.photos.count - 12) more photos")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .padding(.top, 4)
                            }
                        }
                        .padding()
                    }

                    // Financial section
                    if includeFinancials {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Financial Summary")
                                .font(.headline)

                            VStack(spacing: 12) {
                                HStack {
                                    Text("Estimated Value")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text("$\(Int(project.estimatedValue))")
                                        .font(.title3)
                                        .fontWeight(.bold)
                                        .foregroundColor(.green)
                                }

                                HStack {
                                    Text("Project Duration")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text("\(Calendar.current.dateComponents([.day], from: project.createdDate, to: Date()).day ?? 0) days")
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                }
                            }
                            .padding()
                            .background(Color.green.opacity(0.1))
                            .cornerRadius(12)
                        }
                        .padding()
                    }

                    // Summary notes
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Project Description")
                            .font(.headline)

                        Text(project.descriptionText.isEmpty ? "No description provided" : project.descriptionText)
                            .font(.body)
                            .foregroundColor(.secondary)
                    }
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
                            printReport()
                        } label: {
                            Label("Print", systemImage: "printer")
                        }
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }

        .shareSheet(isPresented: $showingShareSheet, items: [reportText])
    }

    var reportText: String {
        ReportTextGenerator.generateProjectSummaryText(
            project: project,
            dateRange: dateRange,
            includePhotos: includePhotos,
            includeChecklists: includeChecklists,
            includeFinancials: includeFinancials
        )
    }
    }

    private func printReport() {
        let reportContent = reportContentView()
        PrintAction.print(view: reportContent, jobName: "Project Summary - \(project.name)")
    }

    @ViewBuilder
    private func reportContentView() -> some View {
        VStack(alignment: .leading, spacing: 24) {
            // Report header
            VStack(alignment: .leading, spacing: 8) {
                Text("Project Summary Report")
                    .font(.title)
                    .fontWeight(.bold)

                HStack {
                    Text("Generated: \(Date(), style: .date)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                    HStack {
                        Circle()
                            .fill(statusColor(for: project.status))
                            .frame(width: 8, height: 8)
                        Text(project.status.rawValue)
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(statusColor(for: project.status).opacity(0.2))
                    .cornerRadius(12)
                }

                Text("Period: \(dateRange.rawValue)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.purple.opacity(0.1))

            // Project information
            VStack(alignment: .leading, spacing: 12) {
                Text("Project Details")
                    .font(.headline)

                DetailGrid(items: [
                    ("Project Name", project.name),
                    ("Client", project.clientName.isEmpty ? "Not specified" : project.clientName),
                    ("Address", project.address.isEmpty ? "Not specified" : project.address),
                    ("Industry", project.industry),
                    ("Created Date", project.createdDate.formatted(date: .long, time: .omitted)),
                    ("Overall Progress", "\(Int(project.progressPercentage))%")
                ])
            }
            .padding()

            // Progress overview
            VStack(alignment: .leading, spacing: 12) {
                Text("Progress Overview")
                    .font(.headline)

                VStack(spacing: 16) {
                    HStack {
                        Text("Overall Completion")
                            .font(.subheadline)
                        Spacer()
                        Text("\(Int(project.progressPercentage))%")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.purple)
                    }

                    HStack(spacing: 12) {
                        VStack(spacing: 4) {
                            Text("\(project.photos.count)")
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundColor(.green)
                            Text("Photos")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)

                        VStack(spacing: 4) {
                            Text("\(project.checklists.count)")
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundColor(.orange)
                            Text("Checklists")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)

                        VStack(spacing: 4) {
                            Text("\(project.checklists.reduce(0) { $0 + $1.totalItems })")
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundColor(.blue)
                            Text("Total Tasks")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding()
                .background(Color.gray.opacity(0.05))
                .cornerRadius(12)
            }
            .padding()

            // Checklists section
            if includeChecklists && !project.checklists.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Checklist Status")
                        .font(.headline)

                    ForEach(project.checklists) { checklist in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(checklist.title)
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                Spacer()
                                Text("\(Int(checklist.progressPercentage))%")
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                                    .foregroundColor(.orange)
                            }

                            HStack {
                                Text("\(checklist.completedItems) of \(checklist.totalItems) tasks completed")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                                if checklist.isArchived {
                                    Text("Archived")
                                        .font(.caption)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.gray.opacity(0.2))
                                        .cornerRadius(4)
                                }
                            }
                        }
                        .padding()
                        .background(Color.orange.opacity(0.05))
                        .cornerRadius(8)
                    }
                }
                .padding()
            }

            // Photos section
            if includePhotos && !project.photos.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Photo Documentation (\(project.photos.count) photos)")
                        .font(.headline)

                    Text("Photos are included in this report. See printed pages for photo documentation.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding()
            }

            // Financial section
            if includeFinancials {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Financial Summary")
                        .font(.headline)

                    VStack(spacing: 12) {
                        HStack {
                            Text("Estimated Value")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("$\(Int(project.estimatedValue))")
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundColor(.green)
                        }

                        HStack {
                            Text("Project Duration")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("\(Calendar.current.dateComponents([.day], from: project.createdDate, to: Date()).day ?? 0) days")
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                    }
                    .padding()
                    .background(Color.green.opacity(0.1))
                    .cornerRadius(12)
                }
                .padding()
            }

            // Summary notes
            VStack(alignment: .leading, spacing: 12) {
                Text("Project Description")
                    .font(.headline)

                Text(project.descriptionText.isEmpty ? "No description provided" : project.descriptionText)
                    .font(.body)
                    .foregroundColor(.secondary)
            }
            .padding()
        }
        .frame(maxWidth: 540)
    }

    func statusColor(for status: ProjectStatus) -> Color {
        switch status {
        case .active: return .green
        case .onHold: return .orange
        case .completed: return .blue
        case .archived: return .gray
        }
    }
}

struct StatBox: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(color)
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(8)
    }
}

// Industry-specific report views are defined in IndustrySpecificReports.swift

#Preview {
    NavigationStack {
        InsuranceReportView()
            .modelContainer(for: Project.self, inMemory: true)
    }
}
