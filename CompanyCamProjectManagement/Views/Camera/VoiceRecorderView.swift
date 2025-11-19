//
//  VoiceRecorderView.swift
//  CompanyCamProjectManagement
//
//  Voice recording view for checklist items
//

import SwiftUI
import SwiftData
import AVFoundation

struct VoiceRecorderView: View {
    let checklistItemId: String?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @StateObject private var viewModel = VoiceRecorderViewModel()
    @State private var showError = false
    @State private var errorMessage = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 40) {
                Spacer()

                // Waveform visualization
                VStack(spacing: 20) {
                    if viewModel.isRecording {
                        SimpleWaveformView(amplitude: viewModel.audioLevel)
                            .frame(height: 100)
                            .padding(.horizontal)
                    } else {
                        Image(systemName: "waveform")
                            .font(.system(size: 80))
                            .foregroundColor(.blue.opacity(0.3))
                    }

                    // Recording timer
                    Text(formatTime(viewModel.recordingDuration))
                        .font(.system(size: 48, weight: .light, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(viewModel.isRecording ? .red : .primary)
                }

                Spacer()

                // Recording status
                Text(viewModel.isRecording ? "Recording..." : viewModel.hasRecorded ? "Recording Complete" : "Tap to Start")
                    .font(.headline)
                    .foregroundColor(.secondary)

                // Record button
                Button {
                    if viewModel.isRecording {
                        viewModel.stopRecording()
                    } else {
                        viewModel.startRecording()
                    }
                } label: {
                    ZStack {
                        Circle()
                            .fill(viewModel.isRecording ? Color.red : Color.blue)
                            .frame(width: 80, height: 80)
                            .shadow(color: viewModel.isRecording ? .red.opacity(0.5) : .blue.opacity(0.5), radius: 10)

                        Image(systemName: viewModel.isRecording ? "stop.fill" : "mic.fill")
                            .font(.title)
                            .foregroundColor(.white)
                    }
                }
                .scaleEffect(viewModel.isRecording ? 1.1 : 1.0)
                .animation(.easeInOut(duration: 0.3), value: viewModel.isRecording)

                // Action buttons
                if viewModel.hasRecorded {
                    HStack(spacing: 20) {
                        Button {
                            viewModel.playRecording()
                        } label: {
                            HStack {
                                Image(systemName: viewModel.isPlaying ? "pause.fill" : "play.fill")
                                Text(viewModel.isPlaying ? "Pause" : "Play")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.gray.opacity(0.2))
                            .cornerRadius(12)
                        }

                        Button {
                            viewModel.deleteRecording()
                        } label: {
                            HStack {
                                Image(systemName: "trash")
                                Text("Delete")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.red.opacity(0.2))
                            .foregroundColor(.red)
                            .cornerRadius(12)
                        }
                    }
                    .padding(.horizontal)
                }

                Spacer()
            }
            .padding()
            .navigationTitle("Voice Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .primaryAction) {
                    Button("Save") {
                        saveRecording()
                    }
                    .disabled(!viewModel.hasRecorded)
                }
            }
            .onAppear {
                viewModel.setupAudioSession()
            }
            .onDisappear {
                viewModel.cleanup()
            }
            .alert("Error", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func formatTime(_ seconds: Int) -> String {
        let minutes = seconds / 60
        let remainingSeconds = seconds % 60
        return String(format: "%02d:%02d", minutes, remainingSeconds)
    }

    private func saveRecording() {
        guard let recordingURL = viewModel.recordingURL else {
            errorMessage = "No recording found"
            showError = true
            return
        }

        Task {
            do {
                // Save audio to documents directory
                let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                let audioId = UUID().uuidString
                let fileName = "voice_\(audioId).m4a"
                let destinationURL = documentsPath.appendingPathComponent(fileName)

                // Copy audio file
                try FileManager.default.copyItem(at: recordingURL, to: destinationURL)

                // Update checklist item with voice note reference
                if let checklistItemId = checklistItemId,
                   let itemUUID = UUID(uuidString: checklistItemId) {
                    let descriptor = FetchDescriptor<ChecklistItem>(
                        predicate: #Predicate { $0.id == itemUUID }
                    )
                    if let checklistItem = try? modelContext.fetch(descriptor).first {
                        checklistItem.addVoiceNote(url: destinationURL.path)

                        // Create MediaAttachment
                        let fileSize = try FileManager.default.attributesOfItem(atPath: destinationURL.path)[.size] as? Int64 ?? 0
                        let attachment = MediaAttachment(
                            type: .voiceNote,
                            url: destinationURL.path,
                            fileName: fileName,
                            fileSize: fileSize,
                            mimeType: "audio/m4a",
                            uploadedBy: "current_user"
                        )
                        attachment.duration = TimeInterval(viewModel.recordingDuration)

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
                    errorMessage = "Failed to save recording: \(error.localizedDescription)"
                    showError = true
                }
            }
        }
    }
}

// MARK: - Voice Recorder ViewModel

class VoiceRecorderViewModel: NSObject, ObservableObject {
    @Published var isRecording = false
    @Published var hasRecorded = false
    @Published var recordingDuration = 0
    @Published var isPlaying = false
    @Published var audioLevel: CGFloat = 0.0

    var recordingURL: URL?
    private var audioRecorder: AVAudioRecorder?
    private var audioPlayer: AVAudioPlayer?
    private var recordingTimer: Timer?
    private var levelTimer: Timer?

    func setupAudioSession() {
        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try audioSession.setActive(true)
        } catch {
            print("Failed to set up audio session: \(error)")
        }
    }

    func startRecording() {
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("voice_\(Date().timeIntervalSince1970).m4a")
        recordingURL = tempURL

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 2,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        do {
            audioRecorder = try AVAudioRecorder(url: tempURL, settings: settings)
            audioRecorder?.isMeteringEnabled = true
            audioRecorder?.record()

            isRecording = true
            recordingDuration = 0

            // Start duration timer
            recordingTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                self?.recordingDuration += 1
            }

            // Start level monitoring timer
            levelTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
                self?.updateAudioLevel()
            }
        } catch {
            print("Failed to start recording: \(error)")
        }
    }

    func stopRecording() {
        audioRecorder?.stop()
        isRecording = false
        hasRecorded = true
        recordingTimer?.invalidate()
        levelTimer?.invalidate()
        audioLevel = 0.0
    }

    func playRecording() {
        guard let url = recordingURL else { return }

        if isPlaying {
            audioPlayer?.pause()
            isPlaying = false
        } else {
            do {
                audioPlayer = try AVAudioPlayer(contentsOf: url)
                audioPlayer?.delegate = self
                audioPlayer?.play()
                isPlaying = true
            } catch {
                print("Failed to play recording: \(error)")
            }
        }
    }

    func deleteRecording() {
        if let url = recordingURL {
            try? FileManager.default.removeItem(at: url)
        }
        recordingURL = nil
        hasRecorded = false
        recordingDuration = 0
        audioLevel = 0.0
    }

    func cleanup() {
        audioRecorder?.stop()
        audioPlayer?.stop()
        recordingTimer?.invalidate()
        levelTimer?.invalidate()
    }

    private func updateAudioLevel() {
        guard let recorder = audioRecorder, recorder.isRecording else { return }
        recorder.updateMeters()
        let power = recorder.averagePower(forChannel: 0)
        let normalizedPower = max(0.0, CGFloat((power + 60.0) / 60.0))
        audioLevel = normalizedPower
    }
}

// MARK: - AVAudioPlayerDelegate

extension VoiceRecorderViewModel: AVAudioPlayerDelegate {
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        isPlaying = false
    }
}

// MARK: - Waveform View

struct SimpleWaveformView: View {
    let amplitude: CGFloat
    let barCount = 30

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<barCount, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(
                        LinearGradient(
                            colors: [.blue, .blue.opacity(0.6)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 4)
                    .frame(height: calculateHeight(for: index))
                    .animation(.easeInOut(duration: 0.1), value: amplitude)
            }
        }
    }

    private func calculateHeight(for index: Int) -> CGFloat {
        let baseHeight: CGFloat = 20
        let maxHeight: CGFloat = 100

        // Create wave pattern
        let wave = sin(Double(index) * 0.4 + Double(amplitude) * 10.0)
        let normalizedWave = (wave + 1.0) / 2.0

        // Apply amplitude
        let height = baseHeight + (maxHeight - baseHeight) * CGFloat(normalizedWave) * amplitude

        return max(baseHeight, height)
    }
}

#Preview {
    VoiceRecorderView(checklistItemId: nil)
}
