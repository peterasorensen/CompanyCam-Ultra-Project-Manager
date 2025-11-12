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
                            .multilineTextAlignment(.center)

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
                                    Text("Try it!")
                                        .font(.caption)
                                        .foregroundColor(.green)
                                        .bold()
                                }

                                Spacer()
                            }
                            .padding(.vertical, 8)
                        }
                        .disabled(isProcessingVoice || isCreating)

                        // Voice wave animation while recording
                        if isRecording {
                            VoiceWaveView()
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
        VoiceRecordingService.shared.startRecording()
    }

    private func stopRecording() {
        isRecording = false
        isProcessingVoice = true

        Task {
            do {
                let audioData = try await VoiceRecordingService.shared.stopRecording()
                let result = try await VoiceService.shared.parseProjectForm(audioData: audioData)

                await MainActor.run {
                    // Fill in the form fields
                    name = result.name
                    description = result.description ?? ""
                    address = result.address ?? ""
                    clientName = result.clientName ?? ""
                    clientEmail = result.clientEmail ?? ""
                    clientPhone = result.clientPhone ?? ""
                    if let budget = result.budget {
                        estimatedValue = budget
                    }

                    // Select industry if found
                    if let industryName = result.industry {
                        selectedIndustry = IndustryModel.allIndustries.first { $0.name.lowercased() == industryName.lowercased() }
                    }

                    isProcessingVoice = false
                }
            } catch {
                await MainActor.run {
                    isProcessingVoice = false
                    errorMessage = "Failed to process voice: \(error.localizedDescription)"
                    showError = true
                }
            }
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

                // Also save to local SwiftData for offline access
                let project = Project(
                    name: name,
                    descriptionText: description,
                    industry: industry.name,
                    address: address,
                    estimatedValue: estimatedValue,
                    clientName: clientName,
                    clientPhone: clientPhone,
                    clientEmail: clientEmail
                )

                // Create default checklist based on industry
                let industryEnum = Industry(rawValue: industry.name) ?? .generalContracting
                let checklist = Checklist(
                    projectId: project.id.uuidString,
                    title: "Project Checklist",
                    description: "Default checklist for \(industry.name) project",
                    industry: industryEnum,
                    createdBy: "System"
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
struct VoiceWaveView: View {
    @State private var animationValues: [CGFloat] = Array(repeating: 0.3, count: 5)

    private let timer = Timer.publish(every: 0.15, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<5, id: \.self) { index in
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.red)
                    .frame(width: 8)
                    .frame(height: 60 * animationValues[index])
                    .animation(
                        .easeInOut(duration: 0.3),
                        value: animationValues[index]
                    )
            }
        }
        .onReceive(timer) { _ in
            // Randomly animate each bar to simulate voice input
            for i in 0..<5 {
                animationValues[i] = CGFloat.random(in: 0.3...1.0)
            }
        }
    }
}

#Preview {
    CreateProjectView()
        .modelContainer(for: Project.self, inMemory: true)
}
