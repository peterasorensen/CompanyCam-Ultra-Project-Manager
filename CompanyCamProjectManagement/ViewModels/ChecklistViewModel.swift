//
//  ChecklistViewModel.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import Foundation
import SwiftUI
import Combine

@MainActor
@Observable
class ChecklistViewModel {
    private let checklistService: ChecklistService
    private let voiceService: VoiceProcessingService
    private let photoVideoService: PhotoVideoAnalysisService

    var checklists: [Checklist] = []
    var selectedChecklist: Checklist?
    var isLoading = false
    var error: Error?
    var analytics: ChecklistAnalytics?

    // Voice processing
    var isRecording = false
    var voiceTranscript = ""
    var voiceResponse = ""

    // Photo/Video analysis
    var isAnalyzing = false
    var analysisResult: PhotoAnalysisResult?

    init(
        checklistService: ChecklistService,
        voiceService: VoiceProcessingService,
        photoVideoService: PhotoVideoAnalysisService
    ) {
        self.checklistService = checklistService
        self.voiceService = voiceService
        self.photoVideoService = photoVideoService
    }

    // MARK: - Checklist Operations

    func loadChecklists(forProject projectId: String) async {
        isLoading = true
        defer { isLoading = false }

        do {
            checklists = try checklistService.getChecklists(forProject: projectId)
        } catch {
            self.error = error
        }
    }

    func createChecklist(
        projectId: String,
        title: String,
        description: String?,
        industry: Industry,
        templateId: UUID?,
        createdBy: String
    ) async {
        isLoading = true
        defer { isLoading = false }

        do {
            let checklist = try await checklistService.createChecklist(
                projectId: projectId,
                title: title,
                description: description,
                industry: industry,
                templateId: templateId,
                createdBy: createdBy
            )
            checklists.append(checklist)
            selectedChecklist = checklist
        } catch {
            self.error = error
        }
    }

    func selectChecklist(_ checklist: Checklist) {
        selectedChecklist = checklist
        loadAnalytics()
    }

    func deleteChecklist(_ checklist: Checklist) async {
        do {
            try await checklistService.deleteChecklist(checklist)
            checklists.removeAll { $0.id == checklist.id }
            if selectedChecklist?.id == checklist.id {
                selectedChecklist = nil
            }
        } catch {
            self.error = error
        }
    }

    // MARK: - Checklist Item Operations

    func addItem(
        title: String,
        description: String?,
        isRequired: Bool = false
    ) async {
        guard let checklist = selectedChecklist else { return }

        do {
            _ = try await checklistService.addItem(
                to: checklist,
                title: title,
                description: description,
                isRequired: isRequired
            )
            loadAnalytics()
        } catch {
            self.error = error
        }
    }

    func completeItem(_ item: ChecklistItem, by user: String) async {
        do {
            try await checklistService.completeItem(
                item,
                by: user,
                method: .manual
            )
            loadAnalytics()
        } catch {
            self.error = error
        }
    }

    func uncompleteItem(_ item: ChecklistItem) async {
        do {
            try await checklistService.uncompleteItem(item)
            loadAnalytics()
        } catch {
            self.error = error
        }
    }

    func deleteItem(_ item: ChecklistItem) async {
        do {
            try await checklistService.deleteItem(item)
            loadAnalytics()
        } catch {
            self.error = error
        }
    }

    func getNextItem() -> ChecklistItem? {
        guard let checklist = selectedChecklist else { return nil }
        return checklistService.getNextIncompleteItem(for: checklist)
    }

    // MARK: - Voice Processing

    func startVoiceRecording() async {
        guard let checklist = selectedChecklist else { return }

        // Request authorization if needed
        let authorized = await voiceService.requestAuthorization()
        guard authorized else {
            error = VoiceError.authorizationDenied
            return
        }

        do {
            try voiceService.startRecording()
            isRecording = true
        } catch {
            self.error = error
        }
    }

    func stopVoiceRecording() async {
        guard let checklist = selectedChecklist else { return }

        let transcript = voiceService.stopRecording()
        voiceTranscript = transcript
        isRecording = false

        guard !transcript.isEmpty else { return }

        // Process the voice command
        await processVoiceCommand(transcript)
    }

    func cancelVoiceRecording() {
        voiceService.cancelRecording()
        isRecording = false
        voiceTranscript = ""
    }

    private func processVoiceCommand(_ transcript: String) async {
        guard let checklist = selectedChecklist else { return }

        isLoading = true
        defer { isLoading = false }

        do {
            // Check if it's a query or a command
            if isQuery(transcript) {
                let response = try await voiceService.processVoiceQuery(transcript, checklist: checklist)
                voiceResponse = response.answer
                voiceService.speakFeedback(response.answer)
            } else {
                let result = try await voiceService.processVoiceCommand(
                    transcript,
                    checklist: checklist,
                    user: "current_user"
                )

                // Execute the intent
                await executeIntent(result.intent)
                voiceResponse = result.responseMessage
                voiceService.speakFeedback(result.responseMessage)
            }
        } catch {
            self.error = error
            voiceResponse = "Sorry, I couldn't process that command."
            voiceService.speakFeedback(voiceResponse)
        }
    }

    private func isQuery(_ transcript: String) -> Bool {
        let queryKeywords = ["what", "how many", "show me", "tell me", "which", "status", "progress"]
        let lowercased = transcript.lowercased()
        return queryKeywords.contains { lowercased.contains($0) }
    }

    private func executeIntent(_ intent: NLPIntent) async {
        switch intent.type {
        case .completeTask:
            for item in intent.targetItems {
                try? await checklistService.completeItem(
                    item,
                    by: "current_user",
                    method: .voice,
                    aiConfidence: intent.confidence
                )
            }

        case .addTask:
            if let title = intent.parameters["taskTitle"] as? String {
                let description = intent.parameters["taskDescription"] as? String
                _ = try? await checklistService.addItem(
                    to: selectedChecklist!,
                    title: title,
                    description: description
                )
            }

        case .deleteTask:
            for item in intent.targetItems {
                try? await checklistService.deleteItem(item)
            }

        case .queryNext, .queryStatus, .queryRemaining, .queryBlocked:
            // These are handled as queries, not commands
            break

        case .modifyTask:
            // Handle task modification
            break
        }

        loadAnalytics()
    }

    // MARK: - Photo/Video Analysis

    func analyzePhoto(_ image: UIImage, context: AnalysisContext) async {
        guard let checklist = selectedChecklist else { return }

        isAnalyzing = true
        defer { isAnalyzing = false }

        do {
            let result = try await photoVideoService.analyzePhoto(
                image,
                for: checklist,
                context: context
            )
            analysisResult = result

            // Auto-complete items if confidence is high
            for match in result.matchedItems where match.confidence >= 0.85 {
                try? await checklistService.completeItem(
                    match.item,
                    by: "current_user",
                    method: .photoDetection,
                    aiConfidence: match.confidence,
                    aiMethod: "OpenAI Vision"
                )
            }

            loadAnalytics()
        } catch {
            self.error = error
        }
    }

    func analyzeVideo(_ videoURL: URL, context: AnalysisContext) async {
        guard let checklist = selectedChecklist else { return }

        isAnalyzing = true
        defer { isAnalyzing = false }

        do {
            let result = try await photoVideoService.analyzeVideo(
                videoURL,
                for: checklist,
                context: context
            )

            // Auto-complete items based on aggregated results
            for aggregated in result.aggregatedResults where aggregated.shouldComplete {
                if let item = checklist.items.first(where: { $0.title == aggregated.taskTitle }) {
                    try? await checklistService.completeItem(
                        item,
                        by: "current_user",
                        method: .videoDetection,
                        aiConfidence: aggregated.maxConfidence,
                        aiMethod: "Video Analysis"
                    )
                }
            }

            loadAnalytics()
        } catch {
            self.error = error
        }
    }

    // MARK: - Analytics

    func loadAnalytics() {
        guard let checklist = selectedChecklist else { return }
        analytics = checklistService.getChecklistAnalytics(for: checklist)
    }

    // MARK: - Helper Methods

    func clearError() {
        error = nil
    }

    func clearVoiceResponse() {
        voiceResponse = ""
    }
}
