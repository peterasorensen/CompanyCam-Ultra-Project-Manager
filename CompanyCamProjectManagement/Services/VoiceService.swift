//
//  VoiceService.swift
//  CompanyCamProjectManagement
//
//  Service for processing voice commands with GPT-4o-mini (streaming support)
//

import Foundation

// Response from /audio/transcribe endpoint
struct AudioTranscribeResponse: Codable {
    let transcript: String
    let extractedData: ProjectData
    let mergedData: ProjectData
    let hasCorrections: Bool

    struct ProjectData: Codable {
        let name: String?
        let description: String?
        let address: String?
        let industry: String?
        let clientName: String?
        let clientPhone: String?
        let clientEmail: String?
        let estimatedValue: Double?
        let checklist: [ChecklistSection]?

        struct ChecklistSection: Codable {
            let title: String
            let items: [String]
        }
    }
}

// Adapter to match existing form structure
struct VoiceProjectFormResult: Codable {
    let name: String
    let description: String?
    let industry: String?
    let address: String?
    let clientName: String?
    let clientEmail: String?
    let clientPhone: String?
    let budget: Double?

    // Initialize from new API response
    init(from projectData: AudioTranscribeResponse.ProjectData) {
        self.name = projectData.name ?? ""
        self.description = projectData.description
        self.industry = projectData.industry
        self.address = projectData.address
        self.clientName = projectData.clientName
        self.clientEmail = projectData.clientEmail
        self.clientPhone = projectData.clientPhone
        self.budget = projectData.estimatedValue
    }
}

actor VoiceService {
    static let shared = VoiceService()

    private let apiClient = APIClient.shared
    private var accumulatedTranscription = ""

    private init() {}

    func parseProjectForm(audioData: Data, existingData: VoiceProjectFormResult? = nil) async throws -> VoiceProjectFormResult {
        print("🎤 Processing audio with gpt-4o-mini-transcribe...")
        print("🎤 Audio data size: \(audioData.count) bytes")

        // Convert audio to base64
        let base64Audio = audioData.base64EncodedString()
        print("🎤 Base64 audio length: \(base64Audio.count) characters")

        let endpoint = APIEndpoint.custom(path: "/audio/transcribe")

        struct AudioTranscribeRequest: Codable {
            let audioData: String
            let existingData: ExistingProjectData?

            struct ExistingProjectData: Codable {
                let name: String?
                let description: String?
                let address: String?
                let industry: String?
                let checklist: [ChecklistSection]?

                struct ChecklistSection: Codable {
                    let title: String
                    let items: [String]
                }
            }
        }

        // Convert existing data to the format the API expects (if provided)
        var existingProjectData: AudioTranscribeRequest.ExistingProjectData? = nil
        if let existing = existingData {
            existingProjectData = AudioTranscribeRequest.ExistingProjectData(
                name: existing.name.isEmpty ? nil : existing.name,
                description: existing.description,
                address: existing.address,
                industry: existing.industry,
                checklist: nil
            )
        }

        let request = AudioTranscribeRequest(
            audioData: base64Audio,
            existingData: existingProjectData
        )

        struct Response: Codable {
            let data: AudioTranscribeResponse
        }

        let response: Response = try await apiClient.request(
            endpoint,
            method: .post,
            body: request
        )

        print("✅ Transcription: \(response.data.transcript)")
        print("✅ Has corrections: \(response.data.hasCorrections)")

        // Return the merged data (which includes smart merge logic from backend)
        return VoiceProjectFormResult(from: response.data.mergedData)
    }

    /// Simple transcription for voice commands (no structured data extraction)
    /// Returns just the transcribed text from the audio
    func transcribeAudio(audioData: Data) async throws -> String {
        print("🎤 Transcribing audio...")
        print("🎤 Audio data size: \(audioData.count) bytes")

        // Convert audio to base64
        let base64Audio = audioData.base64EncodedString()
        print("🎤 Base64 audio length: \(base64Audio.count) characters")

        let endpoint = APIEndpoint.custom(path: "/audio/transcribe")

        struct AudioTranscribeRequest: Codable {
            let audioData: String
            let existingData: String? // Send null for simple transcription
        }

        let request = AudioTranscribeRequest(
            audioData: base64Audio,
            existingData: nil
        )

        struct Response: Codable {
            let data: AudioTranscribeResponse
        }

        let response: Response = try await apiClient.request(
            endpoint,
            method: .post,
            body: request
        )

        print("✅ Transcription: \(response.data.transcript)")

        return response.data.transcript
    }

}
