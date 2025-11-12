//
//  RenderingUtilities.swift
//  CompanyCamProjectManagement
//
//  Utilities for rendering bounding boxes and segmentation masks
//

import Foundation
import UIKit
import CoreGraphics

class DetectionRenderer {

    // MARK: - Configuration

    struct RenderConfiguration {
        let boxColor: UIColor
        let boxWidth: CGFloat
        let labelBackgroundColor: UIColor
        let labelTextColor: UIColor
        let labelFont: UIFont
        let maskOpacity: CGFloat
        let showConfidence: Bool
        let showLabels: Bool

        static let `default` = RenderConfiguration(
            boxColor: .systemBlue,
            boxWidth: 2.0,
            labelBackgroundColor: .systemBlue,
            labelTextColor: .white,
            labelFont: UIFont.systemFont(ofSize: 12, weight: .medium),
            maskOpacity: 0.3,
            showConfidence: true,
            showLabels: true
        )

        static let damage = RenderConfiguration(
            boxColor: .systemRed,
            boxWidth: 3.0,
            labelBackgroundColor: .systemRed,
            labelTextColor: .white,
            labelFont: UIFont.systemFont(ofSize: 14, weight: .bold),
            maskOpacity: 0.4,
            showConfidence: true,
            showLabels: true
        )

        static let material = RenderConfiguration(
            boxColor: .systemGreen,
            boxWidth: 2.5,
            labelBackgroundColor: .systemGreen,
            labelTextColor: .white,
            labelFont: UIFont.systemFont(ofSize: 12, weight: .medium),
            maskOpacity: 0.35,
            showConfidence: true,
            showLabels: true
        )
    }

    // MARK: - Damage Rendering

    func renderDamageDetections(
        _ damages: [DamageDetection],
        on image: UIImage,
        config: RenderConfiguration = .damage
    ) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: image.size)

        return renderer.image { context in
            // Draw original image
            image.draw(at: .zero)

            let cgContext = context.cgContext

            for damage in damages {
                // Render segmentation mask if available
                if let mask = damage.segmentationMask {
                    renderSegmentationMask(
                        mask,
                        imageSize: image.size,
                        color: getSeverityColor(damage.severity),
                        opacity: config.maskOpacity,
                        in: cgContext
                    )
                }

                // Render bounding box
                let rect = denormalizeBoundingBox(damage.boundingBox, imageSize: image.size)
                renderBoundingBox(
                    rect,
                    color: getSeverityColor(damage.severity),
                    width: config.boxWidth,
                    in: cgContext
                )

                // Render label
                if config.showLabels {
                    let label = createDamageLabel(
                        damage,
                        showConfidence: config.showConfidence
                    )
                    renderLabel(
                        label,
                        at: rect.origin,
                        backgroundColor: getSeverityColor(damage.severity),
                        textColor: config.labelTextColor,
                        font: config.labelFont,
                        in: cgContext
                    )
                }
            }
        }
    }

    // MARK: - Material Rendering

    func renderMaterialDetections(
        _ materials: [MaterialDetection],
        on image: UIImage,
        config: RenderConfiguration = .material
    ) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: image.size)

        return renderer.image { context in
            // Draw original image
            image.draw(at: .zero)

            let cgContext = context.cgContext

            for material in materials {
                // Render all bounding boxes for this material
                for (index, bbox) in material.boundingBoxes.enumerated() {
                    let rect = denormalizeBoundingBox(bbox, imageSize: image.size)

                    renderBoundingBox(
                        rect,
                        color: config.boxColor,
                        width: config.boxWidth,
                        in: cgContext
                    )

                    // Only label the first box with material info
                    if index == 0 && config.showLabels {
                        let label = createMaterialLabel(
                            material,
                            showConfidence: config.showConfidence
                        )
                        renderLabel(
                            label,
                            at: rect.origin,
                            backgroundColor: config.labelBackgroundColor,
                            textColor: config.labelTextColor,
                            font: config.labelFont,
                            in: cgContext
                        )
                    }
                }
            }
        }
    }

    // MARK: - Volume Rendering

    func renderVolumeEstimates(
        _ volumes: [VolumeEstimate],
        on image: UIImage,
        config: RenderConfiguration = .default
    ) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: image.size)

        return renderer.image { context in
            // Draw original image
            image.draw(at: .zero)

            let cgContext = context.cgContext

            for volume in volumes {
                let rect = denormalizeBoundingBox(volume.boundingBox, imageSize: image.size)

                renderBoundingBox(
                    rect,
                    color: .systemOrange,
                    width: config.boxWidth,
                    in: cgContext
                )

                if config.showLabels {
                    let label = createVolumeLabel(
                        volume,
                        showConfidence: config.showConfidence
                    )
                    renderLabel(
                        label,
                        at: rect.origin,
                        backgroundColor: .systemOrange,
                        textColor: config.labelTextColor,
                        font: config.labelFont,
                        in: cgContext
                    )
                }
            }
        }
    }

    // MARK: - Complete Detection Rendering

    func renderCompleteDetection(
        _ result: DetectionResult,
        on image: UIImage
    ) -> UIImage {
        var renderedImage = image

        // Render damages
        if !result.damages.isEmpty {
            renderedImage = renderDamageDetections(
                result.damages,
                on: renderedImage,
                config: .damage
            )
        }

        // Render materials
        if !result.materials.isEmpty {
            renderedImage = renderMaterialDetections(
                result.materials,
                on: renderedImage,
                config: .material
            )
        }

        // Render volumes
        if !result.volumes.isEmpty {
            renderedImage = renderVolumeEstimates(
                result.volumes,
                on: renderedImage,
                config: .default
            )
        }

        return renderedImage
    }

    // MARK: - Core Rendering Methods

    private func renderBoundingBox(
        _ rect: CGRect,
        color: UIColor,
        width: CGFloat,
        in context: CGContext
    ) {
        context.setStrokeColor(color.cgColor)
        context.setLineWidth(width)
        context.stroke(rect)

        // Add corner emphasis
        let cornerLength: CGFloat = 15.0
        context.setLineWidth(width * 1.5)

        // Top-left
        context.move(to: CGPoint(x: rect.minX, y: rect.minY + cornerLength))
        context.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        context.addLine(to: CGPoint(x: rect.minX + cornerLength, y: rect.minY))

        // Top-right
        context.move(to: CGPoint(x: rect.maxX - cornerLength, y: rect.minY))
        context.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        context.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + cornerLength))

        // Bottom-right
        context.move(to: CGPoint(x: rect.maxX, y: rect.maxY - cornerLength))
        context.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        context.addLine(to: CGPoint(x: rect.maxX - cornerLength, y: rect.maxY))

        // Bottom-left
        context.move(to: CGPoint(x: rect.minX + cornerLength, y: rect.maxY))
        context.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        context.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - cornerLength))

        context.strokePath()
    }

    private func renderSegmentationMask(
        _ mask: SegmentationMask,
        imageSize: CGSize,
        color: UIColor,
        opacity: CGFloat,
        in context: CGContext
    ) {
        let points = mask.cgPoints.map { point in
            CGPoint(
                x: point.x * imageSize.width,
                y: point.y * imageSize.height
            )
        }

        guard !points.isEmpty else { return }

        context.saveGState()

        // Create path from mask points
        let path = CGMutablePath()
        path.move(to: points[0])
        for point in points.dropFirst() {
            path.addLine(to: point)
        }
        path.closeSubpath()

        // Fill with semi-transparent color
        context.setFillColor(color.withAlphaComponent(opacity).cgColor)
        context.addPath(path)
        context.fillPath()

        // Stroke outline
        context.setStrokeColor(color.cgColor)
        context.setLineWidth(1.5)
        context.addPath(path)
        context.strokePath()

        context.restoreGState()
    }

    private func renderLabel(
        _ text: String,
        at origin: CGPoint,
        backgroundColor: UIColor,
        textColor: UIColor,
        font: UIFont,
        in context: CGContext
    ) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: textColor
        ]

        let attributedText = NSAttributedString(string: text, attributes: attributes)
        let textSize = attributedText.size()

        let padding: CGFloat = 4.0
        let labelRect = CGRect(
            x: origin.x,
            y: origin.y - textSize.height - padding * 2,
            width: textSize.width + padding * 2,
            height: textSize.height + padding * 2
        )

        // Draw background
        context.setFillColor(backgroundColor.cgColor)
        context.fill(labelRect)

        // Draw text
        let textRect = CGRect(
            x: labelRect.origin.x + padding,
            y: labelRect.origin.y + padding,
            width: textSize.width,
            height: textSize.height
        )

        attributedText.draw(in: textRect)
    }

    // MARK: - Label Creation

    private func createDamageLabel(_ damage: DamageDetection, showConfidence: Bool) -> String {
        var label = damage.damageType.displayName

        if showConfidence {
            label += String(format: " %.0f%%", damage.confidence * 100)
        }

        label += " (\(damage.severity.displayName))"

        return label
    }

    private func createMaterialLabel(_ material: MaterialDetection, showConfidence: Bool) -> String {
        var label = material.materialType.displayName

        if let brand = material.brand {
            label += " - \(brand)"
        }

        label += " x\(material.quantity)"

        if showConfidence {
            label += String(format: " (%.0f%%)", material.confidence * 100)
        }

        return label
    }

    private func createVolumeLabel(_ volume: VolumeEstimate, showConfidence: Bool) -> String {
        var label = String(format: "%.1f cu yd", volume.cubicYards)

        if let refObject = volume.referenceObject {
            label += " (ref: \(refObject))"
        }

        if showConfidence {
            label += String(format: " %.0f%%", volume.confidence * 100)
        }

        return label
    }

    // MARK: - Helper Methods

    private func denormalizeBoundingBox(_ bbox: DetectionBoundingBox, imageSize: CGSize) -> CGRect {
        return CGRect(
            x: bbox.x * imageSize.width,
            y: bbox.y * imageSize.height,
            width: bbox.width * imageSize.width,
            height: bbox.height * imageSize.height
        )
    }

    private func getSeverityColor(_ severity: DamageSeverity) -> UIColor {
        switch severity {
        case .minor:
            return .systemYellow
        case .moderate:
            return .systemOrange
        case .severe:
            return .systemRed
        case .critical:
            return UIColor(red: 0.6, green: 0.0, blue: 0.0, alpha: 1.0)
        }
    }
}

// MARK: - Export Utilities

extension DetectionRenderer {

    /// Export rendered image with detections to file
    func exportRenderedImage(
        _ image: UIImage,
        to url: URL,
        format: ImageFormat = .jpeg,
        quality: CGFloat = 0.9
    ) throws {
        let data: Data?

        switch format {
        case .jpeg:
            data = image.jpegData(compressionQuality: quality)
        case .png:
            data = image.pngData()
        }

        guard let imageData = data else {
            throw RenderingError.exportFailed(reason: "Failed to convert image to \(format.rawValue)")
        }

        try imageData.write(to: url, options: .atomic)
    }

    enum ImageFormat: String {
        case jpeg = "JPEG"
        case png = "PNG"
    }
}

// MARK: - Annotation Utilities

class AnnotationUtilities {

    /// Create annotation overlay view
    static func createAnnotationView(
        for detections: [DamageDetection],
        imageSize: CGSize
    ) -> UIView {
        let view = UIView(frame: CGRect(origin: .zero, size: imageSize))
        view.backgroundColor = .clear

        for detection in detections {
            let boxView = createBoundingBoxView(
                for: detection.boundingBox,
                imageSize: imageSize,
                color: getSeverityColor(detection.severity)
            )
            view.addSubview(boxView)

            let labelView = createLabelView(
                text: detection.damageType.displayName,
                at: detection.boundingBox,
                imageSize: imageSize,
                color: getSeverityColor(detection.severity)
            )
            view.addSubview(labelView)
        }

        return view
    }

    private static func createBoundingBoxView(
        for bbox: DetectionBoundingBox,
        imageSize: CGSize,
        color: UIColor
    ) -> UIView {
        let rect = CGRect(
            x: bbox.x * imageSize.width,
            y: bbox.y * imageSize.height,
            width: bbox.width * imageSize.width,
            height: bbox.height * imageSize.height
        )

        let view = UIView(frame: rect)
        view.backgroundColor = .clear
        view.layer.borderColor = color.cgColor
        view.layer.borderWidth = 2.0
        view.layer.cornerRadius = 4.0

        return view
    }

    private static func createLabelView(
        text: String,
        at bbox: DetectionBoundingBox,
        imageSize: CGSize,
        color: UIColor
    ) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = UIFont.systemFont(ofSize: 12, weight: .medium)
        label.textColor = .white
        label.backgroundColor = color
        label.textAlignment = .center
        label.layer.cornerRadius = 4.0
        label.layer.masksToBounds = true

        let size = label.sizeThatFits(CGSize(width: 200, height: 30))
        label.frame = CGRect(
            x: bbox.x * imageSize.width,
            y: bbox.y * imageSize.height - size.height - 4,
            width: size.width + 8,
            height: size.height + 4
        )

        return label
    }

    private static func getSeverityColor(_ severity: DamageSeverity) -> UIColor {
        switch severity {
        case .minor:
            return .systemYellow
        case .moderate:
            return .systemOrange
        case .severe:
            return .systemRed
        case .critical:
            return UIColor(red: 0.6, green: 0.0, blue: 0.0, alpha: 1.0)
        }
    }
}

// MARK: - Errors

enum RenderingError: Error, LocalizedError {
    case exportFailed(reason: String)
    case invalidImageSize
    case renderingFailed(reason: String)

    var errorDescription: String? {
        switch self {
        case .exportFailed(let reason):
            return "Failed to export image: \(reason)"
        case .invalidImageSize:
            return "Invalid image size for rendering"
        case .renderingFailed(let reason):
            return "Rendering failed: \(reason)"
        }
    }
}
