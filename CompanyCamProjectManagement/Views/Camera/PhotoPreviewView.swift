//
//  PhotoPreviewView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI

struct PhotoPreviewView: View {
    let image: UIImage
    let detectionMode: DetectionMode
    @Environment(\.dismiss) private var dismiss
    @State private var showingAnalysis = false
    @State private var tags: [String] = []
    @State private var notes = ""
    @State private var isAnalyzing = true

    var body: some View {
        NavigationStack {
            ZStack {
                // Photo
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .ignoresSafeArea()

                // Analysis overlay
                if showingAnalysis {
                    VStack {
                        Spacer()

                        AnalysisResultsView(
                            detectionMode: detectionMode,
                            tags: $tags,
                            isAnalyzing: $isAnalyzing
                        )
                        .transition(.move(edge: .bottom))
                    }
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
                        Image(systemName: "brain")
                            .foregroundColor(.blue)
                        Text(isAnalyzing ? "Analyzing..." : "Analysis Complete")
                            .font(.headline)
                    }
                }

                ToolbarItem(placement: .primaryAction) {
                    Button("Save") {
                        savePhoto()
                    }
                }
            }
            .onAppear {
                performAIAnalysis()
                showingAnalysis = true
            }
        }
    }

    private func performAIAnalysis() {
        // Simulate AI analysis
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation {
                isAnalyzing = false

                switch detectionMode {
                case .damage:
                    tags = ["Roof Damage", "Hail Impact", "Missing Shingles"]
                case .materials:
                    tags = ["Shingles (Est. 50)", "Plywood (Est. 12)", "Tar Paper"]
                case .general:
                    tags = ["Residential Roof", "Asphalt Shingles", "Two-story"]
                }
            }
        }
    }

    private func savePhoto() {
        // Save photo with AI analysis
        dismiss()
    }
}

struct AnalysisResultsView: View {
    let detectionMode: DetectionMode
    @Binding var tags: [String]
    @Binding var isAnalyzing: Bool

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
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: detectionMode.icon)
                            .foregroundColor(.blue)
                        Text("Detected \(detectionMode.rawValue)")
                            .font(.headline)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(tags, id: \.self) { tag in
                                TagChip(text: tag)
                            }
                        }
                    }

                    if detectionMode == .damage {
                        DamageDetailsView()
                    } else if detectionMode == .materials {
                        MaterialDetailsView()
                    }
                }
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

struct DamageDetailsView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Damage Assessment")
                .font(.subheadline)
                .fontWeight(.semibold)

            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Severity")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    HStack {
                        Circle()
                            .fill(Color.orange)
                            .frame(width: 8, height: 8)
                        Text("Moderate")
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                }

                Spacer()

                VStack(alignment: .leading, spacing: 4) {
                    Text("Affected Area")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("~45 sq ft")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }

                Spacer()

                VStack(alignment: .leading, spacing: 4) {
                    Text("Confidence")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("92%")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.blue)
                }
            }
        }
        .padding()
        .background(Color.orange.opacity(0.1))
        .cornerRadius(12)
    }
}

struct MaterialDetailsView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Material Estimates")
                .font(.subheadline)
                .fontWeight(.semibold)

            VStack(spacing: 8) {
                MaterialRow(name: "Shingles", quantity: "50 bundles", icon: "square.stack.3d.up.fill")
                MaterialRow(name: "Plywood", quantity: "12 sheets", icon: "square.on.square")
                MaterialRow(name: "Tar Paper", quantity: "3 rolls", icon: "scroll.fill")
            }
        }
        .padding()
        .background(Color.green.opacity(0.1))
        .cornerRadius(12)
    }
}

struct MaterialRow: View {
    let name: String
    let quantity: String
    let icon: String

    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.blue)
                .frame(width: 24)

            Text(name)
                .font(.subheadline)

            Spacer()

            Text(quantity)
                .font(.subheadline)
                .fontWeight(.medium)
        }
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

#Preview {
    PhotoPreviewView(
        image: UIImage(systemName: "photo")!,
        detectionMode: .damage
    )
}
