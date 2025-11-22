//
//  APIModels.swift
//  CompanyCamProjectManagement
//
//  Data models for API requests and responses
//

import Foundation

// MARK: - Project Models

struct APIProject: Codable, Identifiable {
    let id: String
    let name: String
    let description: String?
    let industry: String
    let address: String?
    let clientName: String?
    let clientEmail: String?
    let clientPhone: String?
    let status: APIProjectStatus
    let createdAt: Date
    let updatedAt: Date
    let createdBy: String?
    let photoCount: Int?
    let checklistCount: Int?
    let completionPercentage: Double?
}

struct Address: Codable {
    let street: String?
    let city: String?
    let state: String?
    let zipCode: String?
    let country: String?
    let latitude: Double?
    let longitude: Double?
}

enum APIProjectStatus: String, Codable {
    case active
    case completed
    case archived
    case onHold = "on_hold"
}

struct CreateProjectRequest: Codable {
    let name: String
    let description: String?
    let industry: String
    let address: String?
}

struct UpdateProjectRequest: Codable {
    let name: String?
    let description: String?
    let status: APIProjectStatus?
    let address: String?
}

// MARK: - Photo Models

struct APIPhoto: Codable, Identifiable {
    let id: String
    let projectId: String
    let url: String
    let thumbnailUrl: String
    let fileName: String
    let fileSize: Int
    let width: Int
    let height: Int
    let mimeType: String
    let capturedAt: Date
    let uploadedAt: Date
    let uploadedBy: String
    let metadata: PhotoMetadata?
    let aiAnalysis: APIAIAnalysisResult?
}

struct PhotoMetadata: Codable {
    let description: String?
    let tags: [String]?
    let location: Location?
    let cameraInfo: CameraInfo?
}

struct Location: Codable {
    let latitude: Double
    let longitude: Double
    let altitude: Double?
    let accuracy: Double?
}

struct CameraInfo: Codable {
    let make: String?
    let model: String?
    let lens: String?
    let focalLength: Double?
    let aperture: Double?
    let iso: Int?
    let shutterSpeed: String?
}

struct APIAIAnalysisResult: Codable {
    let status: AnalysisStatus
    let damageDetection: APIDamageDetection?
    let materialDetection: APIMaterialDetection?
    let volumeEstimation: APIVolumeEstimation?
    let processedAt: Date?
    let confidence: Double?
}

enum AnalysisStatus: String, Codable {
    case pending
    case processing
    case completed
    case failed
}

struct APIDamageDetection: Codable {
    let damageTypes: [APIDamageType]
    let severity: APIDamageSeverity
    let affectedArea: Double? // In square feet
    let boundingBoxes: [APIBoundingBox]
}

enum APIDamageType: String, Codable {
    case hailImpact = "hail_impact"
    case windDamage = "wind_damage"
    case missingShingles = "missing_shingles"
    case waterDamage = "water_damage"
    case structuralDamage = "structural_damage"
    case cracking = "cracking"
    case deterioration = "deterioration"
}

enum APIDamageSeverity: String, Codable {
    case minor
    case moderate
    case severe
    case critical
}

struct APIBoundingBox: Codable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double
    let label: String
    let confidence: Double
}

struct APIMaterialDetection: Codable {
    let materials: [DetectedMaterial]
    let totalCount: Int
    let confidence: Double
}

struct DetectedMaterial: Codable {
    let type: APIMaterialType
    let brand: String?
    let quantity: Int
    let unit: String
    let boundingBoxes: [APIBoundingBox]
}

enum APIMaterialType: String, Codable {
    case shingles
    case plywood
    case gravel
    case mulch
    case lumber
    case concrete
    case bricks
    case tiles
    case other
}

struct APIVolumeEstimation: Codable {
    let volume: Double // In cubic yards
    let unit: String
    let confidence: Double
    let method: String // e.g., "depth_estimation", "reference_object"
}

struct UploadedPhoto: Codable {
    let id: String
    let url: String
    let thumbnailUrl: String
    let projectId: String
    let uploadedAt: Date
}

struct UploadedVideo: Codable {
    let id: String
    let url: String
    let thumbnailUrl: String
    let projectId: String
    let duration: Double
    let uploadedAt: Date
}

// MARK: - Checklist Models

struct APIChecklist: Codable, Identifiable {
    let id: String
    let projectId: String
    let name: String
    let description: String?
    let industry: String
    let items: [APIChecklistItem]
    let completedCount: Int
    let totalCount: Int
    let completionPercentage: Double
    let createdAt: Date
    let updatedAt: Date
}

struct APIChecklistItem: Codable, Identifiable {
    let id: String
    let checklistId: String
    let title: String
    let description: String?
    let order: Int
    let isCompleted: Bool
    let completedAt: Date?
    let completedBy: String?
    let requiresPhoto: Bool
    let requiresVerification: Bool
    let attachedPhotoIds: [String]?
    let createdAt: Date
    let updatedAt: Date
}

struct CreateChecklistRequest: Codable {
    let name: String
    let description: String?
    let templateId: String? // For industry templates
    let items: [CreateChecklistItemRequest]?
}

struct CreateChecklistItemRequest: Codable {
    let title: String
    let description: String?
    let order: Int
    let requiresPhoto: Bool
    let requiresVerification: Bool
}

struct UpdateChecklistItemRequest: Codable {
    let title: String?
    let description: String?
    let isCompleted: Bool?
    let attachedPhotoIds: [String]?
}

struct CompleteChecklistItemRequest: Codable {
    let photoIds: [String]?
    let notes: String?
}

// MARK: - Industry Template Models

struct APIIndustryTemplate: Codable, Identifiable {
    let id: String
    let industry: String
    let name: String
    let description: String
    let items: [APITemplateItem]
    let isDefault: Bool
}

struct APITemplateItem: Codable {
    let title: String
    let description: String?
    let order: Int
    let requiresPhoto: Bool
    let requiresVerification: Bool
    let category: String?
}

// MARK: - Report Models

struct APIReport: Codable, Identifiable {
    let id: String
    let projectId: String
    let title: String
    let type: APIReportType
    let status: APIReportStatus
    let generatedAt: Date
    let generatedBy: String
    let pdfUrl: String?
    let excelUrl: String?
    let includedPhotoIds: [String]
    let summary: ReportSummary?
}

enum APIReportType: String, Codable {
    case insuranceClaim = "insurance_claim"
    case projectProgress = "project_progress"
    case materialDelivery = "material_delivery"
    case inspection = "inspection"
    case custom
}

enum APIReportStatus: String, Codable {
    case generating
    case completed
    case failed
}

struct ReportSummary: Codable {
    let totalPhotos: Int
    let damagedAreas: Int
    let materialsCounted: Int
    let completedItems: Int
    let estimatedCost: Double?
}

struct GenerateReportRequest: Codable {
    let title: String
    let type: APIReportType
    let photoIds: [String]?
    let checklistIds: [String]?
    let includeSummary: Bool
    let includeAIAnalysis: Bool
}

// MARK: - User Models

struct User: Codable, Identifiable {
    let id: String
    let email: String
    let firstName: String
    let lastName: String
    let companyName: String?
    let role: UserRole
    let permissions: [Permission]
    let createdAt: Date
    let lastLoginAt: Date?
}

enum UserRole: String, Codable {
    case admin
    case projectManager = "project_manager"
    case fieldTechnician = "field_technician"
    case viewer
}

enum Permission: String, Codable {
    case createProject = "create_project"
    case deleteProject = "delete_project"
    case uploadPhoto = "upload_photo"
    case deletePhoto = "delete_photo"
    case createChecklist = "create_checklist"
    case completeChecklist = "complete_checklist"
    case generateReport = "generate_report"
    case manageUsers = "manage_users"
}

// MARK: - Authentication Models

struct LoginRequest: Codable {
    let email: String
    let password: String
}

struct LoginResponse: Codable {
    let accessToken: String
    let refreshToken: String
    let expiresIn: TimeInterval
    let tokenType: String
    let user: User
}

// MARK: - Voice Command Models

struct VoiceCommandRequest: Codable {
    let audioData: String // Base64 encoded audio
    let projectId: String?
    let checklistId: String?
    let context: String? // Additional context for AI
}

struct VoiceCommandResponse: Codable {
    let transcription: String
    let intent: CommandIntent
    let action: String?
    let parameters: [String: String]?
    let confidence: Double
}

enum CommandIntent: String, Codable {
    case createProject = "create_project"
    case updateChecklist = "update_checklist"
    case completeItem = "complete_item"
    case queryStatus = "query_status"
    case uploadPhoto = "upload_photo"
    case generateReport = "generate_report"
    case unknown
}

// MARK: - Video Models

struct VideoMetadata: Codable {
    let description: String?
    let duration: Double
    let fps: Int?
    let resolution: String?
    let tags: [String]?
}

// MARK: - Sync Models

struct APISyncStatus: Codable {
    let lastSyncedAt: Date?
    let pendingUploads: Int
    let pendingUpdates: Int
    let conflictCount: Int
}

struct SyncResponse<T: Codable>: Codable {
    let items: [T]
    let deletedIds: [String]
    let hasMore: Bool
    let nextCursor: String?
}

// MARK: - Common Response Types

/// Empty response for delete operations and other endpoints that don't return data
struct EmptyResponse: Codable {}
