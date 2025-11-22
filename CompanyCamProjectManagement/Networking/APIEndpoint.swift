//
//  APIEndpoint.swift
//  CompanyCamProjectManagement
//
//  API endpoint definitions
//

import Foundation

/// Defines all available API endpoints
enum APIEndpoint {
    // MARK: - Authentication
    case login
    case refreshToken
    case logout
    case verifyToken

    // MARK: - Projects
    case projects
    case project(id: String)
    case createProject
    case updateProject(id: String)
    case deleteProject(id: String)

    // MARK: - Photos
    case photos(projectId: String)
    case photo(id: String)
    case uploadPhoto(projectId: String)
    case uploadAndInferPhoto // New endpoint for upload + inference
    case deletePhoto(id: String)
    case photoMetadata(id: String)
    case analyzePhoto(id: String)

    // MARK: - Checklists
    case checklists(projectId: String)
    case checklist(id: String)
    case createChecklist(projectId: String)
    case updateChecklist(id: String)
    case deleteChecklist(id: String)

    // MARK: - Checklist Items
    case checklistItems(checklistId: String)
    case checklistItem(id: String)
    case createChecklistItem(checklistId: String)
    case updateChecklistItem(id: String)
    case deleteChecklistItem(id: String)
    case completeChecklistItem(id: String)

    // MARK: - Industry Templates
    case industryTemplates
    case industryTemplate(industry: String)

    // MARK: - Reports
    case reports(projectId: String)
    case report(id: String)
    case generateReport(projectId: String)
    case exportReport(id: String, format: APIExportFormat)

    // MARK: - AI Processing
    case analyzeDamage(photoId: String)
    case detectMaterials(photoId: String)
    case estimateVolume(photoId: String)
    case processVoiceCommand
    case parseVoiceCommands

    // MARK: - Sync
    case syncStatus
    case syncProjects(since: Date)
    case syncPhotos(since: Date)
    case syncChecklists(since: Date)

    // MARK: - Users
    case currentUser
    case updateUser
    case userPermissions

    // MARK: - WebSocket
    case webSocketURL
    case realtimeVoiceWebSocket

    // MARK: - Custom
    case custom(path: String)

    var path: String {
        switch self {
        // Authentication
        case .login: return "/auth/login"
        case .refreshToken: return "/auth/refresh"
        case .logout: return "/auth/logout"
        case .verifyToken: return "/auth/verify"

        // Projects
        case .projects: return "/projects"
        case .project(let id): return "/projects/\(id)"
        case .createProject: return "/projects"
        case .updateProject(let id): return "/projects/\(id)"
        case .deleteProject(let id): return "/projects/\(id)"

        // Photos
        case .photos: return "/photos"
        case .photo(let id): return "/photos/\(id)"
        case .uploadPhoto(let projectId): return "/projects/\(projectId)/photos"
        case .uploadAndInferPhoto: return "/photos/upload-and-infer"
        case .deletePhoto(let id): return "/photos/\(id)"
        case .photoMetadata(let id): return "/photos/\(id)/metadata"
        case .analyzePhoto(let id): return "/photos/\(id)/analyze"

        // Checklists
        case .checklists(let projectId): return "/projects/\(projectId)/checklists"
        case .checklist(let id): return "/checklists/\(id)"
        case .createChecklist(let projectId): return "/projects/\(projectId)/checklists"
        case .updateChecklist(let id): return "/checklists/\(id)"
        case .deleteChecklist(let id): return "/checklists/\(id)"

        // Checklist Items
        case .checklistItems(let checklistId): return "/checklists/\(checklistId)/items"
        case .checklistItem(let id): return "/checklist-items/\(id)"
        case .createChecklistItem(let checklistId): return "/checklists/\(checklistId)/items"
        case .updateChecklistItem(let id): return "/checklist-items/\(id)"
        case .deleteChecklistItem(let id): return "/checklist-items/\(id)"
        case .completeChecklistItem(let id): return "/checklist-items/\(id)/complete"

        // Industry Templates
        case .industryTemplates: return "/templates/industries"
        case .industryTemplate(let industry): return "/templates/industries/\(industry)"

        // Reports
        case .reports(let projectId): return "/projects/\(projectId)/reports"
        case .report(let id): return "/reports/\(id)"
        case .generateReport(let projectId): return "/projects/\(projectId)/reports/generate"
        case .exportReport(let id, let format): return "/reports/\(id)/export/\(format.rawValue)"

        // AI Processing
        case .analyzeDamage(let photoId): return "/ai/analyze-damage/\(photoId)"
        case .detectMaterials(let photoId): return "/ai/detect-materials/\(photoId)"
        case .estimateVolume(let photoId): return "/ai/estimate-volume/\(photoId)"
        case .processVoiceCommand: return "/ai/voice-command"
        case .parseVoiceCommands: return "/voice/parse-commands"

        // Sync
        case .syncStatus: return "/sync/status"
        case .syncProjects: return "/sync/projects"
        case .syncPhotos: return "/sync/photos"
        case .syncChecklists: return "/sync/checklists"

        // Users
        case .currentUser: return "/users/me"
        case .updateUser: return "/users/me"
        case .userPermissions: return "/users/me/permissions"

        // WebSocket
        case .webSocketURL: return "/ws"
        case .realtimeVoiceWebSocket: return "/realtime-voice"

        // Custom
        case .custom(let path): return path
        }
    }

    var parameters: [String: Any]? {
        switch self {
        case .syncProjects(let since),
             .syncPhotos(let since),
             .syncChecklists(let since):
            return ["since": ISO8601DateFormatter().string(from: since)]
        case .photos(let projectId):
            return ["projectId": projectId]
        default:
            return nil
        }
    }
}

enum APIExportFormat: String {
    case pdf
    case excel
    case json
}
