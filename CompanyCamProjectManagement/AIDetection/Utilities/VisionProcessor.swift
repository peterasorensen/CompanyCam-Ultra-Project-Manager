//
//  VisionProcessor.swift
//  CompanyCamProjectManagement
//
//  Core Vision processing utilities
//

import Foundation
import UIKit
import Vision

class VisionProcessor {

    static let shared = VisionProcessor()

    // MARK: - Object Detection

    func detectObjects(
        in image: UIImage,
        objectType: String
    ) async throws -> [VisionDetection] {
        // Simulate object detection with realistic mock data
        // In production, this would use Vision framework or ML models

        try await Task.sleep(nanoseconds: UInt64(Double.random(in: 50...150) * 1_000_000))

        return generateMockDetections(for: objectType, imageSize: image.size)
    }

    // MARK: - Text Detection

    func detectText(in image: UIImage) async throws -> [String] {
        guard let cgImage = image.cgImage else {
            throw VisionError.invalidImage
        }

        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: [])
                    return
                }

                let recognizedText = observations.compactMap { observation in
                    observation.topCandidates(1).first?.string
                }

                continuation.resume(returning: recognizedText)
            }

            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }

    // MARK: - Mock Detection Generation

    private func generateMockDetections(for objectType: String, imageSize: CGSize) -> [VisionDetection] {
        let config = getDetectionConfig(for: objectType)

        var detections: [VisionDetection] = []

        for _ in 0..<config.count {
            let detection = VisionDetection(
                boundingBox: generateRandomBoundingBox(),
                confidence: Double.random(in: config.confidenceRange),
                area: Double.random(in: 0.05...0.2),
                metadata: config.metadata
            )

            detections.append(detection)
        }

        return detections
    }

    private func getDetectionConfig(for objectType: String) -> DetectionConfig {
        switch objectType {
        case "hail_damage":
            return DetectionConfig(
                count: Int.random(in: 2...5),
                confidenceRange: 0.75...0.95,
                metadata: ["intensity": Double.random(in: 0.5...0.9)]
            )

        case "wind_damage":
            return DetectionConfig(
                count: Int.random(in: 1...3),
                confidenceRange: 0.7...0.9,
                metadata: ["displacement": Double.random(in: 0.4...0.8)]
            )

        case "missing_shingles":
            return DetectionConfig(
                count: Int.random(in: 1...4),
                confidenceRange: 0.8...0.95,
                metadata: [:]
            )

        case "hvac_wear", "hvac_corrosion":
            return DetectionConfig(
                count: Int.random(in: 1...2),
                confidenceRange: 0.7...0.88,
                metadata: [
                    "corrosion": Double.random(in: 0.3...0.7),
                    "wear": Double.random(in: 0.4...0.8)
                ]
            )

        case "landscape_damage":
            return DetectionConfig(
                count: Int.random(in: 1...3),
                confidenceRange: 0.65...0.85,
                metadata: ["category": ["erosion", "dead_vegetation", "drainage"].randomElement() ?? "erosion"]
            )

        case "asphalt_shingles", "plywood", "osb":
            return DetectionConfig(
                count: Int.random(in: 3...8),
                confidenceRange: 0.8...0.95,
                metadata: ["shadow_intensity": Double.random(in: 0.3...0.7)]
            )

        case "gravel", "mulch", "soil", "sand":
            return DetectionConfig(
                count: 1,
                confidenceRange: 0.75...0.9,
                metadata: [
                    "shadow_intensity": Double.random(in: 0.4...0.8),
                    "texture_detail": Double.random(in: 0.5...0.9)
                ]
            )

        case "person", "truck", "wheelbarrow", "shovel", "bucket", "pallet":
            return DetectionConfig(
                count: Int.random(in: 0...1),
                confidenceRange: 0.85...0.98,
                metadata: [:]
            )

        default:
            return DetectionConfig(
                count: Int.random(in: 1...3),
                confidenceRange: 0.7...0.9,
                metadata: [:]
            )
        }
    }

    private func generateRandomBoundingBox() -> CGRect {
        let x = CGFloat.random(in: 0.1...0.6)
        let y = CGFloat.random(in: 0.1...0.6)
        let width = CGFloat.random(in: 0.15...0.3)
        let height = CGFloat.random(in: 0.1...0.25)

        return CGRect(x: x, y: y, width: width, height: height)
    }

    // MARK: - Supporting Types

    private struct DetectionConfig {
        let count: Int
        let confidenceRange: ClosedRange<Double>
        let metadata: [String: Any]
    }
}

// MARK: - Vision Detection Model

struct VisionDetection {
    let boundingBox: CGRect
    let confidence: Double
    let area: Double
    let metadata: [String: Any]
    let mask: SegmentationMask?

    init(
        boundingBox: CGRect,
        confidence: Double,
        area: Double,
        metadata: [String: Any],
        mask: SegmentationMask? = nil
    ) {
        self.boundingBox = boundingBox
        self.confidence = confidence
        self.area = area
        self.metadata = metadata
        self.mask = mask ?? VisionDetection.generateMockMask(for: boundingBox)
    }

    private static func generateMockMask(for bbox: CGRect) -> SegmentationMask? {
        // Generate a simple polygon mask around the bounding box
        let points: [[CGFloat]] = [
            [bbox.minX, bbox.minY],
            [bbox.maxX, bbox.minY],
            [bbox.maxX, bbox.maxY],
            [bbox.minX, bbox.maxY]
        ]

        return SegmentationMask(points: points, confidence: 0.85)
    }
}

// MARK: - Errors

enum VisionError: Error, LocalizedError {
    case invalidImage
    case detectionFailed
    case textRecognitionFailed

    var errorDescription: String? {
        switch self {
        case .invalidImage:
            return "Invalid image for vision processing"
        case .detectionFailed:
            return "Object detection failed"
        case .textRecognitionFailed:
            return "Text recognition failed"
        }
    }
}
