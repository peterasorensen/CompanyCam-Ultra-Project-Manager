//
//  PhotoDetailView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI

struct PhotoDetailView: View {
    let photo: Photo
    @State private var showingBoundingBoxes = true
    @State private var selectedAnnotation: PhotoAnnotation?
    @State private var showingTagEditor = false
    @State private var zoomScale: CGFloat = 1.0

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Photo viewer with overlays
                GeometryReader { geometry in
                    ZStack {
                        // Main photo (placeholder)
                        Rectangle()
                            .fill(Color.gray.opacity(0.3))
                            .overlay(
                                Image(systemName: "photo.fill")
                                    .font(.system(size: 60))
                                    .foregroundColor(.gray)
                            )

                        // Bounding boxes overlay
                        if showingBoundingBoxes {
                            ForEach(photo.detectedObjects) { object in
                                DetectedObjectBoxView(
                                    object: object,
                                    frameSize: geometry.size
                                )
                            }
                        }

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

                    // Detected objects
                    if !photo.detectedObjects.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("AI Detections")
                                .font(.headline)

                            ForEach(photo.detectedObjects) { object in
                                DetectedObjectRow(object: object)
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
        .sheet(isPresented: $showingTagEditor) {
            TagEditorView(tags: Binding(
                get: { photo.tags },
                set: { _ in }
            ))
        }
    }
}

struct DetectedObjectBoxView: View {
    let object: DetectedObject
    let frameSize: CGSize

    var body: some View {
        let rect = CGRect(
            x: object.boundingBox.x * frameSize.width,
            y: object.boundingBox.y * frameSize.height,
            width: object.boundingBox.width * frameSize.width,
            height: object.boundingBox.height * frameSize.height
        )

        ZStack(alignment: .topLeading) {
            Rectangle()
                .stroke(color, lineWidth: 2)
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)

            Text("\(object.label) \(Int(object.confidence * 100))%")
                .font(.caption2)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(color)
                .cornerRadius(4)
                .position(x: rect.minX + 40, y: rect.minY - 10)
        }
    }

    private var color: Color {
        switch object.objectType {
        case .damage: return .red
        case .material: return .green
        case .equipment: return .blue
        case .general: return .yellow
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

struct DetectedObjectRow: View {
    let object: DetectedObject

    var body: some View {
        HStack {
            Image(systemName: iconForType(object.objectType))
                .foregroundColor(colorForType(object.objectType))
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text(object.label)
                    .font(.subheadline)
                    .fontWeight(.medium)

                Text(object.objectType.rawValue)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Text("\(Int(object.confidence * 100))%")
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.blue.opacity(0.2))
                .foregroundColor(.blue)
                .cornerRadius(8)
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(8)
    }

    private func iconForType(_ type: DetectedObjectType) -> String {
        switch type {
        case .damage: return "exclamationmark.triangle.fill"
        case .material: return "cube.fill"
        case .equipment: return "wrench.and.screwdriver.fill"
        case .general: return "eye.fill"
        }
    }

    private func colorForType(_ type: DetectedObjectType) -> Color {
        switch type {
        case .damage: return .red
        case .material: return .green
        case .equipment: return .blue
        case .general: return .orange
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

#Preview {
    NavigationStack {
        PhotoDetailView(photo: Photo(
            imageName: "sample",
            tags: ["Roof", "Damage", "Shingles"],
            detectedObjects: [],
            damageDetected: true,
            notes: "Significant hail damage observed on north-facing slope"
        ))
    }
}
