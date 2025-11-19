//
//  VideoRecorderView.swift
//  CompanyCamProjectManagement
//
//  Video recording view for checklist items
//

import SwiftUI
import SwiftData
import AVFoundation
import PhotosUI

struct VideoRecorderView: View {
    let projectId: String?
    let checklistId: String?
    let checklistItemId: String?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @StateObject private var viewModel = VideoRecorderViewModel()
    @State private var showingVideoPicker = false
    @State private var selectedVideoItem: PhotosPickerItem?
    @State private var recordedVideoURL: URL?
    @State private var showingPreview = false

    var body: some View {
        NavigationStack {
            ZStack {
                // Camera preview
                if viewModel.isRecording || !viewModel.hasRecorded {
                    CameraPreviewView(session: viewModel.session)
                        .ignoresSafeArea()
                }

                VStack {
                    // Top controls
                    HStack {
                        Button("Cancel") {
                            dismiss()
                        }
                        .foregroundColor(.white)
                        .padding()

                        Spacer()

                        // Recording timer
                        if viewModel.isRecording {
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(Color.red)
                                    .frame(width: 12, height: 12)
                                    .opacity(viewModel.isRecording ? 1 : 0)
                                    .animation(.easeInOut(duration: 0.8).repeatForever(), value: viewModel.isRecording)

                                Text(formatTime(viewModel.recordingDuration))
                                    .font(.headline)
                                    .foregroundColor(.white)
                                    .monospacedDigit()
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(.ultraThinMaterial)
                            .cornerRadius(20)
                        }

                        Spacer()

                        // Flash control
                        Button {
                            viewModel.toggleTorch()
                        } label: {
                            Image(systemName: viewModel.isTorchOn ? "bolt.fill" : "bolt.slash.fill")
                                .font(.title2)
                                .foregroundColor(.white)
                                .padding()
                                .background(.ultraThinMaterial)
                                .clipShape(Circle())
                        }
                    }
                    .padding()

                    Spacer()

                    // Bottom controls
                    HStack(spacing: 40) {
                        // Gallery picker
                        PhotosPicker(selection: $selectedVideoItem, matching: .videos) {
                            Image(systemName: "photo.on.rectangle")
                                .font(.title2)
                                .foregroundColor(.white)
                                .frame(width: 60, height: 60)
                                .background(.ultraThinMaterial)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }

                        // Record button
                        Button {
                            if viewModel.isRecording {
                                viewModel.stopRecording { url in
                                    recordedVideoURL = url
                                    showingPreview = true
                                }
                            } else {
                                viewModel.startRecording()
                            }
                        } label: {
                            ZStack {
                                Circle()
                                    .stroke(Color.white, lineWidth: 4)
                                    .frame(width: 80, height: 80)

                                if viewModel.isRecording {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color.red)
                                        .frame(width: 32, height: 32)
                                } else {
                                    Circle()
                                        .fill(Color.red)
                                        .frame(width: 68, height: 68)
                                }
                            }
                        }

                        // Switch camera
                        Button {
                            viewModel.toggleCamera()
                        } label: {
                            Image(systemName: "arrow.triangle.2.circlepath.camera")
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
            .navigationBarHidden(true)
            .onAppear {
                viewModel.startSession()
            }
            .onDisappear {
                viewModel.stopSession()
            }
            .onChange(of: selectedVideoItem) { newItem in
                Task {
                    if let newItem = newItem,
                       let movie = try? await newItem.loadTransferable(type: VideoTransferable.self) {
                        recordedVideoURL = movie.url
                        showingPreview = true
                    }
                }
            }
            .sheet(isPresented: $showingPreview) {
                if let videoURL = recordedVideoURL {
                    VideoPreviewView(
                        videoURL: videoURL,
                        projectId: projectId,
                        checklistId: checklistId,
                        checklistItemId: checklistItemId
                    )
                }
            }
        }
    }

    private func formatTime(_ seconds: Int) -> String {
        let minutes = seconds / 60
        let remainingSeconds = seconds % 60
        return String(format: "%02d:%02d", minutes, remainingSeconds)
    }
}

// MARK: - Video Recorder ViewModel

class VideoRecorderViewModel: NSObject, ObservableObject {
    @Published var session = AVCaptureSession()
    @Published var isRecording = false
    @Published var hasRecorded = false
    @Published var recordingDuration = 0
    @Published var isTorchOn = false

    private var movieOutput = AVCaptureMovieFileOutput()
    private var currentCamera: AVCaptureDevice.Position = .back
    private var recordingTimer: Timer?
    private var recordingCompletion: ((URL) -> Void)?

    override init() {
        super.init()
        setupCamera()
    }

    func setupCamera() {
        session.beginConfiguration()

        // Set session preset for video
        session.sessionPreset = .high

        // Add camera input
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: currentCamera),
              let input = try? AVCaptureDeviceInput(device: device) else {
            session.commitConfiguration()
            return
        }

        if session.canAddInput(input) {
            session.addInput(input)
        }

        // Add audio input
        if let audioDevice = AVCaptureDevice.default(for: .audio),
           let audioInput = try? AVCaptureDeviceInput(device: audioDevice) {
            if session.canAddInput(audioInput) {
                session.addInput(audioInput)
            }
        }

        // Add movie output
        if session.canAddOutput(movieOutput) {
            session.addOutput(movieOutput)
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

    func toggleCamera() {
        session.beginConfiguration()

        // Remove existing inputs
        session.inputs.forEach { session.removeInput($0) }

        // Switch camera position
        currentCamera = currentCamera == .back ? .front : .back

        // Add new video input
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: currentCamera),
              let input = try? AVCaptureDeviceInput(device: device) else {
            session.commitConfiguration()
            return
        }

        if session.canAddInput(input) {
            session.addInput(input)
        }

        // Re-add audio input
        if let audioDevice = AVCaptureDevice.default(for: .audio),
           let audioInput = try? AVCaptureDeviceInput(device: audioDevice) {
            if session.canAddInput(audioInput) {
                session.addInput(audioInput)
            }
        }

        session.commitConfiguration()
    }

    func toggleTorch() {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: currentCamera) else {
            return
        }

        if device.hasTorch {
            try? device.lockForConfiguration()
            if device.torchMode == .on {
                device.torchMode = .off
                isTorchOn = false
            } else {
                device.torchMode = .on
                isTorchOn = true
            }
            device.unlockForConfiguration()
        }
    }

    func startRecording() {
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("video_\(Date().timeIntervalSince1970).mov")

        movieOutput.startRecording(to: tempURL, recordingDelegate: self)
        isRecording = true
        recordingDuration = 0

        // Start timer
        recordingTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.recordingDuration += 1
        }
    }

    func stopRecording(completion: @escaping (URL) -> Void) {
        recordingCompletion = completion
        movieOutput.stopRecording()
        isRecording = false
        hasRecorded = true
        recordingTimer?.invalidate()
        recordingTimer = nil
    }
}

// MARK: - AVCaptureFileOutputRecordingDelegate

extension VideoRecorderViewModel: AVCaptureFileOutputRecordingDelegate {
    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
        if let error = error {
            print("Error recording video: \(error.localizedDescription)")
            return
        }

        DispatchQueue.main.async { [weak self] in
            self?.recordingCompletion?(outputFileURL)
        }
    }
}

// MARK: - Video Preview View

struct VideoPreviewView: View {
    let videoURL: URL
    let projectId: String?
    let checklistId: String?
    let checklistItemId: String?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var player: AVPlayer?
    @State private var showError = false
    @State private var errorMessage = ""

    var body: some View {
        NavigationStack {
            ZStack {
                if let player = player {
                    VideoPlayer(player: player)
                        .ignoresSafeArea()
                } else {
                    Color.black
                        .ignoresSafeArea()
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
                    Text("Video Preview")
                        .font(.headline)
                }

                ToolbarItem(placement: .primaryAction) {
                    Button("Save") {
                        saveVideo()
                    }
                }
            }
            .onAppear {
                player = AVPlayer(url: videoURL)
                player?.play()
            }
            .onDisappear {
                player?.pause()
            }
            .alert("Save Error", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func saveVideo() {
        Task {
            do {
                // Save video to documents directory
                let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                let videoId = UUID().uuidString
                let fileName = "video_\(videoId).mov"
                let destinationURL = documentsPath.appendingPathComponent(fileName)

                // Copy video file
                try FileManager.default.copyItem(at: videoURL, to: destinationURL)

                // Update checklist item with video reference
                if let checklistItemId = checklistItemId,
                   let itemUUID = UUID(uuidString: checklistItemId) {
                    let descriptor = FetchDescriptor<ChecklistItem>(
                        predicate: #Predicate { $0.id == itemUUID }
                    )
                    if let checklistItem = try? modelContext.fetch(descriptor).first {
                        checklistItem.addVideo(videoId: videoId)

                        // Create MediaAttachment
                        let fileSize = try FileManager.default.attributesOfItem(atPath: destinationURL.path)[.size] as? Int64 ?? 0
                        let attachment = MediaAttachment(
                            type: .video,
                            url: destinationURL.path,
                            fileName: fileName,
                            fileSize: fileSize,
                            mimeType: "video/quicktime",
                            uploadedBy: "current_user"
                        )

                        checklistItem.addAttachment(attachment)
                        modelContext.insert(attachment)
                        try modelContext.save()
                    }
                }

                await MainActor.run {
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    errorMessage = "Failed to save video: \(error.localizedDescription)"
                    showError = true
                }
            }
        }
    }
}

// MARK: - Video Player

import AVKit

struct VideoPlayer: UIViewControllerRepresentable {
    let player: AVPlayer

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = player
        controller.showsPlaybackControls = true
        return controller
    }

    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {
        // No updates needed
    }
}

// MARK: - Video Transferable

struct VideoTransferable: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { video in
            SentTransferredFile(video.url)
        } importing: { received in
            let copy = URL.documentsDirectory.appending(path: "video_\(Date().timeIntervalSince1970).mov")
            try FileManager.default.copyItem(at: received.file, to: copy)
            return Self(url: copy)
        }
    }
}

#Preview {
    VideoRecorderView(projectId: nil, checklistId: nil, checklistItemId: nil)
}
