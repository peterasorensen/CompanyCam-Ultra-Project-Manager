//
//  NLPService.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import Foundation

@Observable
class NLPService {
    private let openAIAPIKey: String
    private let baseURL = "https://api.openai.com/v1/chat/completions"
    private let model = "gpt-4"
    private let session: URLSession

    init(apiKey: String) {
        self.openAIAPIKey = apiKey
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 10.0
        self.session = URLSession(configuration: config)
    }

    // MARK: - Intent Recognition

    func processNaturalLanguageInput(
        _ input: String,
        checklist: Checklist,
        language: SupportedLanguage = .english
    ) async throws -> NLPIntent {
        let prompt = buildIntentRecognitionPrompt(input: input, checklist: checklist, language: language)
        let response = try await callOpenAI(prompt: prompt)
        return try parseIntent(from: response, checklist: checklist)
    }

    private func buildIntentRecognitionPrompt(
        input: String,
        checklist: Checklist,
        language: SupportedLanguage
    ) -> String {
        let checklistContext = checklist.items.enumerated().map { index, item in
            "\(index + 1). \(item.title) - \(item.isCompleted ? "Completed" : "Not completed")"
        }.joined(separator: "\n")

        return """
        You are an AI assistant helping construction workers manage their project checklists through natural language.

        Current checklist: \(checklist.title)
        Industry: \(checklist.industry.displayName)
        Items:
        \(checklistContext)

        User input (in \(language.rawValue)): "\(input)"

        Analyze the user's intent and respond with a JSON object in this exact format:
        {
            "intent": "complete_task" | "query_status" | "query_next" | "add_task" | "modify_task" | "delete_task" | "query_remaining" | "query_blocked",
            "confidence": 0.0-1.0,
            "targetTaskIds": [task indices or titles],
            "parameters": {
                "taskTitle": "string (for add_task)",
                "taskDescription": "string (optional)",
                "newStatus": "completed|incomplete",
                "reason": "string (for context)"
            },
            "naturalLanguageResponse": "A friendly response to the user in their language"
        }

        Examples:
        - "Mark the roof inspection as done" -> intent: "complete_task", targetTaskIds: ["roof inspection"]
        - "What's next?" -> intent: "query_next"
        - "Show me what's left" -> intent: "query_remaining"
        - "Add a task to check the gutters" -> intent: "add_task", parameters: {"taskTitle": "check the gutters"}
        """
    }

    func processVoiceQuery(_ query: String, checklist: Checklist) async throws -> QueryResponse {
        let prompt = buildQueryPrompt(query: query, checklist: checklist)
        let response = try await callOpenAI(prompt: prompt)
        return try parseQueryResponse(from: response, checklist: checklist)
    }

    private func buildQueryPrompt(query: String, checklist: Checklist) -> String {
        let completedItems = checklist.items.filter { $0.isCompleted }
        let incompleteItems = checklist.items.filter { !$0.isCompleted }
        let blockedItems = checklist.items.filter { $0.isBlocked }
        let nextItem = checklist.nextIncompleteItem()

        let context = """
        Checklist: \(checklist.title)
        Progress: \(Int(checklist.progressPercentage))%
        Completed: \(completedItems.count)/\(checklist.items.count)
        Next task: \(nextItem?.title ?? "None")
        Blocked tasks: \(blockedItems.count)

        Incomplete items:
        \(incompleteItems.map { "- \($0.title)" }.joined(separator: "\n"))

        Blocked items:
        \(blockedItems.map { "- \($0.title): \($0.blockReason ?? "Unknown reason")" }.joined(separator: "\n"))
        """

        return """
        You are helping a construction worker with their checklist. Answer their question based on the following context.

        \(context)

        User question: "\(query)"

        Provide a concise, helpful response that directly answers their question. Be conversational and professional.
        If they're asking about what's next, tell them the next task and provide encouragement.
        If they're asking about progress, give them specific numbers and context.

        Respond in JSON format:
        {
            "answer": "Your natural language response",
            "suggestedActions": ["action1", "action2"],
            "relevantItems": [task titles that are relevant to the query]
        }
        """
    }

    // MARK: - Multi-language Support

    func translateIntent(_ intent: String, from: SupportedLanguage, to: SupportedLanguage) async throws -> String {
        guard from != to else { return intent }

        let prompt = """
        Translate the following checklist-related intent from \(from.rawValue) to \(to.rawValue).
        Maintain the meaning and context for construction/project management.

        Input: "\(intent)"

        Provide only the translation, no additional text.
        """

        return try await callOpenAI(prompt: prompt)
    }

    // MARK: - Context-Aware Processing

    func enhanceIntentWithContext(
        _ input: String,
        checklist: Checklist,
        recentActivity: [ChecklistItem]
    ) async throws -> NLPIntent {
        let recentContext = recentActivity.prefix(5).map { item in
            "\(item.title) - \(item.isCompleted ? "recently completed" : "recently added")"
        }.joined(separator: "\n")

        let prompt = """
        User input: "\(input)"

        Checklist context:
        - Title: \(checklist.title)
        - Industry: \(checklist.industry.displayName)
        - Progress: \(Int(checklist.progressPercentage))%

        Recent activity:
        \(recentContext)

        Current items:
        \(checklist.items.map { "\($0.title) - \($0.isCompleted ? "✓" : "○")" }.joined(separator: "\n"))

        Considering the context and recent activity, what is the user trying to do?
        Use the recent activity to disambiguate if the user uses pronouns like "that" or "it".

        Respond with intent analysis in JSON format.
        """

        let response = try await callOpenAI(prompt: prompt)
        return try parseIntent(from: response, checklist: checklist)
    }

    // MARK: - OpenAI Integration

    private func callOpenAI(prompt: String) async throws -> String {
        guard !openAIAPIKey.isEmpty else {
            throw NLPError.missingAPIKey
        }

        let requestBody: [String: Any] = [
            "model": model,
            "messages": [
                ["role": "system", "content": "You are a helpful assistant for construction project management."],
                ["role": "user", "content": prompt]
            ],
            "temperature": 0.7,
            "max_tokens": 500
        ]

        guard let url = URL(string: baseURL) else {
            throw NLPError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(openAIAPIKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw NLPError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw NLPError.apiError(statusCode: httpResponse.statusCode)
        }

        let jsonResponse = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let choices = jsonResponse?["choices"] as? [[String: Any]],
              let firstChoice = choices.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw NLPError.invalidResponse
        }

        return content
    }

    // MARK: - Response Parsing

    private func parseIntent(from response: String, checklist: Checklist) throws -> NLPIntent {
        // Extract JSON from response (handle cases where GPT adds extra text)
        let jsonString = extractJSON(from: response)

        guard let data = jsonString.data(using: .utf8),
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw NLPError.parsingError
        }

        guard let intentString = json["intent"] as? String,
              let intentType = IntentType(rawValue: intentString),
              let confidence = json["confidence"] as? Double,
              let naturalResponse = json["naturalLanguageResponse"] as? String else {
            throw NLPError.parsingError
        }

        let targetTaskIds = (json["targetTaskIds"] as? [String]) ?? []
        let parameters = (json["parameters"] as? [String: Any]) ?? [:]

        // Match task IDs to actual items
        let matchedItems = matchTaskIdentifiers(targetTaskIds, in: checklist)

        return NLPIntent(
            type: intentType,
            confidence: confidence,
            targetItems: matchedItems,
            parameters: parameters,
            naturalLanguageResponse: naturalResponse
        )
    }

    private func parseQueryResponse(from response: String, checklist: Checklist) throws -> QueryResponse {
        let jsonString = extractJSON(from: response)

        guard let data = jsonString.data(using: .utf8),
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw NLPError.parsingError
        }

        let answer = json["answer"] as? String ?? response
        let suggestedActions = (json["suggestedActions"] as? [String]) ?? []
        let relevantItemTitles = (json["relevantItems"] as? [String]) ?? []

        let relevantItems = checklist.items.filter { item in
            relevantItemTitles.contains { title in
                item.title.localizedCaseInsensitiveContains(title) || title.localizedCaseInsensitiveContains(item.title)
            }
        }

        return QueryResponse(
            answer: answer,
            suggestedActions: suggestedActions,
            relevantItems: relevantItems
        )
    }

    private func extractJSON(from text: String) -> String {
        // Try to extract JSON from markdown code blocks or raw text
        if let range = text.range(of: "```json\\s*(.*)```", options: .regularExpression) {
            let json = text[range].replacingOccurrences(of: "```json", with: "").replacingOccurrences(of: "```", with: "")
            return json.trimmingCharacters(in: .whitespacesAndNewlines)
        } else if let startIndex = text.firstIndex(of: "{"),
                  let endIndex = text.lastIndex(of: "}") {
            return String(text[startIndex...endIndex])
        }
        return text
    }

    private func matchTaskIdentifiers(_ identifiers: [String], in checklist: Checklist) -> [ChecklistItem] {
        var matchedItems: [ChecklistItem] = []

        for identifier in identifiers {
            // Try exact match first
            if let item = checklist.items.first(where: { $0.title.localizedCaseInsensitiveCompare(identifier) == .orderedSame }) {
                matchedItems.append(item)
                continue
            }

            // Try partial match
            if let item = checklist.items.first(where: { $0.title.localizedCaseInsensitiveContains(identifier) || identifier.localizedCaseInsensitiveContains($0.title) }) {
                matchedItems.append(item)
                continue
            }

            // Try numeric index
            if let index = Int(identifier), index > 0 && index <= checklist.items.count {
                let item = checklist.items.sorted { $0.order < $1.order }[index - 1]
                matchedItems.append(item)
            }
        }

        return matchedItems
    }
}

// MARK: - Supporting Types

struct NLPIntent {
    let type: IntentType
    let confidence: Double
    let targetItems: [ChecklistItem]
    let parameters: [String: Any]
    let naturalLanguageResponse: String
}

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

enum NLPError: LocalizedError {
    case missingAPIKey
    case invalidURL
    case invalidResponse
    case apiError(statusCode: Int)
    case parsingError
    case networkError

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "OpenAI API key not configured"
        case .invalidURL:
            return "Invalid API URL"
        case .invalidResponse:
            return "Invalid response from API"
        case .apiError(let code):
            return "API error with status code: \(code)"
        case .parsingError:
            return "Failed to parse response"
        case .networkError:
            return "Network error occurred"
        }
    }
}
