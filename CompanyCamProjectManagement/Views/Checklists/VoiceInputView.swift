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

    @State private var recognizedText = ""
    @State private var processedCommands: [VoiceCommand] = []
    @State private var isExecutingActions = false
    @State private var currentActionIndex: Int?
    @State private var actionFeedback: String?
    @State private var isRecording = false
    @State private var isProcessing = false
    @State private var audioLevel: Float = 0.05
    @State private var audioLevels: [Float]? = nil
    @State private var errorMessage: String?
    @State private var showError = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Spacer()

                // Waveform visualization
                if isRecording {
                    VStack(spacing: 20) {
                        WaveformView(audioLevel: audioLevel)
                            .frame(height: 200)
                            .padding(.horizontal)

                        // Audio level indicator
                        HStack(spacing: 4) {
                            ForEach(0..<40, id: \.self) { index in
                                Circle()
                                    .fill(Color.blue.opacity(Double(index) < Double(audioLevel * 40) ? 0.8 : 0.2))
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

                // Recognized text and commands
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

                            if !processedCommands.isEmpty {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Actions (\(processedCommands.count)):")
                                        .font(.caption)
                                        .foregroundColor(.secondary)

                                    ForEach(Array(processedCommands.enumerated()), id: \.element.id) { index, command in
                                        CommandPreviewView(
                                            command: command,
                                            isExecuting: currentActionIndex == index,
                                            isCompleted: isExecutingActions && (currentActionIndex ?? 0) > index
                                        )
                                    }
                                }
                            }

                            if let feedback = actionFeedback {
                                HStack {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                    Text(feedback)
                                        .font(.subheadline)
                                        .foregroundColor(.green)
                                }
                                .padding()
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.green.opacity(0.1))
                                .cornerRadius(12)
                                .transition(.asymmetric(
                                    insertion: .scale.combined(with: .opacity),
                                    removal: .opacity
                                ))
                            }
                        }
                        .padding()
                    }
                    .frame(maxHeight: 300)
                }

                Spacer()

                // Record button
                Button {
                    if isRecording {
                        stopRecording()
                    } else {
                        startRecording()
                    }
                } label: {
                    ZStack {
                        Circle()
                            .fill(isRecording ? Color.red : Color.blue)
                            .frame(width: 80, height: 80)

                        if isRecording {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.white)
                                .frame(width: 30, height: 30)
                        } else {
                            Image(systemName: "mic.fill")
                                .font(.title)
                                .foregroundColor(.white)
                        }
                    }
                    .scaleEffect(isRecording ? 1.1 : 1.0)
                    .animation(.spring(response: 0.3), value: isRecording)
                }
                .padding(.bottom, 40)
                .disabled(isProcessing)

                Text(isRecording ? "Tap to stop" : "Tap to record")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.bottom, 20)

                // Action buttons
                if !processedCommands.isEmpty {
                    HStack(spacing: 16) {
                        Button("Cancel") {
                            dismiss()
                        }
                        .buttonStyle(.bordered)
                        .frame(maxWidth: .infinity)
                        .disabled(isExecutingActions)

                        Button(isExecutingActions ? "Executing..." : "Apply All") {
                            executeActionsSequentially()
                        }
                        .buttonStyle(.borderedProminent)
                        .frame(maxWidth: .infinity)
                        .disabled(isExecutingActions)
                    }
                    .padding()
                }
            }
            .navigationTitle("Voice Input")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if processedCommands.isEmpty {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Done") {
                            dismiss()
                        }
                    }
                }
            }
            .alert("Error", isPresented: $showError) {
                Button("OK") {
                    showError = false
                }
            } message: {
                Text(errorMessage ?? "An unknown error occurred")
            }
        }
    }

    private var statusText: String {
        if isRecording {
            return "Listening..."
        } else if isProcessing {
            return "Processing..."
        } else if !recognizedText.isEmpty {
            return "Ready to apply"
        } else {
            return "Tap the microphone to start"
        }
    }

    private func startRecording() {
        recognizedText = ""
        processedCommands = []
        actionFeedback = nil
        currentActionIndex = nil
        isExecutingActions = false
        isRecording = true
        audioLevels = nil

        // Set up audio levels callback for wave animation
        VoiceRecordingService.shared.onAudioLevels = { [self] levels in
            Task { @MainActor in
                self.audioLevels = levels
                // Update single audio level for waveform (use center/peak value)
                if levels.count > 0 {
                    self.audioLevel = levels[levels.count / 2] // Use center bar
                }
            }
        }

        // Start recording without streaming chunks (only process final audio)
        VoiceRecordingService.shared.startRecording(mode: .rest)
    }

    private func stopRecording() {
        isRecording = false
        isProcessing = true

        // Clear audio levels callback
        VoiceRecordingService.shared.onAudioLevels = nil
        audioLevels = nil

        Task {
            do {
                // Get final complete audio and process it
                let audioData = try await VoiceRecordingService.shared.stopRecording(streaming: false)
                print("📊 Final audio size: \(audioData.count) bytes")

                // Transcribe audio using VoiceService
                let transcribedText = try await VoiceService.shared.transcribeAudio(audioData: audioData)
                print("✅ Transcription: \(transcribedText)")

                await MainActor.run {
                    recognizedText = transcribedText
                    processCommands(transcribedText)
                    isProcessing = false
                }
            } catch {
                print("❌ Transcription error: \(error)")
                await MainActor.run {
                    isProcessing = false
                    errorMessage = "Failed to transcribe audio: \(error.localizedDescription)"
                    showError = true
                }
            }
        }
    }

    private func processCommands(_ text: String) {
        // Parse multiple actions from natural language
        // Split by common delimiters: "and", "then", commas
        let segments = text.components(separatedBy: CharacterSet(charactersIn: ","))
            .flatMap { $0.components(separatedBy: " and ") }
            .flatMap { $0.components(separatedBy: " then ") }
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        var commands: [VoiceCommand] = []

        for segment in segments {
            let lowercased = segment.lowercased()

            // Check for complete/mark as done
            if lowercased.contains("mark") && (lowercased.contains("complete") || lowercased.contains("done")) {
                if let taskTitle = extractQuotedText(from: segment) ?? extractTaskTitleForMark(from: segment) {
                    commands.append(.completeTask(taskTitle: taskTitle))
                }
            }
            // Check for uncomplete/mark as incomplete
            else if lowercased.contains("mark") && (lowercased.contains("incomplete") || lowercased.contains("undone") || lowercased.contains("not done")) {
                if let taskTitle = extractQuotedText(from: segment) ?? extractTaskTitleForMark(from: segment) {
                    commands.append(.uncompleteTask(taskTitle: taskTitle))
                }
            }
            // Check for add/create
            else if lowercased.contains("add") || lowercased.contains("create") || lowercased.contains("new") {
                if let taskTitle = extractQuotedText(from: segment) ?? extractTaskTitleForAdd(from: segment) {
                    commands.append(.addTask(taskTitle: taskTitle))
                }
            }
            // Check for delete/remove
            else if lowercased.contains("delete") || lowercased.contains("remove") {
                if let taskTitle = extractQuotedText(from: segment) ?? extractTaskTitleForDelete(from: segment) {
                    commands.append(.deleteTask(taskTitle: taskTitle))
                }
            }
            // Check for complete (simple form)
            else if lowercased.contains("complete") || lowercased.contains("done") {
                if let taskTitle = extractQuotedText(from: segment) ?? extractTaskTitleSimple(from: segment, keyword: "complete") {
                    commands.append(.completeTask(taskTitle: taskTitle))
                }
            }
        }

        processedCommands = commands
    }

    private func extractQuotedText(from text: String) -> String? {
        // Extract text within single or double quotes
        let pattern = "['\"]([^'\"]+)['\"]"
        if let regex = try? NSRegularExpression(pattern: pattern),
           let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
           let range = Range(match.range(at: 1), in: text) {
            return String(text[range])
        }
        return nil
    }

    private func extractTaskTitleForMark(from text: String) -> String? {
        let lowercased = text.lowercased()
        let keywords = ["mark", "as", "complete", "done", "incomplete", "undone", "not done"]

        var words = text.components(separatedBy: " ")
        words = words.filter { word in
            !keywords.contains(word.lowercased())
        }

        let result = words.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        return result.isEmpty ? nil : result
    }

    private func extractTaskTitleForAdd(from text: String) -> String? {
        let keywords = ["add", "create", "new", "task"]
        var words = text.components(separatedBy: " ")

        // Find the first keyword and take everything after it
        if let keywordIndex = words.firstIndex(where: { keywords.contains($0.lowercased()) }) {
            let titleWords = Array(words.dropFirst(keywordIndex + 1))
            let result = titleWords.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
            return result.isEmpty ? nil : result
        }

        return nil
    }

    private func extractTaskTitleForDelete(from text: String) -> String? {
        let keywords = ["delete", "remove"]
        var words = text.components(separatedBy: " ")

        if let keywordIndex = words.firstIndex(where: { keywords.contains($0.lowercased()) }) {
            let titleWords = Array(words.dropFirst(keywordIndex + 1))
            let result = titleWords.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
            return result.isEmpty ? nil : result
        }

        return nil
    }

    private func extractTaskTitleSimple(from text: String, keyword: String) -> String? {
        let words = text.components(separatedBy: " ")
        if let keywordIndex = words.firstIndex(where: { $0.lowercased().contains(keyword) }) {
            let titleWords = Array(words.dropFirst(keywordIndex + 1))
            let result = titleWords.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
            return result.isEmpty ? nil : result
        }
        return nil
    }

    private func executeActionsSequentially() {
        guard !processedCommands.isEmpty else { return }

        isExecutingActions = true

        Task {
            for (index, command) in processedCommands.enumerated() {
                // Update current action index for UI
                await MainActor.run {
                    currentActionIndex = index
                }

                // Execute the command with animation
                let success = await executeCommand(command)

                // Show brief feedback
                if success {
                    await showActionFeedback(for: command)
                }

                // Delay between actions for visual effect
                try? await Task.sleep(nanoseconds: 800_000_000) // 0.8 seconds
            }

            // All actions completed
            await MainActor.run {
                currentActionIndex = nil
                actionFeedback = "All actions completed!"
            }

            // Wait a moment before dismissing
            try? await Task.sleep(nanoseconds: 1_500_000_000) // 1.5 seconds

            await MainActor.run {
                dismiss()
            }
        }
    }

    @MainActor
    private func executeCommand(_ command: VoiceCommand) async -> Bool {
        var success = false

        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
            switch command {
            case .completeTask(let taskTitle):
                if let task = findTask(withTitle: taskTitle) {
                    task.isCompleted = true
                    task.completedAt = Date()
                    task.completionMethod = .voice
                    checklist.updateProgress()
                    success = true
                }

            case .uncompleteTask(let taskTitle):
                if let task = findTask(withTitle: taskTitle) {
                    task.isCompleted = false
                    task.completedAt = nil
                    task.completionMethod = nil
                    checklist.updateProgress()
                    success = true
                }

            case .addTask(let taskTitle):
                let nextOrder = (checklist.items.map { $0.order }.max() ?? 0) + 1
                let newTask = ChecklistItem(title: taskTitle, order: nextOrder)
                checklist.items.append(newTask)
                checklist.updateProgress()
                success = true

            case .deleteTask(let taskTitle):
                if let task = findTask(withTitle: taskTitle) {
                    checklist.items.removeAll { $0.id == task.id }
                    checklist.updateProgress()
                    success = true
                }

            case .queryNext:
                // This would trigger a voice response in production
                success = true
            }
        }

        return success
    }

    private func findTask(withTitle title: String) -> ChecklistItem? {
        // Try exact match first (case-insensitive)
        if let task = checklist.items.first(where: {
            $0.title.localizedCaseInsensitiveCompare(title) == .orderedSame
        }) {
            return task
        }

        // Try partial match
        return checklist.items.first(where: {
            $0.title.localizedCaseInsensitiveContains(title)
        })
    }

    private func showActionFeedback(for command: VoiceCommand) async {
        let message: String
        switch command {
        case .completeTask(let title):
            message = "Marked '\(title)' as complete"
        case .uncompleteTask(let title):
            message = "Marked '\(title)' as incomplete"
        case .addTask(let title):
            message = "Added '\(title)'"
        case .deleteTask(let title):
            message = "Deleted '\(title)'"
        case .queryNext:
            message = "Showing next tasks"
        }

        await MainActor.run {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                actionFeedback = message
            }
        }

        // Clear feedback after a moment
        try? await Task.sleep(nanoseconds: 600_000_000) // 0.6 seconds

        await MainActor.run {
            withAnimation(.easeOut(duration: 0.3)) {
                actionFeedback = nil
            }
        }
    }
}

enum VoiceCommand: Identifiable {
    case completeTask(taskTitle: String)
    case uncompleteTask(taskTitle: String)
    case addTask(taskTitle: String)
    case deleteTask(taskTitle: String)
    case queryNext

    var id: String {
        switch self {
        case .completeTask(let title):
            return "complete-\(title)"
        case .uncompleteTask(let title):
            return "uncomplete-\(title)"
        case .addTask(let title):
            return "add-\(title)"
        case .deleteTask(let title):
            return "delete-\(title)"
        case .queryNext:
            return "query-next"
        }
    }
}

struct CommandPreviewView: View {
    let command: VoiceCommand
    var isExecuting: Bool = false
    var isCompleted: Bool = false

    var body: some View {
        HStack(spacing: 12) {
            // Status indicator
            ZStack {
                if isCompleted {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.title3)
                        .transition(.scale.combined(with: .opacity))
                } else if isExecuting {
                    ProgressView()
                        .scaleEffect(0.8)
                        .transition(.scale.combined(with: .opacity))
                } else {
                    Image(systemName: commandIcon)
                        .foregroundColor(commandColor)
                        .font(.title3)
                }
            }
            .frame(width: 24, height: 24)
            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: isExecuting)
            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: isCompleted)

            // Description
            Text(commandDescription)
                .font(.subheadline)
                .fontWeight(isExecuting ? .semibold : .medium)
                .foregroundColor(isCompleted ? .secondary : .primary)
                .strikethrough(isCompleted)

            Spacer()
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(backgroundColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(borderColor, lineWidth: isExecuting ? 2 : 0)
        )
        .scaleEffect(isExecuting ? 1.02 : 1.0)
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: isExecuting)
    }

    private var commandIcon: String {
        switch command {
        case .completeTask:
            return "checkmark.circle"
        case .uncompleteTask:
            return "arrow.uturn.backward.circle"
        case .addTask:
            return "plus.circle"
        case .deleteTask:
            return "trash.circle"
        case .queryNext:
            return "questionmark.circle"
        }
    }

    private var commandColor: Color {
        if isCompleted {
            return .secondary
        }
        switch command {
        case .completeTask:
            return .green
        case .uncompleteTask:
            return .orange
        case .addTask:
            return .blue
        case .deleteTask:
            return .red
        case .queryNext:
            return .purple
        }
    }

    private var backgroundColor: Color {
        if isCompleted {
            return Color.gray.opacity(0.05)
        } else if isExecuting {
            return commandColor.opacity(0.15)
        } else {
            return commandColor.opacity(0.08)
        }
    }

    private var borderColor: Color {
        isExecuting ? commandColor : .clear
    }

    private var commandDescription: String {
        switch command {
        case .completeTask(let title):
            return "Mark '\(title)' as complete"
        case .uncompleteTask(let title):
            return "Mark '\(title)' as incomplete"
        case .addTask(let title):
            return "Add '\(title)'"
        case .deleteTask(let title):
            return "Delete '\(title)'"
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
