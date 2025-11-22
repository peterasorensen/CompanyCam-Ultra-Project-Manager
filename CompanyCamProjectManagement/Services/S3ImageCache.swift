//
//  S3ImageCache.swift
//  CompanyCamProjectManagement
//
//  Image caching service for S3 images
//

import UIKit

/// Service for caching images loaded from S3 URLs
@MainActor
class S3ImageCache {
    static let shared = S3ImageCache()

    private let cache = NSCache<NSString, UIImage>()
    private let fileManager = FileManager.default
    private let cacheDirectory: URL

    private init() {
        // Set up cache limits
        cache.countLimit = 100 // Max 100 images in memory
        cache.totalCostLimit = 50 * 1024 * 1024 // 50MB max

        // Create cache directory in tmp
        let tmpDirectory = fileManager.temporaryDirectory
        cacheDirectory = tmpDirectory.appendingPathComponent("S3ImageCache", isDirectory: true)

        // Create directory if it doesn't exist
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }

    /// Load an image from URL, using cache if available
    func image(for urlString: String) async throws -> UIImage {
        let cacheKey = urlString as NSString

        // Check memory cache first
        if let cachedImage = cache.object(forKey: cacheKey) {
            print("📦 S3ImageCache: Found in memory cache - \(urlString)")
            return cachedImage
        }

        // Check disk cache
        if let diskImage = loadFromDisk(urlString: urlString) {
            print("💾 S3ImageCache: Found on disk - \(urlString)")
            cache.setObject(diskImage, forKey: cacheKey)
            return diskImage
        }

        // Download from network
        print("🌐 S3ImageCache: Downloading - \(urlString)")
        guard let url = URL(string: urlString) else {
            print("❌ S3ImageCache: Invalid URL format - \(urlString)")
            throw CacheError.invalidURL
        }

        do {
            let (data, response) = try await URLSession.shared.data(from: url)

            guard let httpResponse = response as? HTTPURLResponse else {
                print("❌ S3ImageCache: Invalid response type - \(urlString)")
                throw CacheError.invalidResponse
            }

            print("📡 S3ImageCache: HTTP Status \(httpResponse.statusCode) for \(urlString)")

            guard (200...299).contains(httpResponse.statusCode) else {
                if httpResponse.statusCode == 403 {
                    print("❌ S3ImageCache: Access Denied (403) - Check S3 bucket permissions - \(urlString)")
                } else if httpResponse.statusCode == 404 {
                    print("❌ S3ImageCache: Not Found (404) - Image does not exist - \(urlString)")
                } else {
                    print("❌ S3ImageCache: HTTP Error \(httpResponse.statusCode) - \(urlString)")
                }
                throw CacheError.invalidResponse
            }

            guard let image = UIImage(data: data) else {
                print("❌ S3ImageCache: Failed to decode image data (\(data.count) bytes) - \(urlString)")
                throw CacheError.invalidImageData
            }

            // Save to caches
            cache.setObject(image, forKey: cacheKey)
            saveToDisk(image: image, urlString: urlString)

            print("✅ S3ImageCache: Downloaded and cached (\(data.count) bytes) - \(urlString)")
            return image
        } catch let error as CacheError {
            throw error
        } catch {
            print("❌ S3ImageCache: Network error - \(error.localizedDescription) - \(urlString)")
            throw CacheError.networkError(error)
        }
    }

    /// Clear all cached images
    func clearCache() {
        cache.removeAllObjects()
        try? fileManager.removeItem(at: cacheDirectory)
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }

    // MARK: - Private Helpers

    private func diskCacheURL(for urlString: String) -> URL {
        // Create a safe filename from the URL
        let filename = urlString
            .addingPercentEncoding(withAllowedCharacters: .alphanumerics)?
            .replacingOccurrences(of: "%", with: "_") ?? UUID().uuidString
        return cacheDirectory.appendingPathComponent(filename)
    }

    private func loadFromDisk(urlString: String) -> UIImage? {
        let fileURL = diskCacheURL(for: urlString)
        guard let data = try? Data(contentsOf: fileURL),
              let image = UIImage(data: data) else {
            return nil
        }
        return image
    }

    private func saveToDisk(image: UIImage, urlString: String) {
        guard let data = image.jpegData(compressionQuality: 0.8) else { return }
        let fileURL = diskCacheURL(for: urlString)
        try? data.write(to: fileURL)
    }
}

enum CacheError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case invalidImageData
    case networkError(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid image URL"
        case .invalidResponse:
            return "Invalid server response"
        case .invalidImageData:
            return "Invalid image data"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        }
    }
}
