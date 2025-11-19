//
//  S3ImageCache.swift
//  CompanyCamProjectManagement
//
//  Service for downloading and caching images from S3
//

import Foundation
import UIKit

actor S3ImageCache {
    static let shared = S3ImageCache()

    private var memoryCache: NSCache<NSString, UIImage>
    private var downloadTasks: [String: Task<UIImage, Error>] = [:]

    private init() {
        memoryCache = NSCache<NSString, UIImage>()
        memoryCache.countLimit = 50 // Cache up to 50 images in memory
        memoryCache.totalCostLimit = 100 * 1024 * 1024 // 100 MB
    }

    /// Get image from cache or download from S3
    func image(for url: String) async throws -> UIImage {
        let cacheKey = url as NSString

        // Check memory cache first
        if let cachedImage = memoryCache.object(forKey: cacheKey) {
            return cachedImage
        }

        // Check disk cache
        if let diskImage = try? await loadFromDisk(url: url) {
            // Store in memory cache for faster access
            let cost = Int(diskImage.size.width * diskImage.size.height * 4) // Rough memory cost
            memoryCache.setObject(diskImage, forKey: cacheKey, cost: cost)
            return diskImage
        }

        // Check if already downloading
        if let existingTask = downloadTasks[url] {
            return try await existingTask.value
        }

        // Download from S3
        let task = Task<UIImage, Error> {
            try await downloadImage(from: url)
        }

        downloadTasks[url] = task

        do {
            let image = try await task.value
            downloadTasks.removeValue(forKey: url)

            // Cache the image
            let cost = Int(image.size.width * image.size.height * 4)
            memoryCache.setObject(image, forKey: cacheKey, cost: cost)

            // Save to disk cache
            try? await saveToDisk(image: image, url: url)

            return image
        } catch {
            downloadTasks.removeValue(forKey: url)
            throw error
        }
    }

    /// Download image from S3 URL
    private func downloadImage(from urlString: String) async throws -> UIImage {
        guard let url = URL(string: urlString) else {
            throw S3ImageCacheError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw S3ImageCacheError.downloadFailed
        }

        guard let image = UIImage(data: data) else {
            throw S3ImageCacheError.invalidImageData
        }

        return image
    }

    /// Load image from disk cache
    private func loadFromDisk(url: String) async throws -> UIImage {
        let cacheURL = try diskCacheURL(for: url)

        guard FileManager.default.fileExists(atPath: cacheURL.path) else {
            throw S3ImageCacheError.notInCache
        }

        let data = try Data(contentsOf: cacheURL)

        guard let image = UIImage(data: data) else {
            throw S3ImageCacheError.invalidImageData
        }

        return image
    }

    /// Save image to disk cache
    private func saveToDisk(image: UIImage, url: String) async throws {
        let cacheURL = try diskCacheURL(for: url)

        guard let data = image.jpegData(compressionQuality: 0.8) else {
            throw S3ImageCacheError.invalidImageData
        }

        // Create cache directory if needed
        let cacheDirectory = cacheURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)

        try data.write(to: cacheURL)
    }

    /// Get disk cache URL for a given S3 URL
    private func diskCacheURL(for urlString: String) throws -> URL {
        let cacheDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let s3CacheDirectory = cacheDirectory.appendingPathComponent("S3Images", isDirectory: true)

        // Create a safe filename from the URL
        let filename = urlString
            .addingPercentEncoding(withAllowedCharacters: .alphanumerics)?
            .replacingOccurrences(of: "%", with: "") ?? UUID().uuidString

        return s3CacheDirectory.appendingPathComponent(filename + ".jpg")
    }

    /// Clear all cached images
    func clearCache() {
        memoryCache.removeAllObjects()

        Task {
            let cacheDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            let s3CacheDirectory = cacheDirectory.appendingPathComponent("S3Images", isDirectory: true)

            try? FileManager.default.removeItem(at: s3CacheDirectory)
        }
    }

    /// Prefetch images for better UX
    func prefetch(urls: [String]) {
        Task {
            await withTaskGroup(of: Void.self) { group in
                for url in urls {
                    group.addTask {
                        try? await self.image(for: url)
                    }
                }
            }
        }
    }
}

enum S3ImageCacheError: LocalizedError {
    case invalidURL
    case downloadFailed
    case invalidImageData
    case notInCache

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid S3 URL"
        case .downloadFailed:
            return "Failed to download image from S3"
        case .invalidImageData:
            return "Invalid image data"
        case .notInCache:
            return "Image not in cache"
        }
    }
}
