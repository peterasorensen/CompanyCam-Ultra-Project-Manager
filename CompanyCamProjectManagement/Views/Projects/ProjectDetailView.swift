//
//  ProjectDetailView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI
import SwiftData

struct ProjectDetailView: View {
    @Bindable var project: Project
    @State private var selectedTab = 0
    @State private var showingEditSheet = false
    @State private var showingDeleteAlert = false
    @State private var isDeleting = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Header
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        if let industry = IndustryModel.allIndustries.first(where: { $0.name == project.industry }) {
                            Image(systemName: industry.icon)
                                .font(.title)
                                .foregroundColor(Color(industry.color))
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(project.name)
                                .font(.title2)
                                .fontWeight(.bold)

                            Text(project.industry)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        Menu {
                            Button {
                                showingEditSheet = true
                            } label: {
                                Label("Edit Project", systemImage: "pencil")
                            }

                            Button {
                                // Share project
                            } label: {
                                Label("Share", systemImage: "square.and.arrow.up")
                            }

                            Divider()

                            Button(role: .destructive) {
                                showingDeleteAlert = true
                            } label: {
                                Label("Delete Project", systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .font(.title2)
                                .foregroundColor(.blue)
                        }
                    }

                    // Client info
                    if !project.clientName.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Label(project.clientName, systemImage: "person.fill")
                                .font(.subheadline)

                            if !project.clientPhone.isEmpty {
                                Label(project.clientPhone, systemImage: "phone.fill")
                                    .font(.subheadline)
                            }

                            if !project.address.isEmpty {
                                Label(project.address, systemImage: "location.fill")
                                    .font(.subheadline)
                            }
                        }
                        .foregroundColor(.secondary)
                    }

                    // Progress
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Overall Progress")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Spacer()
                            Text("\(Int(project.progressPercentage))%")
                                .font(.subheadline)
                                .fontWeight(.bold)
                                .foregroundColor(.blue)
                        }

                        ProgressView(value: project.progressPercentage, total: 100)
                            .tint(.blue)
                    }
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(12)
                }
                .padding()

                // Stats cards
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        StatCard(
                            title: "Photos",
                            value: "\(project.photos.count)",
                            icon: "photo.fill",
                            color: .blue
                        )

                        StatCard(
                            title: "Checklists",
                            value: "\(project.checklists.count)",
                            icon: "checklist",
                            color: .green
                        )

                        StatCard(
                            title: "Days Active",
                            value: "\(Calendar.current.dateComponents([.day], from: project.createdDate, to: Date()).day ?? 0)",
                            icon: "calendar",
                            color: .orange
                        )

                        if project.estimatedValue > 0 {
                            StatCard(
                                title: "Est. Value",
                                value: "$\(Int(project.estimatedValue))",
                                icon: "dollarsign.circle.fill",
                                color: .purple
                            )
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom)

                // Tabs
                Picker("Section", selection: $selectedTab) {
                    Text("Photos").tag(0)
                    Text("Checklists").tag(1)
                    Text("Details").tag(2)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                // Tab content
                Group {
                    switch selectedTab {
                    case 0:
                        PhotoGalleryView(photos: project.photos)
                    case 1:
                        ProjectChecklistsView(project: project)
                    case 2:
                        ProjectDetailsTab(project: project)
                    default:
                        EmptyView()
                    }
                }
                .padding(.top)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingEditSheet) {
            EditProjectView(project: project)
        }
        .alert("Delete Project", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                deleteProject()
            }
        } message: {
            Text("Are you sure you want to delete '\(project.name)'? This action cannot be undone and will delete all associated photos and checklists.")
        }
        .overlay {
            if isDeleting {
                ZStack {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()
                    ProgressView("Deleting project...")
                        .padding()
                        .background(Color(UIColor.systemBackground))
                        .cornerRadius(10)
                }
            }
        }
    }

    private func deleteProject() {
        isDeleting = true

        Task {
            do {
                // Call backend API to delete the project
                try await ProjectService.shared.deleteProject(id: project.id.uuidString)

                // If backend deletion succeeds, delete from local SwiftData and dismiss
                await MainActor.run {
                    modelContext.delete(project)
                    isDeleting = false
                    dismiss()
                }

                print("✅ Project deleted successfully from backend and local storage")
            } catch {
                print("❌ Failed to delete project from backend: \(error)")
                await MainActor.run {
                    isDeleting = false
                    // Error handling - could show another alert here
                }
            }
        }
    }
}

struct StatCard: View {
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
        .frame(width: 100)
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(12)
    }
}

struct PhotoGalleryView: View {
    let photos: [Photo]
    @State private var showingCamera = false
    @State private var photoToDelete: Photo?
    @State private var isDeleting = false
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        VStack {
            if photos.isEmpty {
                ContentUnavailableView {
                    Label("No Photos", systemImage: "photo")
                } description: {
                    Text("Capture photos to document this project")
                } actions: {
                    Button("Take Photo") {
                        showingCamera = true
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(height: 300)
            } else {
                ScrollView {
                    LazyVGrid(columns: [
                        GridItem(.adaptive(minimum: 100, maximum: 150), spacing: 8)
                    ], spacing: 8) {
                        ForEach(photos) { photo in
                            NavigationLink(destination: PhotoDetailView(photo: photo)) {
                                PhotoThumbnailView(photo: photo)
                            }
                            .contextMenu {
                                Button(role: .destructive) {
                                    photoToDelete = photo
                                } label: {
                                    Label("Delete Photo", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
        .sheet(isPresented: $showingCamera) {
            CameraView()
        }
        .alert("Delete Photo", isPresented: .constant(photoToDelete != nil)) {
            Button("Cancel", role: .cancel) {
                photoToDelete = nil
            }
            Button("Delete", role: .destructive) {
                if let photo = photoToDelete {
                    deletePhoto(photo)
                }
            }
        } message: {
            Text("Are you sure you want to delete this photo? This action cannot be undone.")
        }
        .overlay {
            if isDeleting {
                ZStack {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()
                    ProgressView("Deleting photo...")
                        .padding()
                        .background(Color(UIColor.systemBackground))
                        .cornerRadius(10)
                }
            }
        }
    }

    private func deletePhoto(_ photo: Photo) {
        isDeleting = true

        Task {
            do {
                // Call PhotoService to delete photo from backend and local storage
                try await PhotoService.shared.deletePhoto(
                    photo: photo,
                    context: modelContext
                )

                await MainActor.run {
                    isDeleting = false
                    photoToDelete = nil
                }

                print("✅ Photo deleted successfully from gallery")
            } catch {
                print("❌ Failed to delete photo from gallery: \(error)")
                await MainActor.run {
                    isDeleting = false
                    photoToDelete = nil
                    // Could show error alert here
                }
            }
        }
    }
}

struct PhotoThumbnailView: View {
    let photo: Photo
    @Query private var checklistItems: [ChecklistItem]
    @State private var showAI = false

    init(photo: Photo) {
        self.photo = photo
        // DEBUG: Print photo URL info
        print("🖼️ PhotoThumbnailView - Photo ID: \(photo.id)")
        print("🖼️ PhotoThumbnailView - s3Url: '\(photo.s3Url)'")
        print("🖼️ PhotoThumbnailView - s3Key: '\(photo.s3Key)'")
        print("🖼️ PhotoThumbnailView - backendPhotoId: '\(photo.backendPhotoId ?? "nil")'")
        print("🖼️ PhotoThumbnailView - inferenceImageUrl: '\(photo.inferenceImageUrl ?? "nil")'")

        // Validate URL
        if photo.s3Url.isEmpty {
            print("⚠️ PhotoThumbnailView - WARNING: s3Url is EMPTY!")
        } else if URL(string: photo.s3Url) == nil {
            print("⚠️ PhotoThumbnailView - WARNING: s3Url is not a valid URL!")
        }
    }

    private var attachedChecklistItem: ChecklistItem? {
        guard let checklistItemId = photo.checklistItemId,
              let itemUUID = UUID(uuidString: checklistItemId) else {
            return nil
        }
        return checklistItems.first { $0.id == itemUUID }
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            // Display the image from S3 with optional bounding boxes
            GeometryReader { geometry in
                ZStack {
                    // Base image
                    S3ImageThumbnail(
                        url: photo.s3Url,
                        size: CGSize(width: 100, height: 100)
                    )

                    // Bounding boxes overlay when showAI is true
                    if showAI, let inferenceData = photo.inferenceData, !inferenceData.predictions.isEmpty {
                        ThumbnailBoundingBoxesView(
                            predictions: inferenceData.predictions,
                            imageSize: geometry.size,
                            originalImageSize: inferenceData.imageSize.map { CGSize(width: CGFloat($0.width), height: CGFloat($0.height)) }
                        )
                    }
                }
            }
            .frame(width: 100, height: 100)
            .cornerRadius(8)
            .clipped()

            // Toggle AI button (top left)
            if photo.aiAnalysisComplete && photo.inferenceData?.predictions.isEmpty == false {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                showAI.toggle()
                            }
                        }) {
                            Text(showAI ? "Hide AI" : "Show AI")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(showAI ? Color.red.opacity(0.9) : Color.blue.opacity(0.9))
                                .cornerRadius(4)
                        }
                        .buttonStyle(.plain)

                        Spacer()
                    }

                    Spacer()
                }
                .padding(4)
            }

            // Damage indicator (top right)
            if photo.damageDetected {
                VStack(alignment: .trailing, spacing: 4) {
                    HStack {
                        Spacer()
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                            .font(.system(size: 12))
                            .padding(4)
                            .background(Color.white.opacity(0.8))
                            .clipShape(Circle())
                    }

                    Spacer()
                }
                .padding(4)
            }

            // Checklist item badge (bottom left)
            if let item = attachedChecklistItem {
                VStack {
                    Spacer()
                    HStack {
                        HStack(spacing: 2) {
                            Image(systemName: "checklist")
                                .font(.system(size: 8))
                            Text(item.title.prefix(10))
                                .font(.system(size: 8))
                                .lineLimit(1)
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                        .background(Color.blue)
                        .cornerRadius(4)

                        Spacer()
                    }
                }
                .padding(4)
            }

            // AI analysis badge (bottom right)
            if photo.aiAnalysisComplete {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Image(systemName: "brain")
                            .font(.system(size: 10))
                            .foregroundColor(.blue)
                            .padding(4)
                            .background(Color.white.opacity(0.8))
                            .clipShape(Circle())
                    }
                }
                .padding(4)
            }
        }
        .frame(width: 100, height: 100)
    }
}

// MARK: - Thumbnail Bounding Boxes View

struct ThumbnailBoundingBoxesView: View {
    let predictions: [InferenceData.Prediction]
    let imageSize: CGSize
    let originalImageSize: CGSize?

    var body: some View {
        ZStack {
            ForEach(Array(predictions.enumerated()), id: \.offset) { index, prediction in
                ThumbnailBoundingBox(
                    prediction: prediction,
                    imageSize: imageSize,
                    originalImageSize: originalImageSize
                )
            }
        }
    }
}

struct ThumbnailBoundingBox: View {
    let prediction: InferenceData.Prediction
    let imageSize: CGSize
    let originalImageSize: CGSize?

    private var boxColor: Color {
        if prediction.confidence >= 0.8 {
            return .red
        } else if prediction.confidence >= 0.6 {
            return .orange
        } else {
            return .yellow
        }
    }

    private var calculatedRect: CGRect {
        guard let origSize = originalImageSize else {
            return CGRect(x: 0, y: 0, width: 20, height: 20)
        }

        // Normalize from absolute pixels to 0-1 range using original dimensions
        let normalizedCenterX = prediction.bbox.x / origSize.width
        let normalizedCenterY = prediction.bbox.y / origSize.height
        let normalizedWidth = prediction.bbox.width / origSize.width
        let normalizedHeight = prediction.bbox.height / origSize.height

        // Scale to display size
        let boxWidth = normalizedWidth * imageSize.width
        let boxHeight = normalizedHeight * imageSize.height
        let centerX = normalizedCenterX * imageSize.width
        let centerY = normalizedCenterY * imageSize.height

        // Convert from center-based to top-left coordinates
        let x = centerX - (boxWidth / 2)
        let y = centerY - (boxHeight / 2)

        return CGRect(x: x, y: y, width: boxWidth, height: boxHeight)
    }

    var body: some View {
        let rect = calculatedRect

        Rectangle()
            .strokeBorder(boxColor, lineWidth: 2)
            .frame(width: rect.width, height: rect.height)
            .position(x: rect.midX, y: rect.midY)
    }
}

struct ProjectChecklistsView: View {
    @Bindable var project: Project
    @State private var showingCreateChecklist = false

    var body: some View {
        VStack {
            if project.checklists.isEmpty {
                ContentUnavailableView {
                    Label("No Checklists", systemImage: "checklist")
                } description: {
                    Text("Create a checklist to track project tasks")
                } actions: {
                    Button("Create Checklist") {
                        showingCreateChecklist = true
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(height: 300)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(project.checklists) { checklist in
                        NavigationLink(destination: ChecklistDetailView(checklist: checklist)) {
                            ChecklistCardView(checklist: checklist)
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
        .sheet(isPresented: $showingCreateChecklist) {
            CreateChecklistView(project: project)
        }
    }
}

struct ChecklistCardView: View {
    let checklist: Checklist

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(checklist.title)
                        .font(.headline)

                    if let description = checklist.checklistDescription, !description.isEmpty {
                        Text(description)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(checklist.completedItems)/\(checklist.items.count)")
                        .font(.headline)
                        .foregroundColor(.blue)

                    Text("tasks")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            ProgressView(value: checklist.progressPercentage, total: 100)
                .tint(.blue)

            // TODO: Add due date support to Checklist model
            // if let dueDate = checklist.dueDate {
            //     HStack {
            //         Image(systemName: "calendar")
            //             .font(.caption)
            //         Text("Due \(dueDate, style: .date)")
            //             .font(.caption)
            //     }
            //     .foregroundColor(.secondary)
            // }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(12)
    }
}

struct ProjectDetailsTab: View {
    @Bindable var project: Project

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            DetailRow(label: "Status", value: project.status.rawValue, icon: project.status.icon)
            DetailRow(label: "Industry", value: project.industry, icon: "building.2.fill")
            DetailRow(label: "Created", value: project.createdDate.formatted(date: .long, time: .omitted), icon: "calendar")

            if !project.descriptionText.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Description", systemImage: "text.alignleft")
                        .font(.headline)
                    Text(project.descriptionText)
                        .font(.body)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
    }
}

struct DetailRow: View {
    let label: String
    let value: String
    let icon: String

    var body: some View {
        HStack {
            Label(label, systemImage: icon)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
        }
    }
}

struct EditProjectView: View {
    @Bindable var project: Project
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Project Information") {
                    TextField("Project Name", text: $project.name)
                    TextField("Description", text: $project.descriptionText, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("Client Information") {
                    TextField("Client Name", text: $project.clientName)
                    TextField("Phone", text: $project.clientPhone)
                    TextField("Email", text: $project.clientEmail)
                    TextField("Address", text: $project.address)
                }

                Section("Project Details") {
                    Picker("Status", selection: $project.status) {
                        ForEach(ProjectStatus.allCases, id: \.self) { status in
                            Text(status.rawValue).tag(status)
                        }
                    }

                    TextField("Estimated Value", value: $project.estimatedValue, format: .currency(code: "USD"))
                        .keyboardType(.decimalPad)
                }
            }
            .navigationTitle("Edit Project")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        ProjectDetailView(project: Project(
            name: "Sample Roof Repair",
            descriptionText: "Complete roof replacement with new shingles",
            industry: "Roofing",
            address: "123 Main St, Springfield",
            estimatedValue: 15000,
            clientName: "John Doe",
            clientPhone: "(555) 123-4567"
        ))
    }
}
