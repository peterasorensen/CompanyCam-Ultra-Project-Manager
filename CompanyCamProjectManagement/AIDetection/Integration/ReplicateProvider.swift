//
//  ReplicateProvider.swift
//  CompanyCamProjectManagement
//
//  Integration with Replicate API for fine-tuned models (with mock support)
//

import Foundation
import UIKit

class ReplicateProvider {

    // MARK: - Configuration

    struct Configuration {
        let apiKey: String
        let timeout: TimeInterval
        let useMockMode: Bool

        static let `default` = Configuration(
            apiKey: "", // Set from environment or config
            timeout: 60.0,
            useMockMode: true // Enable mock mode for development
        )
    }

    // MARK: - Model Definitions

    enum ModelType: String {
        case roofingDamageDetection = "companycam/roofing-damage-detection:latest"
        case materialIdentification = "companycam/material-identification:latest"
        case volumeEstimation = "companycam/volume-estimation:latest"
        case hvacInspection = "companycam/hvac-inspection:latest"
        case landscapeAnalysis = "companycam/landscape-analysis:latest"
    }

    // MARK: - Properties

    private let configuration: Configuration
    private let session: URLSession
    private let baseURL = "https://api.replicate.com/v1"
    private let mockDataGenerator: MockDataGenerator

    // MARK: - Initialization

    init(configuration: Configuration = .default) {
        self.configuration = configuration

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = configuration.timeout
        config.timeoutIntervalForResource = configuration.timeout * 2
        self.session = URLSession(configuration: config)

        self.mockDataGenerator = MockDataGenerator()
    }

    // MARK: - Public Methods

    /// Run prediction using a fine-tuned model
    func runPrediction(
        model: ModelType,
        image: UIImage,
        parameters: [String: Any] = [:]
    ) async throws -> ReplicatePrediction {
        if configuration.useMockMode {
            return try await runMockPrediction(model: model, image: image, parameters: parameters)
        }

        let startTime = Date()

        // Convert image to URL or base64
        guard let imageData = image.jpegData(compressionQuality: 0.9) else {
            throw ReplicateError.imageConversionFailed
        }

        // Create prediction
        let prediction = try await createPrediction(
            model: model,
            imageData: imageData,
            parameters: parameters
        )

        // Poll for results
        let result = try await pollPrediction(id: prediction.id)

        let processingTime = Int(Date().timeIntervalSince(startTime) * 1000)

        return ReplicatePrediction(
            id: result.id,
            status: result.status,
            output: result.output ?? [:],
            processingTimeMs: processingTime,
            modelVersion: model.rawValue
        )
    }

    /// Detect roofing damage using fine-tuned model
    func detectRoofingDamage(in image: UIImage) async throws -> [ReplicateDamageDetection] {
        let prediction = try await runPrediction(
            model: .roofingDamageDetection,
            image: image,
            parameters: [
                "confidence_threshold": 0.7,
                "return_masks": true
            ]
        )

        return parseRoofingDamage(from: prediction.output)
    }

    /// Identify materials using fine-tuned model
    func identifyMaterials(in image: UIImage, industry: String) async throws -> [ReplicateMaterialDetection] {
        let prediction = try await runPrediction(
            model: .materialIdentification,
            image: image,
            parameters: [
                "industry": industry,
                "count_items": true,
                "detect_brands": true
            ]
        )

        return parseMaterialDetections(from: prediction.output)
    }

    /// Estimate volume using fine-tuned model
    func estimateVolume(in image: UIImage) async throws -> [ReplicateVolumeEstimate] {
        let prediction = try await runPrediction(
            model: .volumeEstimation,
            image: image,
            parameters: [
                "detect_reference_objects": true,
                "return_3d_mesh": false
            ]
        )

        return parseVolumeEstimates(from: prediction.output)
    }

    // MARK: - Mock Implementation

    private func runMockPrediction(
        model: ModelType,
        image: UIImage,
        parameters: [String: Any]
    ) async throws -> ReplicatePrediction {
        // Simulate API latency
        try await Task.sleep(nanoseconds: UInt64(Double.random(in: 200...400) * 1_000_000))

        let mockOutput = mockDataGenerator.generateMockOutput(for: model, imageSize: image.size)

        return ReplicatePrediction(
            id: UUID().uuidString,
            status: "succeeded",
            output: mockOutput,
            processingTimeMs: Int.random(in: 200...400),
            modelVersion: model.rawValue
        )
    }

    // MARK: - Private Methods

    private func createPrediction(
        model: ModelType,
        imageData: Data,
        parameters: [String: Any]
    ) async throws -> PredictionResponse {
        guard let url = URL(string: "\(baseURL)/predictions") else {
            throw ReplicateError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Token \(configuration.apiKey)", forHTTPHeaderField: "Authorization")

        let base64Image = imageData.base64EncodedString()

        var input = parameters
        input["image"] = "data:image/jpeg;base64,\(base64Image)"

        let requestBody: [String: Any] = [
            "version": model.rawValue,
            "input": input
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ReplicateError.invalidResponse
        }

        guard httpResponse.statusCode == 201 else {
            throw ReplicateError.apiError(statusCode: httpResponse.statusCode)
        }

        return try JSONDecoder().decode(PredictionResponse.self, from: data)
    }

    private func pollPrediction(id: String, maxAttempts: Int = 60) async throws -> PredictionResponse {
        for _ in 0..<maxAttempts {
            let prediction = try await getPrediction(id: id)

            switch prediction.status {
            case "succeeded":
                return prediction
            case "failed", "canceled":
                throw ReplicateError.predictionFailed(status: prediction.status)
            default:
                // Wait 1 second before polling again
                try await Task.sleep(nanoseconds: 1_000_000_000)
            }
        }

        throw ReplicateError.timeout
    }

    private func getPrediction(id: String) async throws -> PredictionResponse {
        guard let url = URL(string: "\(baseURL)/predictions/\(id)") else {
            throw ReplicateError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue("Token \(configuration.apiKey)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw ReplicateError.invalidResponse
        }

        return try JSONDecoder().decode(PredictionResponse.self, from: data)
    }

    // MARK: - Parsing Methods

    private func parseRoofingDamage(from output: [String: Any]) -> [ReplicateDamageDetection] {
        guard let detections = output["detections"] as? [[String: Any]] else {
            return []
        }

        return detections.compactMap { dict -> ReplicateDamageDetection? in
            guard let type = dict["damage_type"] as? String,
                  let confidence = dict["confidence"] as? Double,
                  let bbox = dict["bounding_box"] as? [String: Double] else {
                return nil
            }

            return ReplicateDamageDetection(
                damageType: type,
                severity: dict["severity"] as? String ?? "moderate",
                confidence: confidence,
                boundingBox: ReplicateBoundingBox(
                    x: bbox["x"] ?? 0,
                    y: bbox["y"] ?? 0,
                    width: bbox["width"] ?? 0,
                    height: bbox["height"] ?? 0
                ),
                mask: dict["mask"] as? [[Double]]
            )
        }
    }

    private func parseMaterialDetections(from output: [String: Any]) -> [ReplicateMaterialDetection] {
        guard let detections = output["materials"] as? [[String: Any]] else {
            return []
        }

        return detections.compactMap { dict -> ReplicateMaterialDetection? in
            guard let type = dict["material_type"] as? String,
                  let quantity = dict["quantity"] as? Int,
                  let confidence = dict["confidence"] as? Double else {
                return nil
            }

            let boxes = (dict["bounding_boxes"] as? [[String: Double]])?.map {
                ReplicateBoundingBox(
                    x: $0["x"] ?? 0,
                    y: $0["y"] ?? 0,
                    width: $0["width"] ?? 0,
                    height: $0["height"] ?? 0
                )
            } ?? []

            return ReplicateMaterialDetection(
                materialType: type,
                quantity: quantity,
                brand: dict["brand"] as? String,
                confidence: confidence,
                boundingBoxes: boxes
            )
        }
    }

    private func parseVolumeEstimates(from output: [String: Any]) -> [ReplicateVolumeEstimate] {
        guard let estimates = output["volume_estimates"] as? [[String: Any]] else {
            return []
        }

        return estimates.compactMap { dict -> ReplicateVolumeEstimate? in
            guard let materialType = dict["material_type"] as? String,
                  let cubicYards = dict["cubic_yards"] as? Double,
                  let confidence = dict["confidence"] as? Double else {
                return nil
            }

            return ReplicateVolumeEstimate(
                materialType: materialType,
                cubicYards: cubicYards,
                cubicFeet: dict["cubic_feet"] as? Double ?? cubicYards * 27,
                confidence: confidence,
                referenceObject: dict["reference_object"] as? String
            )
        }
    }
}

// MARK: - Supporting Types

extension ReplicateProvider {

    enum ReplicateError: Error, LocalizedError {
        case invalidURL
        case imageConversionFailed
        case invalidResponse
        case apiError(statusCode: Int)
        case predictionFailed(status: String)
        case timeout

        var errorDescription: String? {
            switch self {
            case .invalidURL:
                return "Invalid API URL"
            case .imageConversionFailed:
                return "Failed to convert image"
            case .invalidResponse:
                return "Invalid response from API"
            case .apiError(let statusCode):
                return "API error: \(statusCode)"
            case .predictionFailed(let status):
                return "Prediction failed with status: \(status)"
            case .timeout:
                return "Prediction timeout"
            }
        }
    }

    struct ReplicatePrediction {
        let id: String
        let status: String
        let output: [String: Any]
        let processingTimeMs: Int
        let modelVersion: String
    }

    struct ReplicateDamageDetection {
        let damageType: String
        let severity: String
        let confidence: Double
        let boundingBox: ReplicateBoundingBox
        let mask: [[Double]]?
    }

    struct ReplicateMaterialDetection {
        let materialType: String
        let quantity: Int
        let brand: String?
        let confidence: Double
        let boundingBoxes: [ReplicateBoundingBox]
    }

    struct ReplicateVolumeEstimate {
        let materialType: String
        let cubicYards: Double
        let cubicFeet: Double
        let confidence: Double
        let referenceObject: String?
    }

    struct ReplicateBoundingBox {
        let x: Double
        let y: Double
        let width: Double
        let height: Double
    }
}

// MARK: - API Response Models

private struct PredictionResponse: Decodable {
    let id: String
    let status: String
    let output: [String: Any]?

    enum CodingKeys: String, CodingKey {
        case id, status, output
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        status = try container.decode(String.self, forKey: .status)

        if let outputData = try? container.decode([String: AnyCodable].self, forKey: .output) {
            output = outputData.mapValues { $0.value }
        } else {
            output = nil
        }
    }
}

// Helper for decoding Any values
private struct AnyCodable: Codable {
    let value: Any

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()

        if let int = try? container.decode(Int.self) {
            value = int
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let string = try? container.decode(String.self) {
            value = string
        } else if let bool = try? container.decode(Bool.self) {
            value = bool
        } else if let array = try? container.decode([AnyCodable].self) {
            value = array.map { $0.value }
        } else if let dict = try? container.decode([String: AnyCodable].self) {
            value = dict.mapValues { $0.value }
        } else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Unsupported type"
            )
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        if let int = value as? Int {
            try container.encode(int)
        } else if let double = value as? Double {
            try container.encode(double)
        } else if let string = value as? String {
            try container.encode(string)
        } else if let bool = value as? Bool {
            try container.encode(bool)
        }
    }
}

// MARK: - Mock Data Generator

private class MockDataGenerator {

    func generateMockOutput(for model: ReplicateProvider.ModelType, imageSize: CGSize) -> [String: Any] {
        switch model {
        case .roofingDamageDetection:
            return generateMockDamageDetections()
        case .materialIdentification:
            return generateMockMaterialDetections()
        case .volumeEstimation:
            return generateMockVolumeEstimates()
        case .hvacInspection:
            return generateMockHVACDetections()
        case .landscapeAnalysis:
            return generateMockLandscapeDetections()
        }
    }

    private func generateMockDamageDetections() -> [String: Any] {
        let detections: [[String: Any]] = [
            [
                "damage_type": "hail_impact",
                "severity": "moderate",
                "confidence": 0.89,
                "bounding_box": ["x": 0.2, "y": 0.3, "width": 0.15, "height": 0.12],
                "mask": generateMockMask()
            ],
            [
                "damage_type": "missing_shingles",
                "severity": "severe",
                "confidence": 0.92,
                "bounding_box": ["x": 0.5, "y": 0.4, "width": 0.2, "height": 0.18],
                "mask": generateMockMask()
            ]
        ]

        return ["detections": detections]
    }

    private func generateMockMaterialDetections() -> [String: Any] {
        let materials: [[String: Any]] = [
            [
                "material_type": "asphalt_shingles",
                "quantity": 25,
                "brand": "GAF",
                "confidence": 0.91,
                "bounding_boxes": [
                    ["x": 0.1, "y": 0.2, "width": 0.3, "height": 0.4]
                ]
            ]
        ]

        return ["materials": materials]
    }

    private func generateMockVolumeEstimates() -> [String: Any] {
        let estimates: [[String: Any]] = [
            [
                "material_type": "gravel",
                "cubic_yards": 3.5,
                "cubic_feet": 94.5,
                "confidence": 0.82,
                "reference_object": "truck"
            ]
        ]

        return ["volume_estimates": estimates]
    }

    private func generateMockHVACDetections() -> [String: Any] {
        let detections: [[String: Any]] = [
            [
                "damage_type": "hvac_corrosion",
                "severity": "moderate",
                "confidence": 0.87,
                "bounding_box": ["x": 0.3, "y": 0.3, "width": 0.25, "height": 0.25]
            ]
        ]

        return ["detections": detections]
    }

    private func generateMockLandscapeDetections() -> [String: Any] {
        let detections: [[String: Any]] = [
            [
                "damage_type": "erosion",
                "severity": "minor",
                "confidence": 0.78,
                "bounding_box": ["x": 0.4, "y": 0.5, "width": 0.3, "height": 0.2]
            ]
        ]

        return ["detections": detections]
    }

    private func generateMockMask() -> [[Double]] {
        // Generate a simple mock segmentation mask
        let mockMask: [[Double]] = [
            [0.1, 0.2], [0.15, 0.2], [0.2, 0.25],
            [0.2, 0.3], [0.15, 0.35], [0.1, 0.35],
            [0.05, 0.3], [0.05, 0.25], [0.1, 0.2]
        ]
        return mockMask
    }
}
