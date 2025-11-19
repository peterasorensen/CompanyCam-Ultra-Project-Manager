//
//  PhotoPreviewView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI
import SwiftData

struct PhotoPreviewView: View {
    let image: UIImage
    let detectionMode: DetectionMode
    let projectId: String?
    let checklistId: String?
    let checklistItemId: String?
    let aiEnabled: Bool

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @StateObject private var photoService = PhotoService.shared

    @State private var showingAnalysis = false
    @Query private var projects: [Project]
    @State private var tags: [String] = []
    @State private var notes = ""
    @State private var isAnalyzing = true
    @State private var uploadResponse: UploadAndInferResponse?
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var selectedProjectId: String?
    @State private var showingProjectPicker = false
    @State private var selectedDetection: DetectionAnnotation?
    @State private var detectionNotes: [String: String] = [:] // predictionId -> note
    @State private var imageSize: CGSize = .zero

    private func calculateImageSize(imageSize: CGSize, containerSize: CGSize) -> CGSize {
        let imageAspect = imageSize.width / imageSize.height
        let containerAspect = containerSize.width / containerSize.height

        if imageAspect > containerAspect {
            // Image is wider - fit to width
            let width = containerSize.width
            let height = containerSize.width / imageAspect
            return CGSize(width: width, height: height)
        } else {
            // Image is taller - fit to height
            let width = containerSize.height * imageAspect
            let height = containerSize.height
            return CGSize(width: width, height: height)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemBackground).ignoresSafeArea()

                // Photo with bounding boxes - properly centered
                GeometryReader { geometry in
                    let calculatedImageSize = calculateImageSize(
                        imageSize: image.size,
                        containerSize: geometry.size
                    )

                    ZStack {
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: geometry.size.width, height: geometry.size.height)

                        // Bounding boxes overlay
                        InteractiveBoundingBoxesView(
                            predictions: uploadResponse?.predictions ?? [],
                            imageSize: calculatedImageSize,
                            containerSize: geometry.size,
                            originalImageSize: uploadResponse?.imageSize.map { CGSize(width: CGFloat($0.width), height: CGFloat($0.height)) },
                            selectedDetection: $selectedDetection,
                            detectionNotes: $detectionNotes,
                            isAnalyzing: isAnalyzing
                        )
                    }
                }
                .ignoresSafeArea()

                // Analysis overlay
                if showingAnalysis {
                    VStack {
                        Spacer()

                        AnalysisResultsView(
                            detectionMode: detectionMode,
                            tags: $tags,
                            isAnalyzing: $isAnalyzing,
                            predictionCount: uploadResponse?.predictions.count ?? 0
                        )
                        .transition(.move(edge: .bottom))
                    }
                }

                // Detection detail sheet
                if let detection = selectedDetection {
                    DetectionDetailOverlay(
                        detection: detection,
                        note: Binding(
                            get: { detectionNotes[detection.id] ?? "" },
                            set: { detectionNotes[detection.id] = $0 }
                        ),
                        onDismiss: { selectedDetection = nil }
                    )
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .principal) {
                    HStack {
                        Image(systemName: aiEnabled ? "brain" : "photo")
                            .foregroundColor(aiEnabled ? .blue : .gray)
                        if aiEnabled {
                            Text(isAnalyzing ? "Analyzing..." : "Analysis Complete")
                                .font(.headline)
                        } else {
                            Text("Photo Preview")
                                .font(.headline)
                        }
                    }
                }

                ToolbarItem(placement: .primaryAction) {
                    Button("Save") {
                        // Show project picker if no project selected yet
                        if projectId == nil && selectedProjectId == nil {
                            showingProjectPicker = true
                        } else {
                            savePhoto()
                        }
                    }
                }
            }
            .sheet(isPresented: $showingProjectPicker) {
                ProjectPickerSheet(
                    projects: projects,
                    onSelect: { project in
                        selectedProjectId = project.id.uuidString
                        showingProjectPicker = false
                        // Trigger analysis now that we have a project, but only if AI is enabled
                        if uploadResponse == nil && aiEnabled {
                            performAIAnalysis()
                        } else if !aiEnabled {
                            isAnalyzing = false
                        }
                    },
                    onCancel: {
                        showingProjectPicker = false
                    }
                )
            }
            .onAppear {
                showingAnalysis = true
                // If we don't have a project, show picker immediately
                if projectId == nil && selectedProjectId == nil {
                    showingProjectPicker = true
                } else if aiEnabled {
                    // We have a project and AI is enabled, start analysis
                    performAIAnalysis()
                } else {
                    // AI is disabled, skip analysis
                    isAnalyzing = false
                }
            }
            .alert("Upload Error", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func performAIAnalysis() {
        // Use projectId from parameter or selected project
        let targetProjectId = projectId ?? selectedProjectId

        // Only perform real analysis if we have a projectId
        guard let targetProjectId = targetProjectId else {
            // No project selected - just mark as done
            performMockAnalysis()
            return
        }

        print("🔍 Starting AI analysis for project: \(targetProjectId)")

        Task {
            do {
                // Add timeout of 10 seconds for the inference call
                let response = try await withThrowingTaskGroup(of: UploadAndInferResponse.self) { group in
                    // Main task
                    group.addTask {
                        print("📤 Uploading photo and requesting inference...")
                        let result = try await self.photoService.uploadPhotoWithInference(
                            image: self.image,
                            projectId: targetProjectId,
                            checklistId: nil,  // Skip checklist validation
                            caption: self.notes.isEmpty ? nil : self.notes
                        )
                        print("✅ Received inference response with \(result.predictions.count) predictions")
                        return result
                    }

                    // Timeout task
                    group.addTask {
                        try await Task.sleep(nanoseconds: 10_000_000_000) // 10 seconds
                        print("⏱️ Inference timeout reached (10s)")
                        throw PhotoServiceError.uploadFailed
                    }

                    // Return first result (either success or timeout)
                    let result = try await group.next()!
                    group.cancelAll()
                    return result
                }

                await MainActor.run {
                    uploadResponse = response
                    tags = response.tags
                    isAnalyzing = false
                    print("✅ Analysis complete with \(response.tags.count) tags")
                    // Save the selected project for saving later
                    if selectedProjectId == nil {
                        selectedProjectId = targetProjectId
                    }
                }
            } catch {
                print("❌ Analysis failed: \(error.localizedDescription)")
                await MainActor.run {
                    errorMessage = "AI analysis failed: \(error.localizedDescription)\n\nPlease try again or save without analysis."
                    showError = true
                    isAnalyzing = false
                    // Fallback to mock analysis on error
                    performMockAnalysis()
                }
            }
        }
    }

    private func performMockAnalysis() {
        // No mock analysis - just mark as complete without fake data
        DispatchQueue.main.async {
            withAnimation {
                isAnalyzing = false
                tags = [] // No fake tags
            }
        }
    }

    private func savePhoto() {
        // If we have an upload response, save to database
        if let response = uploadResponse {
            Task {
                do {
                    // Find the project to associate the photo with
                    let targetProjectId = projectId ?? selectedProjectId
                    var project: Project? = nil

                    if let projectIdString = targetProjectId,
                       let projectUUID = UUID(uuidString: projectIdString) {
                        // Query for the project
                        let descriptor = FetchDescriptor<Project>(
                            predicate: #Predicate { $0.id == projectUUID }
                        )
                        if let foundProject = try? modelContext.fetch(descriptor).first {
                            project = foundProject
                        }
                    }

                    let photo = try photoService.savePhotoToDatabase(
                        response: response,
                        context: modelContext,
                        project: project,
                        checklistItemId: checklistItemId
                    )

                    // Update checklist item with photo reference if applicable
                    if let checklistItemId = checklistItemId,
                       let itemUUID = UUID(uuidString: checklistItemId) {
                        let descriptor = FetchDescriptor<ChecklistItem>(
                            predicate: #Predicate { $0.id == itemUUID }
                        )
                        if let checklistItem = try? modelContext.fetch(descriptor).first {
                            checklistItem.addPhoto(photoId: photo.id.uuidString)
                            try? modelContext.save()
                        }
                    }
                    await MainActor.run {
                        dismiss()
                    }
                } catch {
                    await MainActor.run {
                        errorMessage = "Failed to save photo: \(error.localizedDescription)"
                        showError = true
                    }
                }
            }
        } else if !aiEnabled {
            // AI is disabled - save photo without inference
            Task {
                do {
                    let targetProjectId = projectId ?? selectedProjectId
                    guard let targetProjectId = targetProjectId else {
                        await MainActor.run {
                            errorMessage = "Please select a project"
                            showError = true
                        }
                        return
                    }

                    // Find the project to associate the photo with
                    var project: Project? = nil
                    if let projectUUID = UUID(uuidString: targetProjectId) {
                        let descriptor = FetchDescriptor<Project>(
                            predicate: #Predicate { $0.id == projectUUID }
                        )
                        if let foundProject = try? modelContext.fetch(descriptor).first {
                            project = foundProject
                        }
                    }

                    let photo = try await photoService.savePhotoWithoutInference(
                        image: image,
                        projectId: targetProjectId,
                        context: modelContext,
                        project: project,
                        checklistItemId: checklistItemId
                    )

                    // Update checklist item with photo reference if applicable
                    if let checklistItemId = checklistItemId,
                       let itemUUID = UUID(uuidString: checklistItemId) {
                        let descriptor = FetchDescriptor<ChecklistItem>(
                            predicate: #Predicate { $0.id == itemUUID }
                        )
                        if let checklistItem = try? modelContext.fetch(descriptor).first {
                            checklistItem.addPhoto(photoId: photo.id.uuidString)
                            try? modelContext.save()
                        }
                    }
                    await MainActor.run {
                        dismiss()
                    }
                } catch {
                    await MainActor.run {
                        errorMessage = "Failed to save photo: \(error.localizedDescription)"
                        showError = true
                    }
                }
            }
        } else {
            // Just dismiss if no upload response (preview mode)
            dismiss()
        }
    }
}

struct AnalysisResultsView: View {
    let detectionMode: DetectionMode
    @Binding var tags: [String]
    @Binding var isAnalyzing: Bool
    let predictionCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if isAnalyzing {
                VStack(spacing: 12) {
                    ProgressView()
                        .scaleEffect(1.2)

                    Text("AI is analyzing the photo...")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding()
            } else if !tags.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: detectionMode.icon)
                            .foregroundColor(.blue)
                        Text("Analysis Complete")
                            .font(.headline)
                        Spacer()
                        if predictionCount > 0 {
                            Text("\(predictionCount) detected")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule()
                                        .fill(Color.red.opacity(0.8))
                                )
                        }
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(tags, id: \.self) { tag in
                                TagChip(text: tag)
                            }
                        }
                    }
                }
                .padding()
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 40))
                        .foregroundColor(.green)
                    Text("No detections found")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding()
            }
        }
        .background(.ultraThinMaterial)
        .cornerRadius(20, corners: [.topLeft, .topRight])
    }
}

struct TagChip: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption)
            .fontWeight(.medium)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.blue.opacity(0.2))
            .foregroundColor(.blue)
            .cornerRadius(12)
    }
}


extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

struct ProjectPickerSheet: View {
    let projects: [Project]
    let onSelect: (Project) -> Void
    let onCancel: () -> Void

    var body: some View {
        NavigationStack {
            List(projects) { project in
                Button {
                    onSelect(project)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(project.name)
                            .font(.headline)
                        if !project.address.isEmpty {
                            Text(project.address)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Assign to Project")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onCancel()
                    }
                }
            }
        }
    }
}

// MARK: - Interactive Bounding Boxes

struct DetectionAnnotation: Identifiable {
    let id: String
    let label: String
    let confidence: Double
    let bbox: UploadAndInferResponse.PredictionResponse.BBoxResponse

    init(from prediction: UploadAndInferResponse.PredictionResponse) {
        self.id = UUID().uuidString
        self.label = prediction.class
        self.confidence = prediction.confidence
        self.bbox = prediction.bbox
    }
}

struct InteractiveBoundingBoxesView: View {
    let predictions: [UploadAndInferResponse.PredictionResponse]
    let imageSize: CGSize
    let containerSize: CGSize
    let originalImageSize: CGSize? // Original Roboflow image dimensions
    @Binding var selectedDetection: DetectionAnnotation?
    @Binding var detectionNotes: [String: String]
    let isAnalyzing: Bool

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ForEach(Array(predictions.enumerated()), id: \.offset) { index, prediction in
                    AnimatedBoundingBox(
                        prediction: prediction,
                        index: index,
                        imageSize: imageSize,
                        containerSize: geometry.size,
                        originalImageSize: originalImageSize,
                        isAnalyzing: isAnalyzing,
                        hasNote: detectionNotes[DetectionAnnotation(from: prediction).id] != nil,
                        onTap: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                selectedDetection = DetectionAnnotation(from: prediction)
                            }
                        }
                    )
                }
            }
        }
    }
}

struct AnimatedBoundingBox: View {
    let prediction: UploadAndInferResponse.PredictionResponse
    let index: Int
    let imageSize: CGSize
    let containerSize: CGSize
    let originalImageSize: CGSize?
    let isAnalyzing: Bool
    let hasNote: Bool
    let onTap: () -> Void

    @State private var animationPhase: CGFloat = 0
    @State private var appeared = false

    private var boxColor: Color {
        // Color based on confidence
        if prediction.confidence >= 0.8 {
            return .red
        } else if prediction.confidence >= 0.6 {
            return .orange
        } else {
            return .yellow
        }
    }

    private var calculatedRect: CGRect {
        // Calculate the offset to center the image in the container
        let xOffset = (containerSize.width - imageSize.width) / 2
        let yOffset = (containerSize.height - imageSize.height) / 2

        // Get original image dimensions from Roboflow
        guard let origSize = originalImageSize else {
            print("⚠️ No original image size available")
            return CGRect(x: xOffset, y: yOffset, width: 100, height: 100)
        }

        print("📏 Original size: \(origSize)")
        print("📏 Display size: \(imageSize)")
        print("📏 Container size: \(containerSize)")
        print("📦 Raw bbox: x=\(prediction.bbox.x), y=\(prediction.bbox.y), w=\(prediction.bbox.width), h=\(prediction.bbox.height)")

        // Normalize from absolute pixels to 0-1 range using original dimensions
        let normalizedCenterX = prediction.bbox.x / origSize.width
        let normalizedCenterY = prediction.bbox.y / origSize.height
        let normalizedWidth = prediction.bbox.width / origSize.width
        let normalizedHeight = prediction.bbox.height / origSize.height

        print("📐 Normalized: cx=\(normalizedCenterX), cy=\(normalizedCenterY), w=\(normalizedWidth), h=\(normalizedHeight)")

        // Scale to display size
        let boxWidth = normalizedWidth * imageSize.width
        let boxHeight = normalizedHeight * imageSize.height
        let centerX = normalizedCenterX * imageSize.width
        let centerY = normalizedCenterY * imageSize.height

        print("📍 Display coords: cx=\(centerX), cy=\(centerY), w=\(boxWidth), h=\(boxHeight)")

        // Convert from center-based to top-left coordinates
        let x = centerX - (boxWidth / 2) + xOffset
        let y = centerY - (boxHeight / 2) + yOffset

        print("✅ Final rect: x=\(x), y=\(y), w=\(boxWidth), h=\(boxHeight)")

        return CGRect(x: x, y: y, width: boxWidth, height: boxHeight)
    }

    var body: some View {
        let rect = calculatedRect

        ZStack(alignment: .topLeading) {
            // Pulsing background for high-confidence detections
            if prediction.confidence >= 0.7 {
                RoundedRectangle(cornerRadius: 8)
                    .fill(boxColor.opacity(0.1))
                    .frame(width: rect.width, height: rect.height)
                    .position(x: rect.midX, y: rect.midY)
                    .scaleEffect(1 + animationPhase * 0.05)
                    .opacity(0.5 - animationPhase * 0.3)
            }

            // Main bounding box with gradient border
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(
                    LinearGradient(
                        colors: [boxColor, boxColor.opacity(0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 3
                )
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
                .shadow(color: boxColor.opacity(0.3), radius: 8, x: 0, y: 4)
                .onTapGesture {
                    onTap()
                }

            // Label with glassmorphic background
            HStack(spacing: 6) {
                Text(prediction.class)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Text("\(Int(prediction.confidence * 100))%")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.9))

                if hasNote {
                    Image(systemName: "note.text")
                        .font(.system(size: 10))
                        .foregroundColor(.white)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                ZStack {
                    Capsule()
                        .fill(boxColor)
                    Capsule()
                        .fill(.ultraThinMaterial)
                        .opacity(0.3)
                }
            )
            .overlay(
                Capsule()
                    .strokeBorder(Color.white.opacity(0.2), lineWidth: 1)
            )
            .shadow(color: boxColor.opacity(0.4), radius: 4, x: 0, y: 2)
            .position(x: rect.midX, y: rect.minY - 18)
            .scaleEffect(appeared ? 1 : 0.5)
            .opacity(appeared ? 1 : 0)
            .onTapGesture {
                onTap()
            }
        }
        .scaleEffect(appeared ? 1 : 0.8)
        .opacity(appeared ? 1 : 0)
        .onAppear {
            // Stagger the animation based on index
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(index) * 0.1) {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                    appeared = true
                }
            }

            // Start pulsing animation
            withAnimation(
                .easeInOut(duration: 2.0)
                .repeatForever(autoreverses: true)
            ) {
                animationPhase = 1
            }
        }
    }
}

// MARK: - Detection Detail Overlay

struct DetectionDetailOverlay: View {
    let detection: DetectionAnnotation
    @Binding var note: String
    let onDismiss: () -> Void

    @State private var isEditingNote = false
    @FocusState private var noteFieldFocused: Bool

    private var severityColor: Color {
        if detection.confidence >= 0.8 {
            return .red
        } else if detection.confidence >= 0.6 {
            return .orange
        } else {
            return .yellow
        }
    }

    var body: some View {
        ZStack {
            // Dimmed background
            Color.black.opacity(0.4)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation {
                        onDismiss()
                    }
                }

            // Detail card
            VStack(spacing: 0) {
                // Header
                VStack(spacing: 12) {
                    // Severity indicator
                    ZStack {
                        Circle()
                            .fill(severityColor.opacity(0.2))
                            .frame(width: 80, height: 80)

                        Circle()
                            .stroke(severityColor, lineWidth: 4)
                            .frame(width: 80, height: 80)

                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(severityColor)
                    }
                    .shadow(color: severityColor.opacity(0.3), radius: 12, x: 0, y: 4)

                    Text(detection.label)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)

                    // Confidence meter
                    VStack(spacing: 8) {
                        HStack {
                            Text("Confidence")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("\(Int(detection.confidence * 100))%")
                                .font(.caption.bold())
                                .foregroundColor(severityColor)
                        }

                        GeometryReader { geometry in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.gray.opacity(0.2))
                                    .frame(height: 8)

                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [severityColor.opacity(0.6), severityColor],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: geometry.size.width * detection.confidence, height: 8)
                            }
                        }
                        .frame(height: 8)
                    }
                    .padding(.horizontal)
                }
                .padding(24)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(.ultraThinMaterial)
                )

                Divider()
                    .padding(.vertical, 8)

                // Notes section
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "note.text")
                            .foregroundColor(.blue)
                        Text("Notes")
                            .font(.headline)
                        Spacer()
                        if !note.isEmpty {
                            Button(action: {
                                withAnimation {
                                    note = ""
                                }
                            }) {
                                Image(systemName: "trash")
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                        }
                    }

                    if isEditingNote || note.isEmpty {
                        TextField("Add notes about this damage...", text: $note, axis: .vertical)
                            .textFieldStyle(.roundedBorder)
                            .lineLimit(3...6)
                            .focused($noteFieldFocused)
                    } else {
                        Text(note)
                            .font(.body)
                            .foregroundColor(.primary)
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(8)
                            .onTapGesture {
                                withAnimation {
                                    isEditingNote = true
                                    noteFieldFocused = true
                                }
                            }
                    }

                    if !isEditingNote && !note.isEmpty {
                        Button("Edit Note") {
                            withAnimation {
                                isEditingNote = true
                                noteFieldFocused = true
                            }
                        }
                        .font(.caption)
                        .foregroundColor(.blue)
                    }
                }
                .padding(20)
                .background(Color(uiColor: .systemBackground))

                // Action buttons
                HStack(spacing: 12) {
                    Button(action: {
                        withAnimation {
                            onDismiss()
                        }
                    }) {
                        Text("Close")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.gray)
                            .cornerRadius(12)
                    }

                    if note.isEmpty {
                        Button(action: {
                            isEditingNote = true
                            noteFieldFocused = true
                        }) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                Text("Add Note")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                LinearGradient(
                                    colors: [.blue, .blue.opacity(0.8)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(12)
                        }
                    } else {
                        Button(action: {
                            withAnimation {
                                isEditingNote = false
                                noteFieldFocused = false
                                onDismiss()
                            }
                        }) {
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                Text("Done")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                LinearGradient(
                                    colors: [.green, .green.opacity(0.8)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(12)
                        }
                    }
                }
                .padding(20)
                .background(Color(uiColor: .systemBackground))
            }
            .frame(maxWidth: 400)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color(uiColor: .systemBackground))
                    .shadow(color: .black.opacity(0.3), radius: 24, x: 0, y: 12)
            )
            .padding(40)
        }
    }
}

#Preview {
    PhotoPreviewView(
        image: UIImage(systemName: "photo")!,
        detectionMode: .damage,
        projectId: "550e8400-e29b-41d4-a716-446655440000",
        checklistId: nil,
        checklistItemId: nil,
        aiEnabled: true
    )
}
