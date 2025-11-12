//
//  PhotoVideoAnalysisService.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import Foundation
import Vision
import CoreImage
import AVFoundation
import UIKit

@Observable
class PhotoVideoAnalysisService {
    private let openAIAPIKey: String
    private let replicateAPIKey: String
    private let visionQueue = DispatchQueue(label: "com.companycam.vision", qos: .userInitiated)
    private let session: URLSession

    // OpenAI Vision API endpoint
    private let visionAPIURL = "https://api.openai.com/v1/chat/completions"

    init(openAIAPIKey: String, replicateAPIKey: String) {
        self.openAIAPIKey = openAIAPIKey
        self.replicateAPIKey = replicateAPIKey
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30.0
        self.session = URLSession(configuration: config)
    }

    // MARK: - Photo Analysis

    func analyzePhoto(
        _ image: UIImage,
        for checklist: Checklist,
        context: AnalysisContext
    ) async throws -> PhotoAnalysisResult {
        // Step 1: Extract text using Vision framework (OCR)
        let detectedText = try await extractText(from: image)

        // Step 2: Detect objects and scenes
        let sceneAnalysis = try await analyzeScene(image: image)

        // Step 3: Use OpenAI Vision API for context-aware analysis
        let aiAnalysis = try await analyzeWithOpenAIVision(
            image: image,
            checklist: checklist,
            detectedText: detectedText,
            sceneAnalysis: sceneAnalysis,
            context: context
        )

        // Step 4: Match results to checklist items
        let matchedItems = matchToChecklistItems(
            aiAnalysis: aiAnalysis,
            checklist: checklist
        )

        return PhotoAnalysisResult(
            detectedText: detectedText,
            sceneAnalysis: sceneAnalysis,
            aiAnalysis: aiAnalysis,
            matchedItems: matchedItems,
            confidence: aiAnalysis.confidence,
            suggestedActions: aiAnalysis.suggestedActions
        )
    }

    private func extractText(from image: UIImage) async throws -> [String] {
        return try await withCheckedThrowingContinuation { continuation in
            guard let cgImage = image.cgImage else {
                continuation.resume(throwing: AnalysisError.invalidImage)
                return
            }

            let request = VNRecognizeTextRequest { request, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: [])
                    return
                }

                let texts = observations.compactMap { observation in
                    observation.topCandidates(1).first?.string
                }

                continuation.resume(returning: texts)
            }

            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            visionQueue.async {
                do {
                    try handler.perform([request])
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private func analyzeScene(image: UIImage) async throws -> SceneAnalysis {
        return try await withCheckedThrowingContinuation { continuation in
            guard let cgImage = image.cgImage else {
                continuation.resume(throwing: AnalysisError.invalidImage)
                return
            }

            let classificationRequest = VNClassifyImageRequest { request, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let observations = request.results as? [VNClassificationObservation] else {
                    continuation.resume(returning: SceneAnalysis(labels: [], objects: [], confidence: 0.0))
                    return
                }

                let labels = observations.prefix(10).map { observation in
                    SceneLabel(identifier: observation.identifier, confidence: Double(observation.confidence))
                }

                let analysis = SceneAnalysis(
                    labels: labels,
                    objects: [],
                    confidence: labels.first?.confidence ?? 0.0
                )

                continuation.resume(returning: analysis)
            }

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            visionQueue.async {
                do {
                    try handler.perform([classificationRequest])
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private func analyzeWithOpenAIVision(
        image: UIImage,
        checklist: Checklist,
        detectedText: [String],
        sceneAnalysis: SceneAnalysis,
        context: AnalysisContext
    ) async throws -> AIAnalysisResult {
        // Convert image to base64
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            throw AnalysisError.invalidImage
        }
        let base64Image = imageData.base64EncodedString()

        let prompt = buildVisionAnalysisPrompt(
            checklist: checklist,
            detectedText: detectedText,
            sceneAnalysis: sceneAnalysis,
            context: context
        )

        let requestBody: [String: Any] = [
            "model": "gpt-4-vision-preview",
            "messages": [
                [
                    "role": "user",
                    "content": [
                        ["type": "text", "text": prompt],
                        ["type": "image_url", "image_url": ["url": "data:image/jpeg;base64,\(base64Image)"]]
                    ]
                ]
            ],
            "max_tokens": 1000
        ]

        guard let url = URL(string: visionAPIURL) else {
            throw AnalysisError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(openAIAPIKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw AnalysisError.apiError
        }

        let jsonResponse = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let choices = jsonResponse?["choices"] as? [[String: Any]],
              let firstChoice = choices.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw AnalysisError.invalidResponse
        }

        return try parseAIAnalysisResult(content)
    }

    private func buildVisionAnalysisPrompt(
        checklist: Checklist,
        detectedText: [String],
        sceneAnalysis: SceneAnalysis,
        context: AnalysisContext
    ) -> String {
        let checklistContext = checklist.items.filter { !$0.isCompleted }.map { item in
            "\(item.title) - \(item.itemDescription ?? "")"
        }.joined(separator: "\n")

        let textContext = detectedText.isEmpty ? "No text detected" : "Detected text: \(detectedText.joined(separator: ", "))"
        let sceneContext = "Scene labels: \(sceneAnalysis.labels.map { $0.identifier }.joined(separator: ", "))"

        return """
        Analyze this construction site image for the following checklist in the \(checklist.industry.displayName) industry.

        Checklist: \(checklist.title)
        Incomplete items:
        \(checklistContext)

        Context:
        - \(textContext)
        - \(sceneContext)
        - Project phase: \(context.projectPhase)
        - Location: \(context.location ?? "Unknown")

        Based on the image, determine:
        1. Which checklist items appear to be completed (provide confidence 0.0-1.0)
        2. What specific evidence supports each completion
        3. Any potential issues or concerns visible
        4. Suggested actions

        Respond in JSON format:
        {
            "completedTasks": [
                {
                    "taskTitle": "string",
                    "confidence": 0.0-1.0,
                    "evidence": "description of what was observed",
                    "timestamp": "visible timestamp or estimated time"
                }
            ],
            "issues": ["issue1", "issue2"],
            "suggestedActions": ["action1", "action2"],
            "overallConfidence": 0.0-1.0,
            "summary": "Brief summary of what the image shows"
        }
        """
    }

    private func parseAIAnalysisResult(_ content: String) throws -> AIAnalysisResult {
        // Extract JSON from response
        let jsonString = extractJSON(from: content)

        guard let data = jsonString.data(using: .utf8),
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw AnalysisError.parsingError
        }

        let completedTasksData = (json["completedTasks"] as? [[String: Any]]) ?? []
        let completedTasks = completedTasksData.compactMap { taskData -> CompletedTask? in
            guard let title = taskData["taskTitle"] as? String,
                  let confidence = taskData["confidence"] as? Double,
                  let evidence = taskData["evidence"] as? String else {
                return nil
            }
            return CompletedTask(taskTitle: title, confidence: confidence, evidence: evidence)
        }

        let issues = (json["issues"] as? [String]) ?? []
        let suggestedActions = (json["suggestedActions"] as? [String]) ?? []
        let confidence = json["overallConfidence"] as? Double ?? 0.0
        let summary = json["summary"] as? String ?? ""

        return AIAnalysisResult(
            completedTasks: completedTasks,
            issues: issues,
            suggestedActions: suggestedActions,
            confidence: confidence,
            summary: summary
        )
    }

    // MARK: - Video Analysis

    func analyzeVideo(
        _ videoURL: URL,
        for checklist: Checklist,
        context: AnalysisContext,
        frameInterval: TimeInterval = 1.0
    ) async throws -> VideoAnalysisResult {
        // Extract frames at regular intervals
        let frames = try await extractFrames(from: videoURL, interval: frameInterval)

        var frameAnalyses: [FrameAnalysis] = []
        var allDetectedTasks: Set<String> = []

        for (timestamp, frame) in frames {
            let analysis = try await analyzePhoto(frame, for: checklist, context: context)

            let frameAnalysis = FrameAnalysis(
                timestamp: timestamp,
                photoAnalysis: analysis
            )
            frameAnalyses.append(frameAnalysis)

            // Collect all detected tasks
            for task in analysis.matchedItems {
                allDetectedTasks.insert(task.item.title)
            }
        }

        // Aggregate results across frames
        let aggregated = aggregateFrameAnalyses(frameAnalyses, checklist: checklist)

        return VideoAnalysisResult(
            frameAnalyses: frameAnalyses,
            aggregatedResults: aggregated,
            detectedTasks: Array(allDetectedTasks),
            overallConfidence: calculateOverallConfidence(frameAnalyses),
            duration: try await getVideoDuration(videoURL)
        )
    }

    private func extractFrames(from videoURL: URL, interval: TimeInterval) async throws -> [(TimeInterval, UIImage)] {
        let asset = AVAsset(url: videoURL)
        let duration = try await asset.load(.duration)
        let durationSeconds = CMTimeGetSeconds(duration)

        let imageGenerator = AVAssetImageGenerator(asset: asset)
        imageGenerator.appliesPreferredTrackTransform = true
        imageGenerator.requestedTimeToleranceBefore = .zero
        imageGenerator.requestedTimeToleranceAfter = .zero

        var frames: [(TimeInterval, UIImage)] = []
        var currentTime: TimeInterval = 0

        while currentTime < durationSeconds {
            let time = CMTime(seconds: currentTime, preferredTimescale: 600)

            do {
                let cgImage = try imageGenerator.copyCGImage(at: time, actualTime: nil)
                let uiImage = UIImage(cgImage: cgImage)
                frames.append((currentTime, uiImage))
            } catch {
                // Skip frames that can't be extracted
                print("Failed to extract frame at \(currentTime): \(error)")
            }

            currentTime += interval
        }

        return frames
    }

    private func getVideoDuration(_ videoURL: URL) async throws -> TimeInterval {
        let asset = AVAsset(url: videoURL)
        let duration = try await asset.load(.duration)
        return CMTimeGetSeconds(duration)
    }

    private func aggregateFrameAnalyses(_ analyses: [FrameAnalysis], checklist: Checklist) -> [AggregatedTaskResult] {
        var taskResults: [String: [Double]] = [:]

        for analysis in analyses {
            for match in analysis.photoAnalysis.matchedItems {
                let title = match.item.title
                if taskResults[title] == nil {
                    taskResults[title] = []
                }
                taskResults[title]?.append(match.confidence)
            }
        }

        return taskResults.map { title, confidences in
            let avgConfidence = confidences.reduce(0, +) / Double(confidences.count)
            let maxConfidence = confidences.max() ?? 0.0
            let detectionCount = confidences.count

            return AggregatedTaskResult(
                taskTitle: title,
                averageConfidence: avgConfidence,
                maxConfidence: maxConfidence,
                detectionCount: detectionCount,
                shouldComplete: maxConfidence >= 0.8 && detectionCount >= 2
            )
        }.sorted { $0.maxConfidence > $1.maxConfidence }
    }

    private func calculateOverallConfidence(_ analyses: [FrameAnalysis]) -> Double {
        guard !analyses.isEmpty else { return 0.0 }

        let confidences = analyses.map { $0.photoAnalysis.confidence }
        return confidences.reduce(0, +) / Double(confidences.count)
    }

    // MARK: - Helper Methods

    private func matchToChecklistItems(
        aiAnalysis: AIAnalysisResult,
        checklist: Checklist
    ) -> [MatchedItem] {
        var matches: [MatchedItem] = []

        for completedTask in aiAnalysis.completedTasks {
            // Find matching checklist item
            if let item = checklist.items.first(where: { item in
                item.title.localizedCaseInsensitiveContains(completedTask.taskTitle) ||
                completedTask.taskTitle.localizedCaseInsensitiveContains(item.title)
            }) {
                matches.append(MatchedItem(
                    item: item,
                    confidence: completedTask.confidence,
                    evidence: completedTask.evidence
                ))
            }
        }

        return matches
    }

    private func extractJSON(from text: String) -> String {
        if let range = text.range(of: "```json\\s*(.*)```", options: .regularExpression) {
            let json = text[range].replacingOccurrences(of: "```json", with: "").replacingOccurrences(of: "```", with: "")
            return json.trimmingCharacters(in: .whitespacesAndNewlines)
        } else if let startIndex = text.firstIndex(of: "{"),
                  let endIndex = text.lastIndex(of: "}") {
            return String(text[startIndex...endIndex])
        }
        return text
    }
}

// MARK: - Supporting Types

struct PhotoAnalysisResult {
    let detectedText: [String]
    let sceneAnalysis: SceneAnalysis
    let aiAnalysis: AIAnalysisResult
    let matchedItems: [MatchedItem]
    let confidence: Double
    let suggestedActions: [String]
}

struct VideoAnalysisResult {
    let frameAnalyses: [FrameAnalysis]
    let aggregatedResults: [AggregatedTaskResult]
    let detectedTasks: [String]
    let overallConfidence: Double
    let duration: TimeInterval
}

struct FrameAnalysis {
    let timestamp: TimeInterval
    let photoAnalysis: PhotoAnalysisResult
}

struct SceneAnalysis {
    let labels: [SceneLabel]
    let objects: [DetectedObject]
    let confidence: Double
}

struct SceneLabel {
    let identifier: String
    let confidence: Double
}

struct AnalysisDetectedObject {
    let label: String
    let confidence: Double
    let boundingBox: CGRect
}

struct AIAnalysisResult {
    let completedTasks: [CompletedTask]
    let issues: [String]
    let suggestedActions: [String]
    let confidence: Double
    let summary: String
}

struct CompletedTask {
    let taskTitle: String
    let confidence: Double
    let evidence: String
}

struct MatchedItem {
    let item: ChecklistItem
    let confidence: Double
    let evidence: String
}

struct AggregatedTaskResult {
    let taskTitle: String
    let averageConfidence: Double
    let maxConfidence: Double
    let detectionCount: Int
    let shouldComplete: Bool
}

struct AnalysisContext {
    let projectPhase: String
    let location: String?
    let weather: String?
    let timeOfDay: String?
    let additionalNotes: String?
}

enum AnalysisError: LocalizedError {
    case invalidImage
    case invalidURL
    case apiError
    case invalidResponse
    case parsingError
    case videoExtractionFailed

    var errorDescription: String? {
        switch self {
        case .invalidImage:
            return "Invalid image format"
        case .invalidURL:
            return "Invalid URL"
        case .apiError:
            return "API request failed"
        case .invalidResponse:
            return "Invalid API response"
        case .parsingError:
            return "Failed to parse response"
        case .videoExtractionFailed:
            return "Failed to extract video frames"
        }
    }
}
