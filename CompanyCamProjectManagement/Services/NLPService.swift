//
//  NLPService.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import Foundation

@Observable
class NLPService {
    private let apiClient = APIClient.shared

    init(apiKey: String) {
        // API key no longer needed - backend handles all OpenAI calls
    }

    // MARK: - Voice Command Parsing via Backend

    func parseVoiceCommands(
        transcript: String,
        checklist: Checklist
    ) async throws -> VoiceCommandStructuredResponse {
        // Build context from checklist
        let context = ChecklistContextForAI(from: checklist)

        // Create request body
        struct ParseCommandsRequest: Encodable {
            let transcript: String
            let checklistContext: ChecklistContextForAI
        }

        let requestBody = ParseCommandsRequest(
            transcript: transcript,
            checklistContext: context
        )

        print("🎯 Calling backend API to parse voice commands...")
        print("📝 Transcript: \(transcript)")
        print("📋 Checklist: \(context.checklistTitle) (\(context.totalItems) items)")

        // Call backend endpoint
        let response: VoiceCommandStructuredResponse = try await apiClient.request(
            .parseVoiceCommands,
            method: .post,
            body: requestBody
        )

        print("✅ Backend response received")
        print("📊 Confidence: \(response.confidence)")
        print("📌 Commands: \(response.commands.count)")

        return response
    }
}

// MARK: - Legacy Types (Deprecated - kept for backward compatibility)

@available(*, deprecated, message: "Use VoiceCommandStructuredResponse instead")
struct NLPIntent {
    let type: IntentType
    let confidence: Double
    let targetItems: [ChecklistItem]
    let parameters: [String: Any]
    let naturalLanguageResponse: String
}

@available(*, deprecated, message: "Use VoiceCommandStructuredResponse.ParsedCommand.CommandAction instead")
enum IntentType: String, Codable {
    case completeTask = "complete_task"
    case queryStatus = "query_status"
    case queryNext = "query_next"
    case addTask = "add_task"
    case modifyTask = "modify_task"
    case deleteTask = "delete_task"
    case queryRemaining = "query_remaining"
    case queryBlocked = "query_blocked"
}

@available(*, deprecated, message: "Not used - backend handles queries")
struct QueryResponse {
    let answer: String
    let suggestedActions: [String]
    let relevantItems: [ChecklistItem]
}

enum SupportedLanguage: String, CaseIterable {
    case english = "English"
    case spanish = "Spanish"
    case french = "French"
    case german = "German"
    case portuguese = "Portuguese"
    case chinese = "Chinese"
    case japanese = "Japanese"
}

// MARK: - Error Types

enum NLPError: LocalizedError {
    case apiError(statusCode: Int)
    case parsingError
    case networkError

    var errorDescription: String? {
        switch self {
        case .apiError(let code):
            return "API error with status code: \(code)"
        case .parsingError:
            return "Failed to parse response"
        case .networkError:
            return "Network error occurred"
        }
    }
}
