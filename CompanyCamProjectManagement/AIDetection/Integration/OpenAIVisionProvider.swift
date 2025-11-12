//
//  OpenAIVisionProvider.swift
//  CompanyCamProjectManagement
//
//  Integration with OpenAI Vision API for general object detection
//

import Foundation
import UIKit

class OpenAIVisionProvider {

    // MARK: - Configuration

    struct Configuration {
        let apiKey: String
        let model: String
        let maxTokens: Int
        let temperature: Double
        let timeout: TimeInterval

        static let `default` = Configuration(
            apiKey: "", // Set from environment or config
            model: "gpt-4-vision-preview",
            maxTokens: 1000,
            temperature: 0.2,
            timeout: 30.0
        )
    }

    // MARK: - Properties

    private let configuration: Configuration
    private let session: URLSession
    private let baseURL = "https://api.openai.com/v1"

    // MARK: - Initialization

    init(configuration: Configuration = .default) {
        self.configuration = configuration

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = configuration.timeout
        config.timeoutIntervalForResource = configuration.timeout * 2
        self.session = URLSession(configuration: config)
    }

    // MARK: - Public Methods

    /// Analyze image using OpenAI Vision API
    func analyzeImage(
        _ image: UIImage,
        prompt: String,
        detailLevel: DetailLevel = .auto
    ) async throws -> VisionAnalysisResponse {
        let startTime = Date()

        // Convert image to base64
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            throw OpenAIError.imageConversionFailed
        }
        let base64Image = imageData.base64EncodedString()

        // Create request
        let request = try createVisionRequest(
            base64Image: base64Image,
            prompt: prompt,
            detailLevel: detailLevel
        )

        // Execute request
        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw OpenAIError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw OpenAIError.apiError(statusCode: httpResponse.statusCode, message: parseErrorMessage(from: data))
        }

        // Parse response
        let apiResponse = try JSONDecoder().decode(OpenAIVisionResponse.self, from: data)

        let processingTime = Int(Date().timeIntervalSince(startTime) * 1000)

        return VisionAnalysisResponse(
            content: apiResponse.choices.first?.message.content ?? "",
            processingTimeMs: processingTime,
            modelVersion: configuration.model,
            usage: apiResponse.usage
        )
    }

    /// Detect objects in image with structured output
    func detectObjects(
        in image: UIImage,
        categories: [String]
    ) async throws -> [ObjectDetectionResult] {
        let prompt = createObjectDetectionPrompt(categories: categories)
        let response = try await analyzeImage(image, prompt: prompt, detailLevel: .high)

        return parseObjectDetections(from: response.content)
    }

    /// Detect damage with structured output
    func detectDamage(
        in image: UIImage,
        damageTypes: [DamageType]
    ) async throws -> [DamageDetectionResult] {
        let prompt = createDamageDetectionPrompt(damageTypes: damageTypes)
        let response = try await analyzeImage(image, prompt: prompt, detailLevel: .high)

        return parseDamageDetections(from: response.content)
    }

    /// Count materials in image
    func countMaterials(
        in image: UIImage,
        materialTypes: [MaterialType]
    ) async throws -> [MaterialCountResult] {
        let prompt = createMaterialCountingPrompt(materialTypes: materialTypes)
        let response = try await analyzeImage(image, prompt: prompt, detailLevel: .high)

        return parseMaterialCounts(from: response.content)
    }

    // MARK: - Private Methods

    private func createVisionRequest(
        base64Image: String,
        prompt: String,
        detailLevel: DetailLevel
    ) throws -> URLRequest {
        guard let url = URL(string: "\(baseURL)/chat/completions") else {
            throw OpenAIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(configuration.apiKey)", forHTTPHeaderField: "Authorization")

        let requestBody: [String: Any] = [
            "model": configuration.model,
            "messages": [
                [
                    "role": "user",
                    "content": [
                        [
                            "type": "text",
                            "text": prompt
                        ],
                        [
                            "type": "image_url",
                            "image_url": [
                                "url": "data:image/jpeg;base64,\(base64Image)",
                                "detail": detailLevel.rawValue
                            ]
                        ]
                    ]
                ]
            ],
            "max_tokens": configuration.maxTokens,
            "temperature": configuration.temperature
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)

        return request
    }

    private func createObjectDetectionPrompt(categories: [String]) -> String {
        """
        Analyze this image and detect all objects from the following categories: \(categories.joined(separator: ", ")).

        For each detected object, provide:
        1. Object category
        2. Confidence score (0-1)
        3. Bounding box coordinates (x, y, width, height as percentages of image dimensions)
        4. Brief description

        Return the results in JSON format with the following structure:
        {
            "objects": [
                {
                    "category": "string",
                    "confidence": 0.95,
                    "boundingBox": {"x": 0.1, "y": 0.2, "width": 0.3, "height": 0.4},
                    "description": "string"
                }
            ]
        }
        """
    }

    private func createDamageDetectionPrompt(damageTypes: [DamageType]) -> String {
        let types = damageTypes.map { $0.displayName }.joined(separator: ", ")
        return """
        Analyze this image for the following types of damage: \(types).

        For each area of damage detected, provide:
        1. Damage type
        2. Severity level (minor, moderate, severe, critical)
        3. Confidence score (0-1)
        4. Bounding box coordinates (x, y, width, height as percentages)
        5. Detailed description of the damage

        Return results in JSON format:
        {
            "damages": [
                {
                    "type": "string",
                    "severity": "string",
                    "confidence": 0.9,
                    "boundingBox": {"x": 0.1, "y": 0.2, "width": 0.3, "height": 0.4},
                    "description": "string"
                }
            ]
        }
        """
    }

    private func createMaterialCountingPrompt(materialTypes: [MaterialType]) -> String {
        let types = materialTypes.map { $0.displayName }.joined(separator: ", ")
        return """
        Count and identify the following materials in this image: \(types).

        For each material type found, provide:
        1. Material type
        2. Quantity count
        3. Confidence score (0-1)
        4. Brand name (if visible)
        5. Bounding boxes for each instance

        Return results in JSON format:
        {
            "materials": [
                {
                    "type": "string",
                    "quantity": 10,
                    "confidence": 0.85,
                    "brand": "string or null",
                    "boundingBoxes": [{"x": 0.1, "y": 0.2, "width": 0.3, "height": 0.4}]
                }
            ]
        }
        """
    }

    private func parseObjectDetections(from content: String) -> [ObjectDetectionResult] {
        guard let jsonData = extractJSON(from: content)?.data(using: .utf8),
              let parsed = try? JSONDecoder().decode(ObjectDetectionResponse.self, from: jsonData) else {
            return []
        }

        return parsed.objects
    }

    private func parseDamageDetections(from content: String) -> [DamageDetectionResult] {
        guard let jsonData = extractJSON(from: content)?.data(using: .utf8),
              let parsed = try? JSONDecoder().decode(DamageDetectionResponse.self, from: jsonData) else {
            return []
        }

        return parsed.damages
    }

    private func parseMaterialCounts(from content: String) -> [MaterialCountResult] {
        guard let jsonData = extractJSON(from: content)?.data(using: .utf8),
              let parsed = try? JSONDecoder().decode(MaterialCountResponse.self, from: jsonData) else {
            return []
        }

        return parsed.materials
    }

    private func extractJSON(from content: String) -> String? {
        // Extract JSON from markdown code blocks if present
        if let range = content.range(of: "```json\\s*([\\s\\S]*?)```", options: .regularExpression) {
            let json = String(content[range])
            return json.replacingOccurrences(of: "```json", with: "")
                      .replacingOccurrences(of: "```", with: "")
                      .trimmingCharacters(in: .whitespacesAndNewlines)
        }

        // Try to find JSON object directly
        if content.contains("{") && content.contains("}") {
            if let startIndex = content.firstIndex(of: "{"),
               let endIndex = content.lastIndex(of: "}") {
                return String(content[startIndex...endIndex])
            }
        }

        return nil
    }

    private func parseErrorMessage(from data: Data) -> String {
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let error = json["error"] as? [String: Any],
           let message = error["message"] as? String {
            return message
        }
        return "Unknown error"
    }
}

// MARK: - Supporting Types

extension OpenAIVisionProvider {

    enum DetailLevel: String {
        case auto = "auto"
        case low = "low"
        case high = "high"
    }

    enum OpenAIError: Error, LocalizedError {
        case invalidURL
        case imageConversionFailed
        case invalidResponse
        case apiError(statusCode: Int, message: String)
        case parsingFailed

        var errorDescription: String? {
            switch self {
            case .invalidURL:
                return "Invalid API URL"
            case .imageConversionFailed:
                return "Failed to convert image to required format"
            case .invalidResponse:
                return "Invalid response from API"
            case .apiError(let statusCode, let message):
                return "API error (\(statusCode)): \(message)"
            case .parsingFailed:
                return "Failed to parse API response"
            }
        }
    }

    struct VisionAnalysisResponse {
        let content: String
        let processingTimeMs: Int
        let modelVersion: String
        let usage: UsageInfo
    }

    struct ObjectDetectionResult: Codable {
        let category: String
        let confidence: Double
        let boundingBox: BoundingBoxData
        let description: String
    }

    struct DamageDetectionResult: Codable {
        let type: String
        let severity: String
        let confidence: Double
        let boundingBox: BoundingBoxData
        let description: String
    }

    struct MaterialCountResult: Codable {
        let type: String
        let quantity: Int
        let confidence: Double
        let brand: String?
        let boundingBoxes: [BoundingBoxData]
    }

    struct BoundingBoxData: Codable {
        let x: Double
        let y: Double
        let width: Double
        let height: Double
    }
}

// MARK: - API Response Models

private struct OpenAIVisionResponse: Codable {
    let id: String
    let object: String
    let created: Int
    let model: String
    let choices: [Choice]
    let usage: UsageInfo

    struct Choice: Codable {
        let index: Int
        let message: Message
        let finishReason: String?

        enum CodingKeys: String, CodingKey {
            case index, message
            case finishReason = "finish_reason"
        }
    }

    struct Message: Codable {
        let role: String
        let content: String
    }
}

struct UsageInfo: Codable {
    let promptTokens: Int
    let completionTokens: Int
    let totalTokens: Int

    enum CodingKeys: String, CodingKey {
        case promptTokens = "prompt_tokens"
        case completionTokens = "completion_tokens"
        case totalTokens = "total_tokens"
    }
}

private struct ObjectDetectionResponse: Codable {
    let objects: [OpenAIVisionProvider.ObjectDetectionResult]
}

private struct DamageDetectionResponse: Codable {
    let damages: [OpenAIVisionProvider.DamageDetectionResult]
}

private struct MaterialCountResponse: Codable {
    let materials: [OpenAIVisionProvider.MaterialCountResult]
}
