//
//  CreateProjectView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI
import SwiftData

struct CreateProjectView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var description = ""
    @State private var selectedIndustry: IndustryModel?
    @State private var address = ""
    @State private var clientName = ""
    @State private var clientPhone = ""
    @State private var clientEmail = ""
    @State private var estimatedValue: Double = 0
    @State private var showingIndustryPicker = false
    @State private var isCreating = false
    @State private var errorMessage: String?
    @State private var showError = false
    @State private var isRecording = false
    @State private var isProcessingVoice = false
    @State private var audioLevels: [Float]? = nil

    var canSave: Bool {
        !name.isEmpty && selectedIndustry != nil && !isCreating
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 12) {
                        Text("Fill out this form with a single voice message")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        Button {
                            if isRecording {
                                stopRecording()
                            } else {
                                startRecording()
                            }
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(isRecording ? Color.red : Color.blue)
                                        .frame(width: 50, height: 50)

                                    Image(systemName: isRecording ? "stop.fill" : "mic.fill")
                                        .font(.title2)
                                        .foregroundColor(.white)
                                }

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(isRecording ? "Recording..." : "Start Recording")
                                        .font(.headline)
                                }

                                Spacer()
                            }
                            .padding(.vertical, 8)
                        }
                        .disabled(isProcessingVoice || isCreating)

                        // Voice wave animation while recording
                        if isRecording {
                            VoiceWaveView(audioLevels: audioLevels)
                                .frame(height: 60)
                                .padding(.horizontal)
                        }

                        if isProcessingVoice {
                            HStack(spacing: 8) {
                                ProgressView()
                                    .scaleEffect(0.8)
                                Text("Processing voice message...")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }

                Section("Project Information") {
                    TextField("Project Name", text: $name)
                        .accessibilityLabel("Project name input")

                    TextField("Description", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                        .accessibilityLabel("Project description input")
                }

                Section("Industry") {
                    Button {
                        showingIndustryPicker = true
                    } label: {
                        HStack {
                            if let industry = selectedIndustry {
                                Image(systemName: industry.icon)
                                    .foregroundColor(.blue)
                                Text(industry.name)
                                    .foregroundColor(.primary)
                            } else {
                                Text("Select Industry")
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }

                Section("Client Information") {
                    TextField("Client Name", text: $clientName)
                        .accessibilityLabel("Client name input")

                    TextField("Phone", text: $clientPhone)
                        .keyboardType(.phonePad)
                        .accessibilityLabel("Client phone input")

                    TextField("Email", text: $clientEmail)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .accessibilityLabel("Client email input")

                    TextField("Address", text: $address)
                        .accessibilityLabel("Project address input")
                }

                Section("Additional Details") {
                    HStack {
                        Text("Estimated Value")
                        Spacer()
                        TextField("Amount", value: $estimatedValue, format: .currency(code: "USD"))
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .accessibilityLabel("Estimated value input")
                    }
                }

            }
            .navigationTitle("New Project")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        createProject()
                    }
                    .disabled(!canSave)
                }
            }
            .sheet(isPresented: $showingIndustryPicker) {
                IndustryPickerView(selectedIndustry: $selectedIndustry)
            }
            .alert("Error Creating Project", isPresented: $showError) {
                Button("OK") {
                    showError = false
                }
            } message: {
                Text(errorMessage ?? "An unknown error occurred")
            }
            .disabled(isCreating)
            .overlay {
                if isCreating {
                    ZStack {
                        Color.black.opacity(0.3)
                            .ignoresSafeArea()

                        VStack(spacing: 16) {
                            ProgressView()
                                .scaleEffect(1.5)
                                .tint(.white)
                            Text("Creating Project...")
                                .foregroundColor(.white)
                                .font(.headline)
                        }
                        .padding(32)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color(.systemGray))
                        )
                    }
                }
            }
        }
    }

    private func startRecording() {
        isRecording = true
        audioLevels = nil

        // Set up audio levels callback for wave animation
        VoiceRecordingService.shared.onAudioLevels = { levels in
            Task { @MainActor in
                self.audioLevels = levels
            }
        }

        // Start recording without streaming chunks (only process final audio)
        VoiceRecordingService.shared.startRecording(mode: .rest)
    }

    private func stopRecording() {
        isRecording = false
        isProcessingVoice = true

        // Clear audio levels callback
        VoiceRecordingService.shared.onAudioLevels = nil
        audioLevels = nil

        Task {
            do {
                // Get final complete audio and process it
                let audioData = try await VoiceRecordingService.shared.stopRecording(streaming: false)
                print("📊 Final audio size: \(audioData.count) bytes")

                let result = try await VoiceService.shared.parseProjectForm(audioData: audioData)
                print("✅ Parse successful: \(result)")

                await MainActor.run {
                    updateFormFields(with: result)
                    isProcessingVoice = false
                }
            } catch {
                print("❌ Parse error: \(error)")
                await MainActor.run {
                    isProcessingVoice = false
                    errorMessage = "Failed to process voice: \(error.localizedDescription)"
                    showError = true
                }
            }
        }
    }

    private func updateFormFields(with result: VoiceProjectFormResult) {
        // Only update non-empty fields to avoid overwriting
        if !result.name.isEmpty {
            name = result.name
        }
        if let desc = result.description, !desc.isEmpty {
            description = desc
        }
        if let addr = result.address, !addr.isEmpty {
            address = addr
        }
        if let client = result.clientName, !client.isEmpty {
            clientName = client
        }
        if let email = result.clientEmail, !email.isEmpty {
            clientEmail = email
        }
        if let phone = result.clientPhone, !phone.isEmpty {
            clientPhone = phone
        }
        if let budget = result.budget {
            estimatedValue = budget
        }

        // Select industry if found
        if let industryName = result.industry {
            selectedIndustry = IndustryModel.allIndustries.first { $0.name.lowercased() == industryName.lowercased() }
        }
    }

    private func createProject() {
        guard let industry = selectedIndustry else { return }

        isCreating = true
        errorMessage = nil

        Task {
            do {
                // Call the backend API to create the project
                let apiProject = try await ProjectService.shared.createProject(
                    name: name,
                    description: description.isEmpty ? nil : description,
                    industry: industry.name,
                    address: address.isEmpty ? "" : address,
                    clientName: clientName.isEmpty ? nil : clientName,
                    clientEmail: clientEmail.isEmpty ? nil : clientEmail,
                    clientPhone: clientPhone.isEmpty ? nil : clientPhone,
                    budget: estimatedValue > 0 ? estimatedValue : nil
                )

                // Save to local SwiftData using the backend ID
                let project = Project(
                    id: UUID(uuidString: apiProject.id) ?? UUID(),
                    name: name,
                    descriptionText: description,
                    industry: industry.name,
                    address: address,
                    estimatedValue: estimatedValue,
                    clientName: clientName,
                    clientPhone: clientPhone,
                    clientEmail: clientEmail
                )

                // Create default checklist based on industry (marked as default)
                let industryEnum = Industry(rawValue: industry.name) ?? .generalContracting
                let checklist = Checklist(
                    projectId: project.id.uuidString,
                    title: "Project Checklist",
                    description: "Default checklist for \(industry.name) project",
                    industry: industryEnum,
                    createdBy: "System",
                    isDefault: true  // Mark as project's default checklist
                )

                project.checklists.append(checklist)

                await MainActor.run {
                    modelContext.insert(project)

                    do {
                        try modelContext.save()
                        isCreating = false
                        dismiss()
                    } catch {
                        print("Error saving project locally: \(error)")
                        isCreating = false
                        dismiss() // Still dismiss even if local save fails since API succeeded
                    }
                }

            } catch {
                await MainActor.run {
                    isCreating = false
                    errorMessage = error.localizedDescription
                    showError = true
                    print("Error creating project: \(error)")
                }
            }
        }
    }

}

struct IndustryPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedIndustry: IndustryModel?

    var body: some View {
        NavigationStack {
            List {
                Section("Main Industries") {
                    ForEach(IndustryModel.allIndustries.filter { $0.isMainIndustry }, id: \.id) { industry in
                        Button {
                            selectedIndustry = industry
                            dismiss()
                        } label: {
                            HStack {
                                Image(systemName: industry.icon)
                                    .foregroundColor(.blue)
                                    .frame(width: 30)

                                Text(industry.name)
                                    .foregroundColor(.primary)

                                Spacer()

                                if selectedIndustry?.id == industry.id {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                    }
                }

                Section("Additional Industries") {
                    ForEach(IndustryModel.allIndustries.filter { !$0.isMainIndustry }, id: \.id) { industry in
                        Button {
                            selectedIndustry = industry
                            dismiss()
                        } label: {
                            HStack {
                                Image(systemName: industry.icon)
                                    .foregroundColor(Color(industry.color))
                                    .frame(width: 30)

                                Text(industry.name)
                                    .foregroundColor(.primary)

                                Spacer()

                                if selectedIndustry?.id == industry.id {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Select Industry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Voice Wave Animation
/// Sleek, futuristic audio waveform visualization
///
/// Modern waveform with 24 thin bars that react to real-time microphone input
/// Features smooth animations, vibrant gradients, and dynamic movement
struct VoiceWaveView: View {
    @State private var animationValues: [CGFloat] = Array(repeating: 0.15, count: 24)
    @State private var fallbackTimer: Timer?
    @State private var phase: Double = 0

    // Audio levels from 0.0 to 1.0 - if nil, use fallback animation
    let audioLevels: [Float]?

    private let numberOfBars = 24
    private let maxBarHeight: CGFloat = 80
    private let minBarHeight: CGFloat = 4
    private let barWidth: CGFloat = 3

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<numberOfBars, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(
                        LinearGradient(
                            gradient: Gradient(stops: [
                                .init(color: Color.red.opacity(0.4), location: 0),
                                .init(color: Color.red.opacity(0.7), location: 0.5),
                                .init(color: Color.red, location: 1.0)
                            ]),
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: barWidth)
                    .frame(height: calculateBarHeight(for: index))
                    .shadow(color: Color.red.opacity(0.3), radius: 2, x: 0, y: 1)
                    .animation(
                        .spring(response: 0.08, dampingFraction: 0.7, blendDuration: 0.05),
                        value: animationValues[index]
                    )
            }
        }
        .frame(height: maxBarHeight)
        .onAppear {
            if audioLevels == nil {
                startFallbackAnimation()
            }
        }
        .onChange(of: audioLevels) { oldValue, newLevels in
            if let levels = newLevels {
                stopFallbackAnimation()
                updateWithAudioLevels(levels)
            } else {
                startFallbackAnimation()
            }
        }
        .onDisappear {
            stopFallbackAnimation()
        }
    }

    private func calculateBarHeight(for index: Int) -> CGFloat {
        let normalizedValue = animationValues[index]
        let height = max(minBarHeight, maxBarHeight * normalizedValue)
        return height
    }

    private func updateWithAudioLevels(_ levels: [Float]) {
        // Distribute levels across all bars with interpolation
        for i in 0..<numberOfBars {
            let levelIndex = Int(Float(i) / Float(numberOfBars) * Float(levels.count))
            let clampedIndex = min(levelIndex, levels.count - 1)
            let level = levels[clampedIndex]

            // Add some variation and smoothing
            let smoothedLevel = CGFloat(max(0.08, min(1.0, level)))
            let variation = CGFloat.random(in: 0.85...1.15)
            animationValues[i] = smoothedLevel * variation
        }
    }

    private func startFallbackAnimation() {
        guard fallbackTimer == nil else { return }

        fallbackTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [self] timer in
            if audioLevels == nil {
                phase += 0.12

                for i in 0..<numberOfBars {
                    // Create wave-like motion
                    let offset = Double(i) * 0.3
                    let wave = sin(phase + offset) * 0.3 + 0.5
                    let randomness = CGFloat.random(in: 0.1...0.25)
                    animationValues[i] = CGFloat(wave) + randomness
                }
            } else {
                stopFallbackAnimation()
            }
        }
    }

    private func stopFallbackAnimation() {
        fallbackTimer?.invalidate()
        fallbackTimer = nil
    }
}

#Preview {
    CreateProjectView()
        .modelContainer(for: Project.self, inMemory: true)
}

