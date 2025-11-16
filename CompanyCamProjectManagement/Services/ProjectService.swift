//
//  ProjectService.swift
//  CompanyCamProjectManagement
//
//  Service for managing projects via API
//

import Foundation

/// Service for managing projects with API integration
actor ProjectService {

    static let shared = ProjectService()

    private let apiClient = APIClient.shared

    private init() {}

    // MARK: - Project Operations

    /// Create a new project
    func createProject(
        name: String,
        description: String?,
        industry: String,
        address: String,
        clientName: String?,
        clientEmail: String?,
        clientPhone: String?,
        budget: Double?
    ) async throws -> APIProject {

        let request = CreateProjectAPIRequest(
            name: name,
            description: description,
            industry: industry,
            address: address,
            clientName: clientName,
            clientEmail: clientEmail,
            clientPhone: clientPhone,
            budget: budget,
            status: .active,
            startDate: ISO8601DateFormatter().string(from: Date())
        )

        let response: APIProjectResponse = try await apiClient.request(
            .createProject,
            method: .post,
            body: request
        )

        return response.data
    }

    /// List all projects
    func listProjects(
        page: Int = 1,
        limit: Int = 50,
        status: String? = nil,
        industry: String? = nil,
        search: String? = nil
    ) async throws -> [APIProject] {

        var endpoint = APIEndpoint.projects

        // TODO: Add query parameters support to APIEndpoint
        let response: APIProjectsListResponse = try await apiClient.request(
            endpoint,
            method: .get
        )

        return response.data
    }

    /// Get a specific project by ID
    func getProject(id: String) async throws -> APIProject {
        let response: APIProjectResponse = try await apiClient.request(
            .project(id: id),
            method: .get
        )

        return response.data
    }

    /// Update an existing project
    func updateProject(
        id: String,
        name: String?,
        description: String?,
        status: APIProjectStatus?
    ) async throws -> APIProject {

        let request = UpdateProjectAPIRequest(
            name: name,
            description: description,
            status: status
        )

        let response: APIProjectResponse = try await apiClient.request(
            .updateProject(id: id),
            method: .put,
            body: request
        )

        return response.data
    }

    /// Delete a project
    func deleteProject(id: String) async throws {
        let _: EmptyResponse = try await apiClient.request(
            .deleteProject(id: id),
            method: .delete
        )
    }
}

// MARK: - API Request/Response Models

struct CreateProjectAPIRequest: Codable {
    let name: String
    let description: String?
    let industry: String
    let address: String
    let clientName: String?
    let clientEmail: String?
    let clientPhone: String?
    let budget: Double?
    let status: APIProjectStatus
    let startDate: String
}

struct UpdateProjectAPIRequest: Codable {
    let name: String?
    let description: String?
    let status: APIProjectStatus?
}

struct APIProjectResponse: Codable {
    let data: APIProject
}

struct APIProjectsListResponse: Codable {
    let data: [APIProject]
    let pagination: PaginationInfo?
}

struct PaginationInfo: Codable {
    let page: Int
    let limit: Int
    let total: Int
    let totalPages: Int
}

struct EmptyResponse: Codable {}

// Extend APIProject to match backend response
extension APIProject {
    init(from project: Project) {
        self.id = project.id.uuidString
        self.name = project.name
        self.description = project.descriptionText.isEmpty ? nil : project.descriptionText
        self.industry = project.industry
        self.address = project.address.isEmpty ? nil : project.address
        self.clientName = project.clientName.isEmpty ? nil : project.clientName
        self.clientEmail = project.clientEmail.isEmpty ? nil : project.clientEmail
        self.clientPhone = project.clientPhone.isEmpty ? nil : project.clientPhone
        self.status = APIProjectStatus(rawValue: project.status.rawValue.lowercased()) ?? .active
        self.createdAt = project.createdDate
        self.updatedAt = project.createdDate
        self.createdBy = "local"
        self.photoCount = project.photos.count
        self.checklistCount = project.checklists.count
        self.completionPercentage = project.progressPercentage
    }
}
