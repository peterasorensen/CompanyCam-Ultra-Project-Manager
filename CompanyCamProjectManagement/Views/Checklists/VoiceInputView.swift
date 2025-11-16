//
//  VoiceInputView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI
import AVFoundation

struct VoiceInputView: View {
    @Bindable var checklist: Checklist
    @Environment(\.dismiss) private var dismiss
    @StateObject private var voiceRecorder = VoiceRecorder()

    @State private var recognizedText = ""
    @State private var processedCommand: VoiceCommand?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Spacer()

                // Waveform visualization
                if voiceRecorder.isRecording {
                    VStack(spacing: 20) {
                        WaveformView(audioLevel: voiceRecorder.audioLevel)
                            .frame(height: 200)
                            .padding(.horizontal)

                        // Audio level indicator
                        HStack(spacing: 4) {
                            ForEach(0..<40, id: \.self) { index in
                                Circle()
                                    .fill(Color.blue.opacity(Double(index) < Double(voiceRecorder.audioLevel * 40) ? 0.8 : 0.2))
                                    .frame(width: 4, height: 4)
                            }
                        }
                        .padding(.horizontal)
                    }
                } else {
                    VStack(spacing: 16) {
                        Image(systemName: "waveform")
                            .font(.system(size: 100))
                            .foregroundColor(.blue.opacity(0.3))

                        Text("Ready to record")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                }

                // Status text
                Text(statusText)
                    .font(.headline)
                    .foregroundColor(.primary)
                    .padding()

                // Recognized text
                if !recognizedText.isEmpty {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Recognized:")
                                .font(.caption)
                                .foregroundColor(.secondary)

                            Text(recognizedText)
                                .font(.body)
                                .padding()
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.gray.opacity(0.1))
                                .cornerRadius(12)

                            if let command = processedCommand {
                                CommandPreviewView(command: command)
                            }
                        }
                        .padding()
                    }
                    .frame(maxHeight: 300)
                }

                Spacer()

                // Record button
                Button {
                    if voiceRecorder.isRecording {
                        stopRecording()
                    } else {
                        startRecording()
                    }
                } label: {
                    ZStack {
                        Circle()
                            .fill(voiceRecorder.isRecording ? Color.red : Color.blue)
                            .frame(width: 80, height: 80)

                        if voiceRecorder.isRecording {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.white)
                                .frame(width: 30, height: 30)
                        } else {
                            Image(systemName: "mic.fill")
                                .font(.title)
                                .foregroundColor(.white)
                        }
                    }
                    .scaleEffect(voiceRecorder.isRecording ? 1.1 : 1.0)
                    .animation(.spring(response: 0.3), value: voiceRecorder.isRecording)
                }
                .padding(.bottom, 40)

                Text(voiceRecorder.isRecording ? "Tap to stop" : "Tap to record")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.bottom, 20)

                // Action buttons
                if processedCommand != nil {
                    HStack(spacing: 16) {
                        Button("Cancel") {
                            dismiss()
                        }
                        .buttonStyle(.bordered)
                        .frame(maxWidth: .infinity)

                        Button("Apply") {
                            applyCommand()
                        }
                        .buttonStyle(.borderedProminent)
                        .frame(maxWidth: .infinity)
                    }
                    .padding()
                }
            }
            .navigationTitle("Voice Input")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if processedCommand == nil {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Done") {
                            dismiss()
                        }
                    }
                }
            }
        }
    }

    private var statusText: String {
        if voiceRecorder.isRecording {
            return "Listening..."
        } else if voiceRecorder.isProcessing {
            return "Processing..."
        } else if !recognizedText.isEmpty {
            return "Ready to apply"
        } else {
            return "Tap the microphone to start"
        }
    }

    private func startRecording() {
        recognizedText = ""
        processedCommand = nil
        voiceRecorder.startRecording()
    }

    private func stopRecording() {
        voiceRecorder.stopRecording { text in
            recognizedText = text
            processCommand(text)
        }
    }

    private func processCommand(_ text: String) {
        // Simple command processing (mock implementation)
        let lowercased = text.lowercased()

        if lowercased.contains("complete") || lowercased.contains("done") {
            // Find task to complete
            if let taskTitle = extractTaskTitle(from: lowercased) {
                processedCommand = .completeTask(taskTitle: taskTitle)
            }
        } else if lowercased.contains("add") || lowercased.contains("create") {
            // Extract new task
            if let taskTitle = extractNewTaskTitle(from: lowercased) {
                processedCommand = .addTask(taskTitle: taskTitle)
            }
        } else if lowercased.contains("what") && (lowercased.contains("next") || lowercased.contains("remaining")) {
            processedCommand = .queryNext
        }
    }

    private func extractTaskTitle(from text: String) -> String? {
        // Simple extraction - in production, use more sophisticated NLP
        let words = text.components(separatedBy: " ")
        if let completeIndex = words.firstIndex(where: { $0.contains("complete") || $0.contains("done") }) {
            let taskWords = words.dropFirst(completeIndex + 1)
            return taskWords.joined(separator: " ").trimmingCharacters(in: .whitespaces)
        }
        return nil
    }

    private func extractNewTaskTitle(from text: String) -> String? {
        let words = text.components(separatedBy: " ")
        if let addIndex = words.firstIndex(where: { $0.contains("add") || $0.contains("create") }) {
            let taskWords = words.dropFirst(addIndex + 1)
            return taskWords.joined(separator: " ").trimmingCharacters(in: .whitespaces)
        }
        return nil
    }

    private func applyCommand() {
        guard let command = processedCommand else { return }

        switch command {
        case .completeTask(let taskTitle):
            if let task = checklist.items.first(where: {
                $0.title.localizedCaseInsensitiveContains(taskTitle)
            }) {
                task.isCompleted = true
                task.completedAt = Date()
            }

        case .addTask(let taskTitle):
            let nextOrder = (checklist.items.map { $0.order }.max() ?? 0) + 1
            let newTask = ChecklistItem(title: taskTitle, order: nextOrder)
            checklist.items.append(newTask)

        case .queryNext:
            // This would trigger a voice response in production
            break
        }

        dismiss()
    }
}

enum VoiceCommand {
    case completeTask(taskTitle: String)
    case addTask(taskTitle: String)
    case queryNext
}

struct CommandPreviewView: View {
    let command: VoiceCommand

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Action:")
                .font(.caption)
                .foregroundColor(.secondary)

            HStack {
                Image(systemName: commandIcon)
                    .foregroundColor(.blue)

                Text(commandDescription)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.blue.opacity(0.1))
            .cornerRadius(12)
        }
    }

    private var commandIcon: String {
        switch command {
        case .completeTask:
            return "checkmark.circle.fill"
        case .addTask:
            return "plus.circle.fill"
        case .queryNext:
            return "questionmark.circle.fill"
        }
    }

    private var commandDescription: String {
        switch command {
        case .completeTask(let title):
            return "Mark '\(title)' as complete"
        case .addTask(let title):
            return "Add new task: '\(title)'"
        case .queryNext:
            return "Show next tasks"
        }
    }
}

/// Live audio waveform visualization that reacts to real-time microphone input
///
/// This view creates a modern, animated waveform similar to iOS Voice Memos app.
/// It uses AVAudioRecorder's metering capabilities to get actual audio levels
/// from the microphone and displays them as animated vertical bars.
///
/// Features:
/// - 60 animated vertical bars with smooth spring animations
/// - Center-weighted visualization (center bars are taller)
/// - Organic randomness for natural appearance
/// - Real-time response to actual microphone input levels
/// - Gradient fill for modern look
struct WaveformView: View {
    let audioLevel: Float
    @State private var barHeights: [CGFloat] = Array(repeating: 4, count: 60)
    private let numberOfBars = 60
    private let maxBarHeight: CGFloat = 180
    private let minBarHeight: CGFloat = 4

    var body: some View {
        GeometryReader { geometry in
            HStack(spacing: 3) {
                ForEach(0..<numberOfBars, id: \.self) { index in
                    Capsule()
                        .fill(
                            LinearGradient(
                                gradient: Gradient(colors: [
                                    Color.blue.opacity(0.8),
                                    Color.blue
                                ]),
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: max(2, (geometry.size.width - CGFloat(numberOfBars) * 3) / CGFloat(numberOfBars)))
                        .frame(height: barHeights[index])
                        .animation(.spring(response: 0.15, dampingFraction: 0.6), value: barHeights[index])
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onChange(of: audioLevel) { oldValue, newValue in
            updateWaveform(with: newValue)
        }
    }

    private func updateWaveform(with level: Float) {
        let normalizedLevel = CGFloat(max(0.0, min(1.0, level)))

        // Create organic, reactive waveform bars
        var newHeights: [CGFloat] = []

        for i in 0..<numberOfBars {
            // Center bars are taller, edges are shorter (natural waveform look)
            let centerDistance = abs(Double(i) - Double(numberOfBars) / 2.0) / Double(numberOfBars / 2)
            let centerMultiplier = 1.0 - (centerDistance * 0.4)

            // Add some randomness for organic look
            let randomVariation = CGFloat.random(in: 0.8...1.2)

            // Calculate height based on audio level, position, and randomness
            let targetHeight = minBarHeight + (maxBarHeight * normalizedLevel * CGFloat(centerMultiplier) * randomVariation)

            // Smooth transition from previous height
            let currentHeight = barHeights[i]
            let smoothedHeight = currentHeight * 0.3 + targetHeight * 0.7

            newHeights.append(max(minBarHeight, min(maxBarHeight, smoothedHeight)))
        }

        barHeights = newHeights
    }
}

/// Voice recorder with live audio level monitoring
///
/// This class handles audio recording with real-time metering capabilities.
/// It uses AVAudioRecorder with metering enabled to capture actual microphone
/// input levels, which are published for UI visualization.
///
/// The audio levels are sampled at 20Hz (every 0.05 seconds) and converted from
/// decibel values to normalized 0.0-1.0 range for smooth visualization.
class VoiceRecorder: NSObject, ObservableObject {
    @Published var isRecording = false
    @Published var isProcessing = false
    @Published var audioLevel: Float = 0.05

    private var audioRecorder: AVAudioRecorder?
    private var recordingURL: URL?
    private var levelTimer: Timer?

    func startRecording() {
        // Request microphone permission
        AVAudioSession.sharedInstance().requestRecordPermission { [weak self] granted in
            guard granted else { return }

            DispatchQueue.main.async {
                self?.setupRecording()
            }
        }
    }

    private func setupRecording() {
        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(.record, mode: .measurement)
            try audioSession.setActive(true)

            let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            recordingURL = documentsPath.appendingPathComponent("voice_\(Date().timeIntervalSince1970).m4a")

            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 44100.0,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]

            if let url = recordingURL {
                audioRecorder = try AVAudioRecorder(url: url, settings: settings)
                audioRecorder?.isMeteringEnabled = true
                audioRecorder?.record()

                isRecording = true
                startLevelMonitoring()
            }
        } catch {
            print("Failed to start recording: \(error)")
        }
    }

    func stopRecording(completion: @escaping (String) -> Void) {
        audioRecorder?.stop()
        isRecording = false
        isProcessing = true
        stopLevelMonitoring()

        // Simulate transcription with delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            self?.isProcessing = false
            // Mock transcription
            let mockTranscriptions = [
                "Mark inspect shingles as complete",
                "Add new task check gutters",
                "What tasks are remaining",
                "Complete check flashing",
                "Add task document damage with photos"
            ]
            completion(mockTranscriptions.randomElement() ?? "")
        }
    }

    private func startLevelMonitoring() {
        levelTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            guard let self = self, let recorder = self.audioRecorder else { return }

            // Update meters to get current audio levels
            recorder.updateMeters()

            // Get average power in decibels (typically ranges from -160 to 0)
            let averagePower = recorder.averagePower(forChannel: 0)

            // Get peak power for more responsive feedback
            let peakPower = recorder.peakPower(forChannel: 0)

            // Use peak power for more responsive waveform
            // Convert from decibels to linear scale
            // dB range is typically -60 (quiet) to 0 (loud)
            let minDb: Float = -60.0
            let normalizedLevel = max(0.0, (peakPower - minDb) / (0.0 - minDb))

            // Apply some smoothing and boost for better visual effect
            let boostedLevel = pow(normalizedLevel, 0.5) // Square root for better visual response

            DispatchQueue.main.async {
                // Keep a minimum level for visual feedback
                self.audioLevel = max(0.05, min(1.0, boostedLevel))
            }
        }
    }

    private func stopLevelMonitoring() {
        levelTimer?.invalidate()
        levelTimer = nil
    }
}

struct CreateChecklistView: View {
    @Bindable var project: Project
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var description = ""
    @State private var selectedTemplate: ChecklistTemplateDefinition?
    @State private var dueDate = Date()
    @State private var hasDueDate = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Checklist Information") {
                    TextField("Name", text: $name)
                    TextField("Description", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("Template") {
                    Picker("Start from template", selection: $selectedTemplate) {
                        Text("Blank Checklist").tag(nil as ChecklistTemplateDefinition?)
                        Divider()
                        ForEach(IndustryTemplates.getAllTemplates(), id: \.name) { template in
                            Text(template.name).tag(template as ChecklistTemplateDefinition?)
                        }
                    }

                    if let template = selectedTemplate {
                        Text("\(template.items.count) default tasks will be added")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Section("Schedule") {
                    Toggle("Set Due Date", isOn: $hasDueDate)

                    if hasDueDate {
                        DatePicker("Due Date", selection: $dueDate, displayedComponents: .date)
                    }
                }
            }
            .navigationTitle("New Checklist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        createChecklist()
                    }
                    .disabled(name.isEmpty)
                }
            }
        }
    }

    private func createChecklist() {
        let checklist = Checklist(
            projectId: project.id.uuidString,
            title: name,
            description: description,
            industry: Industry(rawValue: project.industry) ?? .generalContracting,
            createdBy: "user" // TODO: Get from current user
        )

        // Add template items if selected
        if let template = selectedTemplate {
            for item in template.items {
                let checklistItem = ChecklistItem(
                    title: item.title,
                    description: item.description,
                    order: item.order
                )
                checklist.items.append(checklistItem)
            }
        }

        project.checklists.append(checklist)
        dismiss()
    }
}

/// Alternative circular waveform visualization
///
/// This provides an alternative modern visualization style using concentric circles
/// that pulse and scale based on real-time microphone input levels.
///
/// Features:
/// - 5 concentric circles with gradient strokes
/// - Scales and pulses based on audio level
/// - Smooth spring animations
/// - Gentle rotation animation for visual interest
/// - Center microphone icon that scales with audio
///
/// This can be used as an alternative to WaveformView for different UI styles.
struct CircularWaveformView: View {
    let audioLevel: Float
    @State private var rotation: Double = 0
    private let numberOfCircles = 5

    var body: some View {
        ZStack {
            ForEach(0..<numberOfCircles, id: \.self) { index in
                Circle()
                    .stroke(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color.blue.opacity(0.3),
                                Color.blue.opacity(0.1)
                            ]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 3
                    )
                    .frame(width: circleSize(for: index), height: circleSize(for: index))
                    .scaleEffect(1 + (CGFloat(audioLevel) * 0.2 * CGFloat(index + 1) / CGFloat(numberOfCircles)))
                    .opacity(0.8 - (Double(index) * 0.15))
                    .animation(.spring(response: 0.3, dampingFraction: 0.6), value: audioLevel)
            }

            // Center microphone icon
            Image(systemName: "mic.fill")
                .font(.system(size: 40))
                .foregroundColor(.blue)
                .scaleEffect(1 + CGFloat(audioLevel) * 0.3)
                .animation(.spring(response: 0.2, dampingFraction: 0.5), value: audioLevel)
        }
        .rotationEffect(.degrees(rotation))
        .onAppear {
            withAnimation(.linear(duration: 20).repeatForever(autoreverses: false)) {
                rotation = 360
            }
        }
    }

    private func circleSize(for index: Int) -> CGFloat {
        let baseSize: CGFloat = 60
        let increment: CGFloat = 30
        return baseSize + (CGFloat(index) * increment)
    }
}

#Preview {
    VoiceInputView(checklist: Checklist(projectId: "test", title: "Test Checklist", industry: .roofing, createdBy: "test"))
}
