//
//  ImageProcessingUtilities.swift
//  CompanyCamProjectManagement
//
//  Image processing and helper utilities
//

import Foundation
import UIKit
import CoreImage
import Accelerate

class ImageProcessingUtilities {

    // MARK: - Image Optimization

    /// Optimize image for AI processing
    static func optimizeForProcessing(
        _ image: UIImage,
        targetSize: CGSize = CGSize(width: 1024, height: 1024),
        compressionQuality: CGFloat = 0.8
    ) -> UIImage? {
        // Resize if needed
        let resizedImage = resize(image, to: targetSize, maintainAspectRatio: true)

        // Normalize orientation
        let orientedImage = normalizeOrientation(resizedImage)

        // Enhance contrast if needed
        let enhancedImage = enhanceContrast(orientedImage, factor: 1.1)

        return enhancedImage
    }

    /// Resize image to target size
    static func resize(
        _ image: UIImage,
        to targetSize: CGSize,
        maintainAspectRatio: Bool = true
    ) -> UIImage {
        var newSize = targetSize

        if maintainAspectRatio {
            let aspectRatio = image.size.width / image.size.height
            let targetAspectRatio = targetSize.width / targetSize.height

            if aspectRatio > targetAspectRatio {
                // Image is wider
                newSize.height = targetSize.width / aspectRatio
            } else {
                // Image is taller
                newSize.width = targetSize.height * aspectRatio
            }
        }

        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    /// Normalize image orientation
    static func normalizeOrientation(_ image: UIImage) -> UIImage {
        if image.imageOrientation == .up {
            return image
        }

        let renderer = UIGraphicsImageRenderer(size: image.size)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }

    // MARK: - Image Enhancement

    /// Enhance contrast
    static func enhanceContrast(_ image: UIImage, factor: CGFloat = 1.2) -> UIImage {
        guard let ciImage = CIImage(image: image) else { return image }

        let filter = CIFilter(name: "CIColorControls")
        filter?.setValue(ciImage, forKey: kCIInputImageKey)
        filter?.setValue(factor, forKey: kCIInputContrastKey)

        guard let outputImage = filter?.outputImage,
              let cgImage = CIContext().createCGImage(outputImage, from: outputImage.extent) else {
            return image
        }

        return UIImage(cgImage: cgImage)
    }

    /// Adjust brightness
    static func adjustBrightness(_ image: UIImage, brightness: CGFloat = 0.0) -> UIImage {
        guard let ciImage = CIImage(image: image) else { return image }

        let filter = CIFilter(name: "CIColorControls")
        filter?.setValue(ciImage, forKey: kCIInputImageKey)
        filter?.setValue(brightness, forKey: kCIInputBrightnessKey)

        guard let outputImage = filter?.outputImage,
              let cgImage = CIContext().createCGImage(outputImage, from: outputImage.extent) else {
            return image
        }

        return UIImage(cgImage: cgImage)
    }

    /// Sharpen image
    static func sharpen(_ image: UIImage, intensity: CGFloat = 0.5) -> UIImage {
        guard let ciImage = CIImage(image: image) else { return image }

        let filter = CIFilter(name: "CISharpenLuminance")
        filter?.setValue(ciImage, forKey: kCIInputImageKey)
        filter?.setValue(intensity, forKey: kCIInputSharpnessKey)

        guard let outputImage = filter?.outputImage,
              let cgImage = CIContext().createCGImage(outputImage, from: outputImage.extent) else {
            return image
        }

        return UIImage(cgImage: cgImage)
    }

    // MARK: - Color Analysis

    /// Analyze dominant colors in image
    static func analyzeDominantColors(_ image: UIImage, count: Int = 5) -> [UIColor] {
        guard let cgImage = image.cgImage else { return [] }

        let width = cgImage.width
        let height = cgImage.height
        let bytesPerPixel = 4
        let bytesPerRow = bytesPerPixel * width
        let bitsPerComponent = 8

        var pixelData = [UInt8](repeating: 0, count: width * height * bytesPerPixel)

        guard let context = CGContext(
            data: &pixelData,
            width: width,
            height: height,
            bitsPerComponent: bitsPerComponent,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return []
        }

        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

        var colorCounts: [String: Int] = [:]

        // Sample every 10th pixel for performance
        for y in stride(from: 0, to: height, by: 10) {
            for x in stride(from: 0, to: width, by: 10) {
                let offset = (y * width + x) * bytesPerPixel
                let r = pixelData[offset]
                let g = pixelData[offset + 1]
                let b = pixelData[offset + 2]

                // Quantize colors to reduce variation
                let qr = (r / 32) * 32
                let qg = (g / 32) * 32
                let qb = (b / 32) * 32

                let key = "\(qr)-\(qg)-\(qb)"
                colorCounts[key, default: 0] += 1
            }
        }

        let sortedColors = colorCounts.sorted { $0.value > $1.value }
            .prefix(count)
            .compactMap { key, _ -> UIColor? in
                let components = key.split(separator: "-").compactMap { Int($0) }
                guard components.count == 3 else { return nil }
                return UIColor(
                    red: CGFloat(components[0]) / 255.0,
                    green: CGFloat(components[1]) / 255.0,
                    blue: CGFloat(components[2]) / 255.0,
                    alpha: 1.0
                )
            }

        return Array(sortedColors)
    }

    /// Calculate average brightness
    static func calculateAverageBrightness(_ image: UIImage) -> CGFloat {
        guard let cgImage = image.cgImage else { return 0.5 }

        let width = cgImage.width
        let height = cgImage.height
        let bytesPerPixel = 4
        let bytesPerRow = bytesPerPixel * width

        var pixelData = [UInt8](repeating: 0, count: width * height * bytesPerPixel)

        guard let context = CGContext(
            data: &pixelData,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return 0.5
        }

        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

        var totalBrightness: CGFloat = 0.0
        var pixelCount = 0

        for y in stride(from: 0, to: height, by: 10) {
            for x in stride(from: 0, to: width, by: 10) {
                let offset = (y * width + x) * bytesPerPixel
                let r = CGFloat(pixelData[offset]) / 255.0
                let g = CGFloat(pixelData[offset + 1]) / 255.0
                let b = CGFloat(pixelData[offset + 2]) / 255.0

                // Calculate perceived brightness
                let brightness = (0.299 * r + 0.587 * g + 0.114 * b)
                totalBrightness += brightness
                pixelCount += 1
            }
        }

        return pixelCount > 0 ? totalBrightness / CGFloat(pixelCount) : 0.5
    }

    // MARK: - Edge Detection

    /// Detect edges in image
    static func detectEdges(_ image: UIImage, threshold: CGFloat = 0.5) -> UIImage? {
        guard let ciImage = CIImage(image: image) else { return nil }

        let filter = CIFilter(name: "CIEdges")
        filter?.setValue(ciImage, forKey: kCIInputImageKey)
        filter?.setValue(threshold, forKey: kCIInputIntensityKey)

        guard let outputImage = filter?.outputImage,
              let cgImage = CIContext().createCGImage(outputImage, from: outputImage.extent) else {
            return nil
        }

        return UIImage(cgImage: cgImage)
    }

    // MARK: - Cropping and Transformations

    /// Crop image to specific region
    static func crop(_ image: UIImage, to rect: CGRect) -> UIImage? {
        guard let cgImage = image.cgImage?.cropping(to: rect) else {
            return nil
        }

        return UIImage(cgImage: cgImage, scale: image.scale, orientation: image.imageOrientation)
    }

    /// Rotate image by degrees
    static func rotate(_ image: UIImage, degrees: CGFloat) -> UIImage {
        let radians = degrees * .pi / 180.0

        var newSize = CGRect(origin: .zero, size: image.size)
            .applying(CGAffineTransform(rotationAngle: radians))
            .integral.size

        newSize.width = abs(newSize.width)
        newSize.height = abs(newSize.height)

        let renderer = UIGraphicsImageRenderer(size: newSize)

        return renderer.image { context in
            let cgContext = context.cgContext

            cgContext.translateBy(x: newSize.width / 2, y: newSize.height / 2)
            cgContext.rotate(by: radians)

            image.draw(
                in: CGRect(
                    x: -image.size.width / 2,
                    y: -image.size.height / 2,
                    width: image.size.width,
                    height: image.size.height
                )
            )
        }
    }

    // MARK: - Metadata Extraction

    /// Extract EXIF metadata from image
    static func extractMetadata(_ image: UIImage) -> [String: Any]? {
        guard let imageData = image.jpegData(compressionQuality: 1.0),
              let imageSource = CGImageSourceCreateWithData(imageData as CFData, nil),
              let metadata = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, nil) as? [String: Any] else {
            return nil
        }

        return metadata
    }

    /// Extract GPS coordinates from image
    static func extractGPSCoordinates(_ image: UIImage) -> (latitude: Double, longitude: Double)? {
        guard let metadata = extractMetadata(image),
              let gpsInfo = metadata[kCGImagePropertyGPSDictionary as String] as? [String: Any],
              let latitude = gpsInfo[kCGImagePropertyGPSLatitude as String] as? Double,
              let longitude = gpsInfo[kCGImagePropertyGPSLongitude as String] as? Double else {
            return nil
        }

        return (latitude, longitude)
    }

    // MARK: - Quality Assessment

    /// Assess image quality for AI processing
    static func assessQuality(_ image: UIImage) -> ImageQualityAssessment {
        let size = image.size
        let brightness = calculateAverageBrightness(image)

        // Check resolution
        let minDimension = min(size.width, size.height)
        let resolutionScore: CGFloat = min(minDimension / 800.0, 1.0)

        // Check brightness (optimal range: 0.3 - 0.7)
        let brightnessScore: CGFloat = {
            if brightness < 0.2 {
                return brightness / 0.2 * 0.5
            } else if brightness > 0.8 {
                return (1.0 - brightness) / 0.2 * 0.5
            } else {
                return 1.0
            }
        }()

        // Calculate overall quality
        let overallScore = (resolutionScore * 0.6 + brightnessScore * 0.4)

        let quality: ImageQuality
        if overallScore > 0.8 {
            quality = .excellent
        } else if overallScore > 0.6 {
            quality = .good
        } else if overallScore > 0.4 {
            quality = .fair
        } else {
            quality = .poor
        }

        return ImageQualityAssessment(
            quality: quality,
            resolutionScore: Double(resolutionScore),
            brightnessScore: Double(brightnessScore),
            overallScore: Double(overallScore),
            brightness: Double(brightness),
            size: size
        )
    }
}

// MARK: - Supporting Types

enum ImageQuality: String {
    case excellent = "Excellent"
    case good = "Good"
    case fair = "Fair"
    case poor = "Poor"
}

struct ImageQualityAssessment {
    let quality: ImageQuality
    let resolutionScore: Double
    let brightnessScore: Double
    let overallScore: Double
    let brightness: Double
    let size: CGSize

    var recommendations: [String] {
        var suggestions: [String] = []

        if resolutionScore < 0.6 {
            suggestions.append("Image resolution is low. Consider using higher resolution image.")
        }

        if brightness < 0.3 {
            suggestions.append("Image is too dark. Consider increasing exposure.")
        } else if brightness > 0.7 {
            suggestions.append("Image is too bright. Consider reducing exposure.")
        }

        if quality == .poor {
            suggestions.append("Overall image quality is poor. Retake photo if possible.")
        }

        return suggestions
    }
}

// MARK: - Batch Processing

extension ImageProcessingUtilities {

    /// Process multiple images in parallel
    static func processBatch(
        _ images: [UIImage],
        operation: @escaping (UIImage) -> UIImage?
    ) async -> [UIImage?] {
        await withTaskGroup(of: (Int, UIImage?).self) { group in
            for (index, image) in images.enumerated() {
                group.addTask {
                    (index, operation(image))
                }
            }

            var results = [(Int, UIImage?)]()
            for await result in group {
                results.append(result)
            }

            return results.sorted { $0.0 < $1.0 }.map { $0.1 }
        }
    }
}

// MARK: - Thumbnail Generation

extension ImageProcessingUtilities {

    /// Generate thumbnail
    static func generateThumbnail(
        _ image: UIImage,
        size: CGSize = CGSize(width: 200, height: 200)
    ) -> UIImage {
        return resize(image, to: size, maintainAspectRatio: true)
    }

    /// Generate multiple thumbnail sizes
    static func generateThumbnails(
        _ image: UIImage,
        sizes: [CGSize] = [
            CGSize(width: 100, height: 100),
            CGSize(width: 200, height: 200),
            CGSize(width: 400, height: 400)
        ]
    ) -> [CGSize: UIImage] {
        var thumbnails: [CGSize: UIImage] = [:]

        for size in sizes {
            thumbnails[size] = generateThumbnail(image, size: size)
        }

        return thumbnails
    }
}
