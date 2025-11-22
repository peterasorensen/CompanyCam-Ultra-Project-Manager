//
//  PhotoDetailView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI
import SwiftData

struct PhotoDetailView: View {
    @Bindable var photo: Photo
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var checklistItems: [ChecklistItem]
    @State private var showingBoundingBoxes = true
    @State private var selectedAnnotation: PhotoAnnotation?
    @State private var showingTagEditor = false
    @State private var showingChecklistPicker = false
    @State private var showingDeleteAlert = false
    @State private var isDeleting = false
    @State private var deleteError: Error?
    @State private var zoomScale: CGFloat = 1.0
    @State private var loadedImageSize: CGSize? // Track actual loaded image dimensions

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

    private var attachedChecklistItem: ChecklistItem? {
        guard let checklistItemId = photo.checklistItemId,
              let itemUUID = UUID(uuidString: checklistItemId) else {
            return nil
        }
        return checklistItems.first { $0.id == itemUUID }
    }

    private var projectChecklistItems: [ChecklistItem] {
        guard let project = photo.project else {
            return []
        }
        return checklistItems.filter { item in
            item.checklist?.projectId == project.id.uuidString
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Photo viewer with overlays
                GeometryReader { geometry in
                    ZStack {
                        // Main photo from S3
                        AsyncS3Image(url: photo.s3Url, contentMode: .fit) { loadedImage in
                            // Store actual loaded image size when image loads
                            loadedImageSize = loadedImage.size
                            print("📐 Loaded image size: \(loadedImage.size)")
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        // Bounding boxes overlay - using inference data (same as PhotoPreviewView)
                        PhotoDetailBoundingBoxOverlay(
                            showingBoundingBoxes: showingBoundingBoxes,
                            inferenceData: photo.inferenceData,
                            containerSize: geometry.size,
                            loadedImageSize: loadedImageSize,
                            calculateImageSize: calculateImageSize
                        )

                        // Annotations overlay
                        ForEach(photo.annotations) { annotation in
                            AnnotationMarkerView(
                                annotation: annotation,
                                frameSize: geometry.size,
                                isSelected: selectedAnnotation?.id == annotation.id
                            )
                            .onTapGesture {
                                selectedAnnotation = annotation
                            }
                        }
                    }
                    .scaleEffect(zoomScale)
                    .gesture(
                        MagnificationGesture()
                            .onChanged { value in
                                zoomScale = min(max(value, 1.0), 4.0)
                            }
                    )
                }
                .aspectRatio(4/3, contentMode: .fit)
                .clipped()

                // Controls
                HStack(spacing: 20) {
                    Button {
                        withAnimation {
                            showingBoundingBoxes.toggle()
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: showingBoundingBoxes ? "eye.fill" : "eye.slash.fill")
                                .font(.title3)
                            Text(showingBoundingBoxes ? "Hide AI" : "Show AI")
                                .font(.caption)
                        }
                        .foregroundColor(showingBoundingBoxes ? .blue : .gray)
                    }

                    Divider()
                        .frame(height: 30)

                    Button {
                        zoomScale = 1.0
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.title3)
                            Text("Reset")
                                .font(.caption)
                        }
                        .foregroundColor(.blue)
                    }
                    .disabled(zoomScale == 1.0)

                    Divider()
                        .frame(height: 30)

                    Button {
                        showingTagEditor = true
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: "tag.fill")
                                .font(.title3)
                            Text("Tags")
                                .font(.caption)
                        }
                        .foregroundColor(.blue)
                    }

                    Divider()
                        .frame(height: 30)

                    Button {
                        showingChecklistPicker = true
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: "checklist")
                                .font(.title3)
                            Text("Assign")
                                .font(.caption)
                        }
                        .foregroundColor(.blue)
                    }

                    Divider()
                        .frame(height: 30)

                    ShareLink(item: "Photo") {
                        VStack(spacing: 4) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.title3)
                            Text("Share")
                                .font(.caption)
                        }
                        .foregroundColor(.blue)
                    }
                }
                .padding()
                .background(Color.gray.opacity(0.1))

                // Photo information
                VStack(alignment: .leading, spacing: 16) {
                    // Checklist item assignment
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Checklist Item")
                            .font(.headline)

                        if let item = attachedChecklistItem {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.title)
                                        .font(.subheadline)
                                        .fontWeight(.medium)

                                    if let checklistTitle = item.checklist?.title {
                                        Text(checklistTitle)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }

                                Spacer()

                                Button {
                                    unassignFromChecklistItem()
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.red)
                                }
                            }
                            .padding()
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(8)
                        } else {
                            Button {
                                showingChecklistPicker = true
                            } label: {
                                HStack {
                                    Image(systemName: "plus.circle.fill")
                                    Text("Assign to Checklist Item")
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue.opacity(0.1))
                                .foregroundColor(.blue)
                                .cornerRadius(8)
                            }
                        }
                    }

                    // Tags
                    if !photo.tags.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Tags")
                                .font(.headline)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(photo.tags, id: \.self) { tag in
                                        Text(tag)
                                            .font(.caption)
                                            .fontWeight(.medium)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(Color.blue.opacity(0.2))
                                            .foregroundColor(.blue)
                                            .cornerRadius(12)
                                    }
                                }
                            }
                        }
                    }

                    // Detected objects - using inference data
                    if let inferenceData = photo.inferenceData, !inferenceData.predictions.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("AI Detections")
                                .font(.headline)

                            ForEach(Array(inferenceData.predictions.enumerated()), id: \.offset) { index, prediction in
                                DetectedPredictionRow(prediction: prediction)
                            }
                        }
                    }

                    // Damage info
                    if photo.damageDetected {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Damage Detected", systemImage: "exclamationmark.triangle.fill")
                                .font(.headline)
                                .foregroundColor(.red)

                            Text("This photo contains detected damage. Review the highlighted areas above.")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .background(Color.red.opacity(0.1))
                        .cornerRadius(12)
                    }

                    // Material info
                    if let materialType = photo.materialType {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Material Detection", systemImage: "cube.fill")
                                .font(.headline)
                                .foregroundColor(.green)

                            HStack {
                                Text("Type:")
                                    .foregroundColor(.secondary)
                                Text(materialType)
                                    .fontWeight(.medium)
                            }
                            .font(.subheadline)

                            if let quantity = photo.estimatedQuantity {
                                HStack {
                                    Text("Est. Quantity:")
                                        .foregroundColor(.secondary)
                                    Text("\(quantity)")
                                        .fontWeight(.medium)
                                }
                                .font(.subheadline)
                            }
                        }
                        .padding()
                        .background(Color.green.opacity(0.1))
                        .cornerRadius(12)
                    }

                    // Metadata
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Details")
                            .font(.headline)

                        DetailInfoRow(label: "Captured", value: photo.captureDate.formatted(date: .long, time: .shortened))

                        if !photo.location.isEmpty {
                            DetailInfoRow(label: "Location", value: photo.location)
                        }

                        DetailInfoRow(
                            label: "AI Analysis",
                            value: photo.aiAnalysisComplete ? "Complete" : "Pending"
                        )
                    }

                    // Notes
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Notes")
                            .font(.headline)

                        if photo.notes.isEmpty {
                            Text("No notes added")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .italic()
                        } else {
                            Text(photo.notes)
                                .font(.subheadline)
                        }
                    }
                }
                .padding()
            }
        }
        .navigationTitle("Photo Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(role: .destructive) {
                    showingDeleteAlert = true
                } label: {
                    Image(systemName: "trash")
                        .foregroundColor(.red)
                }
            }
        }
        .alert("Delete Photo", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                deletePhoto()
            }
        } message: {
            Text("Are you sure you want to delete this photo? This action cannot be undone.")
        }
        .alert("Delete Failed", isPresented: .constant(deleteError != nil)) {
            Button("OK") {
                deleteError = nil
            }
        } message: {
            if let error = deleteError {
                Text(error.localizedDescription)
            }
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
        .sheet(isPresented: $showingTagEditor) {
            TagEditorView(tags: Binding(
                get: { photo.tags },
                set: { _ in }
            ))
        }
        .sheet(isPresented: $showingChecklistPicker) {
            ChecklistItemPickerView(
                checklistItems: projectChecklistItems,
                onSelect: { item in
                    assignToChecklistItem(item)
                    showingChecklistPicker = false
                },
                onCancel: {
                    showingChecklistPicker = false
                }
            )
        }
    }

    private func assignToChecklistItem(_ item: ChecklistItem) {
        // Remove from previous checklist item if any
        if let previousItemId = photo.checklistItemId,
           let previousUUID = UUID(uuidString: previousItemId),
           let previousItem = checklistItems.first(where: { $0.id == previousUUID }) {
            previousItem.removePhoto(photoId: photo.id.uuidString)
        }

        // Assign to new checklist item
        photo.checklistItemId = item.id.uuidString
        item.addPhoto(photoId: photo.id.uuidString)

        try? modelContext.save()
    }

    private func unassignFromChecklistItem() {
        if let checklistItemId = photo.checklistItemId,
           let itemUUID = UUID(uuidString: checklistItemId),
           let item = checklistItems.first(where: { $0.id == itemUUID }) {
            item.removePhoto(photoId: photo.id.uuidString)
        }

        photo.checklistItemId = nil
        try? modelContext.save()
    }

    private func deletePhoto() {
        isDeleting = true
        deleteError = nil

        Task {
            do {
                // Call PhotoService to delete photo from backend and local storage
                try await PhotoService.shared.deletePhoto(
                    photo: photo,
                    context: modelContext
                )

                // Dismiss the view after successful deletion
                await MainActor.run {
                    isDeleting = false
                    dismiss()
                }

                print("✅ Photo deleted successfully")
            } catch {
                print("❌ Failed to delete photo: \(error)")
                await MainActor.run {
                    isDeleting = false
                    deleteError = error
                }
            }
        }
    }
}

// MARK: - Bounding Box Views for Detail Page

struct PhotoDetailBoundingBoxOverlay: View {
    let showingBoundingBoxes: Bool
    let inferenceData: InferenceData?
    let containerSize: CGSize
    let loadedImageSize: CGSize? // Actual image size from AsyncS3Image
    let calculateImageSize: (CGSize, CGSize) -> CGSize

    var body: some View {
        Group {
            if showingBoundingBoxes,
               let inferenceData = inferenceData,
               !inferenceData.predictions.isEmpty,
               let actualImageSize = loadedImageSize { // Wait for image to load

                // Use actual loaded image size (same as PhotoPreviewView)
                let calculatedImageSize = calculateImageSize(actualImageSize, containerSize)
                let _ = print("🎯 Using loaded image size: \(actualImageSize)")
                let _ = print("🎯 Container size: \(containerSize)")
                let _ = print("🎯 Calculated display size: \(calculatedImageSize)")

                DetailBoundingBoxesView(
                    predictions: inferenceData.predictions,
                    imageSize: calculatedImageSize,
                    containerSize: containerSize,
                    originalImageSize: actualImageSize // Use actual loaded size for coordinate transformation
                )
            }
        }
    }
}

struct DetailBoundingBoxesView: View {
    let predictions: [InferenceData.Prediction]
    let imageSize: CGSize
    let containerSize: CGSize
    let originalImageSize: CGSize

    var body: some View {
        ZStack {
            ForEach(Array(predictions.enumerated()), id: \.offset) { index, prediction in
                DetailBoundingBox(
                    prediction: prediction,
                    imageSize: imageSize,
                    containerSize: containerSize,
                    originalImageSize: originalImageSize
                )
            }
        }
    }
}

struct DetailBoundingBox: View {
    let prediction: InferenceData.Prediction
    let imageSize: CGSize
    let containerSize: CGSize
    let originalImageSize: CGSize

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
        // Calculate the offset to center the image in the container
        let xOffset = (containerSize.width - imageSize.width) / 2
        let yOffset = (containerSize.height - imageSize.height) / 2

        // Normalize from absolute pixels to 0-1 range using original dimensions
        let normalizedCenterX = prediction.bbox.x / originalImageSize.width
        let normalizedCenterY = prediction.bbox.y / originalImageSize.height
        let normalizedWidth = prediction.bbox.width / originalImageSize.width
        let normalizedHeight = prediction.bbox.height / originalImageSize.height

        // Scale to display size
        let boxWidth = normalizedWidth * imageSize.width
        let boxHeight = normalizedHeight * imageSize.height
        let centerX = normalizedCenterX * imageSize.width
        let centerY = normalizedCenterY * imageSize.height

        // Convert from center-based to top-left coordinates with offset
        let x = centerX - (boxWidth / 2) + xOffset
        let y = centerY - (boxHeight / 2) + yOffset

        return CGRect(x: x, y: y, width: boxWidth, height: boxHeight)
    }

    var body: some View {
        let rect = calculatedRect

        ZStack(alignment: .topLeading) {
            // Bounding box with gradient border
            RoundedRectangle(cornerRadius: 6)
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
                .shadow(color: boxColor.opacity(0.3), radius: 6, x: 0, y: 3)

            // Label with background
            HStack(spacing: 6) {
                Text(prediction.class)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Text("\(Int(prediction.confidence * 100))%")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.9))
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
        }
    }
}

struct AnnotationMarkerView: View {
    let annotation: PhotoAnnotation
    let frameSize: CGSize
    let isSelected: Bool

    var body: some View {
        Image(systemName: annotation.type == .damage ? "exclamationmark.circle.fill" : "mappin.circle.fill")
            .font(.title2)
            .foregroundColor(Color(annotation.color))
            .scaleEffect(isSelected ? 1.3 : 1.0)
            .position(
                x: annotation.position.x * frameSize.width,
                y: annotation.position.y * frameSize.height
            )
            .animation(.spring(response: 0.3), value: isSelected)
    }
}

struct DetectedPredictionRow: View {
    let prediction: InferenceData.Prediction

    var body: some View {
        HStack {
            Image(systemName: iconForPrediction)
                .foregroundColor(colorForConfidence)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text(prediction.class)
                    .font(.subheadline)
                    .fontWeight(.medium)

                Text("Confidence: \(Int(prediction.confidence * 100))%")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Confidence badge with color based on confidence level
            Text("\(Int(prediction.confidence * 100))%")
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(colorForConfidence.opacity(0.2))
                .foregroundColor(colorForConfidence)
                .cornerRadius(8)
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(8)
    }

    private var iconForPrediction: String {
        return "exclamationmark.triangle.fill"
    }

    private var colorForConfidence: Color {
        if prediction.confidence >= 0.8 {
            return .red
        } else if prediction.confidence >= 0.6 {
            return .orange
        } else {
            return .yellow
        }
    }
}

struct DetailInfoRow: View {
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

struct TagEditorView: View {
    @Binding var tags: [String]
    @Environment(\.dismiss) private var dismiss
    @State private var newTag = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        TextField("Add new tag", text: $newTag)
                            .textInputAutocapitalization(.words)

                        Button {
                            if !newTag.isEmpty {
                                tags.append(newTag)
                                newTag = ""
                            }
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.title2)
                                .foregroundColor(.blue)
                        }
                        .disabled(newTag.isEmpty)
                    }
                }

                Section("Current Tags") {
                    ForEach(tags, id: \.self) { tag in
                        Text(tag)
                    }
                    .onDelete { indexSet in
                        tags.remove(atOffsets: indexSet)
                    }
                }
            }
            .navigationTitle("Edit Tags")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct ChecklistItemPickerView: View {
    let checklistItems: [ChecklistItem]
    let onSelect: (ChecklistItem) -> Void
    let onCancel: () -> Void

    var groupedItems: [String: [ChecklistItem]] {
        Dictionary(grouping: checklistItems) { item in
            item.checklist?.title ?? "Uncategorized"
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if checklistItems.isEmpty {
                    ContentUnavailableView {
                        Label("No Checklist Items", systemImage: "checklist")
                    } description: {
                        Text("Create a checklist with items to assign photos")
                    }
                } else {
                    ForEach(Array(groupedItems.keys.sorted()), id: \.self) { checklistTitle in
                        Section(checklistTitle) {
                            ForEach(groupedItems[checklistTitle] ?? []) { item in
                                Button {
                                    onSelect(item)
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(item.title)
                                                .font(.body)
                                                .foregroundColor(.primary)

                                            HStack(spacing: 8) {
                                                // Priority badge
                                                if item.priority != .medium {
                                                    HStack(spacing: 4) {
                                                        Image(systemName: item.priority.icon)
                                                            .font(.caption2)
                                                        Text(item.priority.rawValue)
                                                            .font(.caption2)
                                                    }
                                                    .padding(.horizontal, 6)
                                                    .padding(.vertical, 2)
                                                    .background(Color(item.priority.color).opacity(0.2))
                                                    .foregroundColor(Color(item.priority.color))
                                                    .cornerRadius(4)
                                                }

                                                // Completion status
                                                if item.isCompleted {
                                                    HStack(spacing: 2) {
                                                        Image(systemName: "checkmark.circle.fill")
                                                            .font(.caption2)
                                                        Text("Complete")
                                                            .font(.caption2)
                                                    }
                                                    .foregroundColor(.green)
                                                }
                                            }
                                        }

                                        Spacer()

                                        // Photo count badge
                                        if !item.photoIds.isEmpty {
                                            Text("\(item.photoIds.count)")
                                                .font(.caption)
                                                .fontWeight(.semibold)
                                                .foregroundColor(.white)
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 4)
                                                .background(Circle().fill(Color.blue))
                                        }
                                    }
                                    .padding(.vertical, 4)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Assign to Item")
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

#Preview {
    NavigationStack {
        PhotoDetailView(photo: Photo(
            s3Url: "https://example.s3.amazonaws.com/sample.jpg",
            s3Key: "photos/sample.jpg",
            tags: ["Roof", "Damage", "Shingles"],
            detectedObjects: [],
            damageDetected: true,
            notes: "Significant hail damage observed on north-facing slope"
        ))
    }
}
