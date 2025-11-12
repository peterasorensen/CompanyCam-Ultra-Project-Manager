//
//  S3UploadManager.swift
//  CompanyCamProjectManagement
//
//  Manages file uploads to AWS S3 with progress tracking
//

import Foundation
import UIKit

/// Manages uploads to AWS S3 with multipart support and progress tracking
actor S3UploadManager {

    // MARK: - Properties

    static let shared = S3UploadManager()

    private let session: URLSession
    private let apiClient: APIClient
    private var activeUploads: [UUID: UploadTask] = [:]

    // MARK: - Configuration

    struct Configuration {
        let chunkSize: Int
        let maxConcurrentUploads: Int
        let compressionQuality: CGFloat

        static let `default` = Configuration(
            chunkSize: 5 * 1024 * 1024, // 5MB chunks for multipart
            maxConcurrentUploads: 3,
            compressionQuality: 0.8
        )
    }

    private let config: Configuration

    // MARK: - Initialization

    private init(config: Configuration = .default) {
        self.config = config
        self.apiClient = APIClient.shared

        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 300 // 5 minutes for large uploads
        configuration.allowsCellularAccess = true
        self.session = URLSession(configuration: configuration)
    }

    // MARK: - Upload Methods

    /// Upload a photo to S3
    func uploadPhoto(
        _ image: UIImage,
        projectId: String,
        metadata: PhotoMetadata? = nil,
        progressHandler: @escaping (Double) -> Void
    ) async throws -> UploadedPhoto {
        // Compress image
        guard let imageData = image.jpegData(compressionQuality: config.compressionQuality) else {
            throw UploadError.compressionFailed
        }

        let uploadId = UUID()
        let fileName = "\(uploadId.uuidString).jpg"

        // Step 1: Request presigned URL from backend
        let presignedURLRequest = PresignedURLRequest(
            projectId: projectId,
            fileName: fileName,
            fileSize: imageData.count,
            mimeType: "image/jpeg",
            metadata: metadata
        )

        let presignedResponse: PresignedURLResponse = try await apiClient.request(
            .uploadPhoto(projectId: projectId),
            method: .post,
            body: presignedURLRequest
        )

        // Step 2: Upload directly to S3 using presigned URL
        try await uploadToS3(
            data: imageData,
            presignedURL: presignedResponse.presignedUrl,
            uploadId: uploadId,
            progressHandler: progressHandler
        )

        // Step 3: Confirm upload with backend
        let confirmRequest = ConfirmUploadRequest(
            uploadId: presignedResponse.uploadId,
            projectId: projectId,
            metadata: metadata
        )

        let uploadedPhoto: UploadedPhoto = try await apiClient.request(
            .photo(id: presignedResponse.uploadId),
            method: .put,
            body: confirmRequest
        )

        return uploadedPhoto
    }

    /// Upload a video to S3
    func uploadVideo(
        _ videoURL: URL,
        projectId: String,
        metadata: VideoMetadata? = nil,
        progressHandler: @escaping (Double) -> Void
    ) async throws -> UploadedVideo {
        // Read video data
        let videoData = try Data(contentsOf: videoURL)

        let uploadId = UUID()
        let fileName = "\(uploadId.uuidString).mp4"

        // Step 1: Request presigned URL for multipart upload
        let presignedURLRequest = PresignedURLRequest(
            projectId: projectId,
            fileName: fileName,
            fileSize: videoData.count,
            mimeType: "video/mp4",
            metadata: nil
        )

        let presignedResponse: PresignedURLResponse = try await apiClient.request(
            .uploadPhoto(projectId: projectId), // Using same endpoint for videos
            method: .post,
            body: presignedURLRequest
        )

        // Step 2: Upload using multipart if file is large
        if videoData.count > config.chunkSize {
            try await uploadLargeFileToS3(
                data: videoData,
                presignedURLResponse: presignedResponse,
                uploadId: uploadId,
                progressHandler: progressHandler
            )
        } else {
            try await uploadToS3(
                data: videoData,
                presignedURL: presignedResponse.presignedUrl,
                uploadId: uploadId,
                progressHandler: progressHandler
            )
        }

        // Step 3: Confirm upload
        let confirmRequest = ConfirmVideoUploadRequest(
            uploadId: presignedResponse.uploadId,
            projectId: projectId,
            metadata: metadata
        )

        let uploadedVideo: UploadedVideo = try await apiClient.request(
            .photo(id: presignedResponse.uploadId),
            method: .put,
            body: confirmRequest
        )

        return uploadedVideo
    }

    /// Cancel an active upload
    func cancelUpload(uploadId: UUID) {
        if let task = activeUploads[uploadId] {
            task.task.cancel()
            activeUploads.removeValue(forKey: uploadId)
        }
    }

    /// Get progress for an active upload
    func getProgress(uploadId: UUID) -> Double? {
        return activeUploads[uploadId]?.progress
    }

    // MARK: - Private Upload Methods

    private func uploadToS3(
        data: Data,
        presignedURL: String,
        uploadId: UUID,
        progressHandler: @escaping (Double) -> Void
    ) async throws {
        guard let url = URL(string: presignedURL) else {
            throw UploadError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
        request.httpBody = data

        // Create upload task with progress tracking
        let task = session.uploadTask(with: request, from: data)

        let uploadTask = UploadTask(task: task, progress: 0)
        activeUploads[uploadId] = uploadTask

        // Track progress
        let progressObserver = Task {
            while !Task.isCancelled {
                if let progress = activeUploads[uploadId]?.progress {
                    progressHandler(progress)
                }
                try? await Task.sleep(nanoseconds: 100_000_000) // 0.1 seconds
            }
        }

        defer {
            progressObserver.cancel()
            activeUploads.removeValue(forKey: uploadId)
        }

        // Perform upload
        let (_, response) = try await session.upload(for: request, from: data)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw UploadError.uploadFailed
        }

        progressHandler(1.0)
    }

    private func uploadLargeFileToS3(
        data: Data,
        presignedURLResponse: PresignedURLResponse,
        uploadId: UUID,
        progressHandler: @escaping (Double) -> Void
    ) async throws {
        let totalChunks = Int(ceil(Double(data.count) / Double(config.chunkSize)))
        var uploadedChunks = 0

        // Upload chunks in parallel (limited concurrency)
        try await withThrowingTaskGroup(of: Void.self) { group in
            for chunkIndex in 0..<totalChunks {
                // Limit concurrent uploads
                if group.isEmpty == false && uploadedChunks >= config.maxConcurrentUploads {
                    try await group.next()
                }

                group.addTask {
                    let start = chunkIndex * self.config.chunkSize
                    let end = min(start + self.config.chunkSize, data.count)
                    let chunkData = data[start..<end]

                    // Get presigned URL for this chunk
                    guard let chunkURL = presignedURLResponse.multipartUrls?[chunkIndex] else {
                        throw UploadError.invalidURL
                    }

                    try await self.uploadChunk(
                        chunkData,
                        to: chunkURL,
                        partNumber: chunkIndex + 1
                    )

                    uploadedChunks += 1
                    let progress = Double(uploadedChunks) / Double(totalChunks)
                    progressHandler(progress)
                }
            }

            try await group.waitForAll()
        }

        progressHandler(1.0)
    }

    private func uploadChunk(_ data: Data, to urlString: String, partNumber: Int) async throws {
        guard let url = URL(string: urlString) else {
            throw UploadError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")

        let (_, response) = try await session.upload(for: request, from: data)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw UploadError.chunkUploadFailed(partNumber)
        }
    }
}

// MARK: - Supporting Types

struct UploadTask {
    let task: URLSessionUploadTask
    var progress: Double
}

enum UploadError: LocalizedError {
    case compressionFailed
    case invalidURL
    case uploadFailed
    case chunkUploadFailed(Int)
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .compressionFailed:
            return "Failed to compress image"
        case .invalidURL:
            return "Invalid upload URL"
        case .uploadFailed:
            return "Upload failed"
        case .chunkUploadFailed(let part):
            return "Failed to upload chunk \(part)"
        case .invalidResponse:
            return "Invalid response from server"
        }
    }
}

struct PresignedURLRequest: Codable {
    let projectId: String
    let fileName: String
    let fileSize: Int
    let mimeType: String
    let metadata: PhotoMetadata?
}

struct PresignedURLResponse: Codable {
    let uploadId: String
    let presignedUrl: String
    let multipartUrls: [String]? // For large files
    let expiresAt: Date
}

struct ConfirmUploadRequest: Codable {
    let uploadId: String
    let projectId: String
    let metadata: PhotoMetadata?
}

struct ConfirmVideoUploadRequest: Codable {
    let uploadId: String
    let projectId: String
    let metadata: VideoMetadata?
}

struct UploadResponse: Codable {
    let id: String
    let url: String
    let thumbnailUrl: String?
    let uploadedAt: Date
}
