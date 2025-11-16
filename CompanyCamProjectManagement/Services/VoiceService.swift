//
//  VoiceService.swift
//  CompanyCamProjectManagement
//
//  Service for processing voice commands with GPT-4o-mini (streaming support)
//

import Foundation

struct VoiceProjectFormResult: Codable {
    let name: String
    let description: String?
    let industry: String?
    let address: String?
    let clientName: String?
    let clientEmail: String?
    let clientPhone: String?
    let budget: Double?
}

actor VoiceService {
    static let shared = VoiceService()

    private let apiClient = APIClient.shared
    private var accumulatedTranscription = ""

    private init() {}

    func parseProjectForm(audioData: Data) async throws -> VoiceProjectFormResult {
        print("🎤 Processing audio with GPT-4o-mini...")
        print("🎤 Audio data size: \(audioData.count) bytes")

        // Convert audio to base64
        let base64Audio = audioData.base64EncodedString()
        print("🎤 Base64 audio length: \(base64Audio.count) characters")

        let endpoint = APIEndpoint.custom(path: "/voice/parse-project-form")

        // Use a dictionary to bypass the snake_case conversion
        struct VoiceRequestWrapper: Encodable {
            let audioData: String

            func encode(to encoder: Encoder) throws {
                var container = encoder.container(keyedBy: CodingKeys.self)
                try container.encode(audioData, forKey: .audioData)
            }

            enum CodingKeys: String, CodingKey {
                case audioData = "audioData"  // Keep as camelCase, not snake_case
            }
        }

        let request = VoiceRequestWrapper(audioData: base64Audio)

        struct Response: Codable {
            let data: VoiceProjectFormResult
        }

        let response: Response = try await apiClient.request(
            endpoint,
            method: .post,
            body: request
        )

        print("✅ Voice processing complete")
        return response.data
    }

    // Stream audio chunk and get incremental updates
    func parseProjectFormChunk(audioData: Data, onUpdate: @escaping (VoiceProjectFormResult) -> Void) async throws {
        print("🎤 Processing audio chunk with GPT-4o-mini...")
        print("🎤 Chunk size: \(audioData.count) bytes")

        let base64Audio = audioData.base64EncodedString()
        print("🎤 Base64 chunk length: \(base64Audio.count) characters")

        let endpoint = APIEndpoint.custom(path: "/voice/parse-project-form-chunk")

        // Use custom encoding to keep camelCase field name
        struct ChunkRequestWrapper: Encodable {
            let audioData: String

            func encode(to encoder: Encoder) throws {
                var container = encoder.container(keyedBy: CodingKeys.self)
                try container.encode(audioData, forKey: .audioData)
            }

            enum CodingKeys: String, CodingKey {
                case audioData = "audioData"  // Keep as camelCase, not snake_case
            }
        }

        let request = ChunkRequestWrapper(audioData: base64Audio)

        struct Response: Codable {
            let data: VoiceProjectFormResult
        }

        let response: Response = try await apiClient.request(
            endpoint,
            method: .post,
            body: request
        )

        print("✅ Chunk processed")
        onUpdate(response.data)
    }
}
