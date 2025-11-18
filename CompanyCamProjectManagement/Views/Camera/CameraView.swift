//
//  CameraView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI
import AVFoundation
import PhotosUI

struct CameraView: View {
    let projectId: String?
    let checklistId: String?

    @StateObject private var viewModel = CameraViewModel()
    @State private var showingPhotoPreview = false
    @State private var capturedImage: UIImage?
    @State private var showingAIOverlay = true
    @State private var detectionMode: DetectionMode = .damage
    @State private var selectedPhotoItem: PhotosPickerItem?

    init(projectId: String? = nil, checklistId: String? = nil) {
        self.projectId = projectId
        self.checklistId = checklistId
    }

    var body: some View {
        NavigationStack {
            ZStack {
                // Camera preview
                CameraPreviewView(session: viewModel.session)
                    .ignoresSafeArea()

                // AI Overlay
                if showingAIOverlay && viewModel.isDetecting {
                    AIOverlayView(detectedObjects: viewModel.detectedObjects)
                }

                // Controls overlay
                VStack {
                    // Top controls
                    HStack {
                        // Flash control
                        Button {
                            viewModel.toggleFlash()
                        } label: {
                            Image(systemName: viewModel.flashMode == .on ? "bolt.fill" : "bolt.slash.fill")
                                .font(.title2)
                                .foregroundColor(.white)
                                .padding()
                                .background(.ultraThinMaterial)
                                .clipShape(Circle())
                        }

                        Spacer()

                        // AI toggle
                        Button {
                            withAnimation {
                                showingAIOverlay.toggle()
                            }
                        } label: {
                            HStack {
                                Image(systemName: "brain")
                                Text(showingAIOverlay ? "AI On" : "AI Off")
                                    .font(.caption)
                                    .fontWeight(.medium)
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(showingAIOverlay ? Color.blue : Color.gray)
                            .clipShape(Capsule())
                        }

                        Spacer()

                        // Settings
                        Menu {
                            Picker("Detection Mode", selection: $detectionMode) {
                                ForEach(DetectionMode.allCases, id: \.self) { mode in
                                    Label(mode.rawValue, systemImage: mode.icon)
                                        .tag(mode)
                                }
                            }

                            Divider()

                            Button {
                                viewModel.toggleCamera()
                            } label: {
                                Label("Switch Camera", systemImage: "arrow.triangle.2.circlepath.camera")
                            }
                        } label: {
                            Image(systemName: "gear")
                                .font(.title2)
                                .foregroundColor(.white)
                                .padding()
                                .background(.ultraThinMaterial)
                                .clipShape(Circle())
                        }
                    }
                    .padding()

                    Spacer()

                    // Detection mode indicator
                    if showingAIOverlay {
                        HStack {
                            Image(systemName: detectionMode.icon)
                            Text("Detecting: \(detectionMode.rawValue)")
                                .font(.caption)
                                .fontWeight(.medium)
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(.ultraThinMaterial)
                        .clipShape(Capsule())
                    }

                    Spacer()

                    // Bottom controls
                    HStack(spacing: 40) {
                        // Gallery - PhotosPicker
                        PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                            Image(systemName: "photo.on.rectangle")
                                .font(.title2)
                                .foregroundColor(.white)
                                .frame(width: 60, height: 60)
                                .background(.ultraThinMaterial)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }

                        // Capture button
                        Button {
                            viewModel.capturePhoto { image in
                                capturedImage = image
                            }
                        } label: {
                            ZStack {
                                Circle()
                                    .stroke(Color.white, lineWidth: 4)
                                    .frame(width: 80, height: 80)

                                Circle()
                                    .fill(Color.white)
                                    .frame(width: 68, height: 68)
                            }
                        }

                        // Batch mode
                        Button {
                            // Toggle batch mode
                        } label: {
                            Image(systemName: "square.grid.3x3")
                                .font(.title2)
                                .foregroundColor(.white)
                                .frame(width: 60, height: 60)
                                .background(.ultraThinMaterial)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("Camera")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarHidden(true)
            .onAppear {
                viewModel.startSession()
            }
            .onDisappear {
                viewModel.stopSession()
            }
            .onChange(of: capturedImage) { newImage in
                if newImage != nil {
                    showingPhotoPreview = true
                }
            }
            .onChange(of: selectedPhotoItem) { newItem in
                Task {
                    if let newItem = newItem {
                        if let data = try? await newItem.loadTransferable(type: Data.self),
                           let image = UIImage(data: data) {
                            capturedImage = image
                        }
                    }
                }
            }
            .sheet(isPresented: $showingPhotoPreview) {
                if let image = capturedImage {
                    PhotoPreviewView(
                        image: image,
                        detectionMode: detectionMode,
                        projectId: projectId,
                        checklistId: checklistId
                    )
                } else {
                    // Fallback in case image is nil - should never happen
                    Text("Error: No image captured")
                        .foregroundColor(.red)
                        .padding()
                }
            }
        }
    }
}

enum DetectionMode: String, CaseIterable {
    case damage = "Damage"
    case materials = "Materials"
    case general = "General"

    var icon: String {
        switch self {
        case .damage: return "exclamationmark.triangle.fill"
        case .materials: return "cube.fill"
        case .general: return "eye.fill"
        }
    }
}

struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        let previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(previewLayer)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        if let previewLayer = uiView.layer.sublayers?.first as? AVCaptureVideoPreviewLayer {
            DispatchQueue.main.async {
                previewLayer.frame = uiView.bounds
            }
        }
    }
}

struct AIOverlayView: View {
    let detectedObjects: [DetectedObjectOverlay]

    var body: some View {
        GeometryReader { geometry in
            ForEach(detectedObjects) { object in
                BoundingBoxView(
                    object: object,
                    frameSize: geometry.size
                )
            }
        }
    }
}

struct BoundingBoxView: View {
    let object: DetectedObjectOverlay
    let frameSize: CGSize

    var body: some View {
        let rect = calculateRect()

        ZStack(alignment: .topLeading) {
            Rectangle()
                .stroke(color, lineWidth: 3)
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)

            // Label
            Text("\(object.label) \(Int(object.confidence * 100))%")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(color)
                .cornerRadius(4)
                .position(x: rect.minX + 40, y: rect.minY - 12)
        }
        .animation(.spring(response: 0.3), value: object.boundingBox)
    }

    private var color: Color {
        switch object.type {
        case .damage: return .red
        case .material: return .green
        case .equipment: return .blue
        case .general: return .yellow
        }
    }

    private func calculateRect() -> CGRect {
        CGRect(
            x: object.boundingBox.x * frameSize.width,
            y: object.boundingBox.y * frameSize.height,
            width: object.boundingBox.width * frameSize.width,
            height: object.boundingBox.height * frameSize.height
        )
    }
}

struct DetectedObjectOverlay: Identifiable {
    let id = UUID()
    let label: String
    let confidence: Double
    let boundingBox: BoundingBoxOverlay
    let type: DetectedObjectType
}

struct BoundingBoxOverlay: Equatable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double
}

class CameraViewModel: NSObject, ObservableObject {
    @Published var session = AVCaptureSession()
    @Published var flashMode: AVCaptureDevice.FlashMode = .off
    @Published var isDetecting = false
    @Published var detectedObjects: [DetectedObjectOverlay] = []

    private var videoOutput = AVCaptureVideoDataOutput()
    private var photoOutput = AVCapturePhotoOutput()
    private var currentCamera: AVCaptureDevice.Position = .back
    private var photoCompletion: ((UIImage) -> Void)?

    override init() {
        super.init()
        setupCamera()
        // No mock detection - only show real detections from backend
    }

    func setupCamera() {
        session.beginConfiguration()

        // Add camera input
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: currentCamera),
              let input = try? AVCaptureDeviceInput(device: device) else {
            session.commitConfiguration()
            return
        }

        if session.canAddInput(input) {
            session.addInput(input)
        }

        // Add photo output
        if session.canAddOutput(photoOutput) {
            session.addOutput(photoOutput)
        }

        session.commitConfiguration()
    }

    func startSession() {
        if !session.isRunning {
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                self?.session.startRunning()
            }
        }
    }

    func stopSession() {
        if session.isRunning {
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                self?.session.stopRunning()
            }
        }
    }

    func toggleFlash() {
        flashMode = flashMode == .on ? .off : .on
    }

    func toggleCamera() {
        session.beginConfiguration()

        // Remove existing inputs
        session.inputs.forEach { session.removeInput($0) }

        // Switch camera position
        currentCamera = currentCamera == .back ? .front : .back

        // Add new input
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: currentCamera),
              let input = try? AVCaptureDeviceInput(device: device) else {
            session.commitConfiguration()
            return
        }

        if session.canAddInput(input) {
            session.addInput(input)
        }

        session.commitConfiguration()
    }

    func capturePhoto(completion: @escaping (UIImage) -> Void) {
        photoCompletion = completion

        let settings = AVCapturePhotoSettings()
        settings.flashMode = flashMode

        photoOutput.capturePhoto(with: settings, delegate: self)
    }

}

extension CameraViewModel: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        guard let imageData = photo.fileDataRepresentation(),
              let image = UIImage(data: imageData) else {
            return
        }

        DispatchQueue.main.async { [weak self] in
            self?.photoCompletion?(image)
        }
    }
}

#Preview {
    CameraView()
}
