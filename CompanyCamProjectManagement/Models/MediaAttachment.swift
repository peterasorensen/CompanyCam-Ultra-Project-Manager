//
//  MediaAttachment.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import Foundation
import SwiftData

@Model
final class MediaAttachment {
    var id: UUID
    var type: MediaType
    var url: String
    var thumbnailUrl: String?
    var fileName: String
    var fileSize: Int64
    var mimeType: String
    var uploadedAt: Date
    var uploadedBy: String

    // Analysis results
    var aiAnalysisResult: String?
    var aiConfidence: Double?
    var detectedTasks: [String]
    var analysisCompletedAt: Date?

    // Video specific
    var duration: TimeInterval?
    var frameCount: Int?
    var analyzedFrames: [VideoFrame]

    // Parent relationship
    var checklistItem: ChecklistItem?

    init(
        id: UUID = UUID(),
        type: MediaType,
        url: String,
        fileName: String,
        fileSize: Int64,
        mimeType: String,
        uploadedBy: String
    ) {
        self.id = id
        self.type = type
        self.url = url
        self.fileName = fileName
        self.fileSize = fileSize
        self.mimeType = mimeType
        self.uploadedAt = Date()
        self.uploadedBy = uploadedBy
        self.detectedTasks = []
        self.analyzedFrames = []
    }
}

enum MediaType: String, Codable {
    case photo = "Photo"
    case video = "Video"
    case voiceNote = "Voice Note"
}

struct VideoFrame: Codable {
    var timestamp: TimeInterval
    var analysisResult: String
    var confidence: Double
    var detectedItems: [String]
}
