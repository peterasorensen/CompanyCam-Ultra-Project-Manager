//
//  ProjectsListView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI
import SwiftData

struct ProjectsListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var projects: [Project]
    @State private var searchText = ""
    @State private var selectedIndustry: String = "All"
    @State private var selectedStatus: ProjectStatus?
    @State private var showingCreateProject = false
    @State private var sortOrder: SortOrder = .dateDescending
    @State private var isLoadingFromAPI = false
    @State private var apiLoadError: String?

    var filteredProjects: [Project] {
        let searchFiltered = searchText.isEmpty ? projects : projects.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.clientName.localizedCaseInsensitiveContains(searchText) ||
            $0.address.localizedCaseInsensitiveContains(searchText)
        }

        let industryFiltered = selectedIndustry == "All" ? searchFiltered : searchFiltered.filter { $0.industry == selectedIndustry }

        let statusFiltered = selectedStatus == nil ? industryFiltered : industryFiltered.filter { $0.status == selectedStatus }

        // Sort
        var sorted = statusFiltered
        switch sortOrder {
        case .dateDescending:
            sorted.sort { $0.createdDate > $1.createdDate }
        case .dateAscending:
            sorted.sort { $0.createdDate < $1.createdDate }
        case .nameAscending:
            sorted.sort { $0.name < $1.name }
        case .nameDescending:
            sorted.sort { $0.name > $1.name }
        }

        return sorted
    }

    private var filterControls: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                // Industry filter
                Menu {
                    Button("All Industries") {
                        selectedIndustry = "All"
                    }
                    Divider()
                    ForEach(Industry.allCases, id: \.rawValue) { industry in
                        Button(industry.rawValue) {
                            selectedIndustry = industry.rawValue
                        }
                    }
                } label: {
                    HStack {
                        Image(systemName: "building.2.fill")
                        Text(selectedIndustry)
                        Image(systemName: "chevron.down")
                            .font(.caption)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.blue.opacity(0.1))
                    .foregroundColor(.blue)
                    .cornerRadius(8)
                }

                // Status filter
                Menu {
                    Button("All Status") {
                        selectedStatus = nil
                    }
                    Divider()
                    ForEach(ProjectStatus.allCases, id: \.self) { status in
                        Button(status.rawValue) {
                            selectedStatus = status
                        }
                    }
                } label: {
                    HStack {
                        Image(systemName: "circle.fill")
                        Text(selectedStatus?.rawValue ?? "All Status")
                        Image(systemName: "chevron.down")
                            .font(.caption)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.orange.opacity(0.1))
                    .foregroundColor(.orange)
                    .cornerRadius(8)
                }

                // Sort order
                Menu {
                    Button("Date (Newest)") {
                        sortOrder = .dateDescending
                    }
                    Button("Date (Oldest)") {
                        sortOrder = .dateAscending
                    }
                    Button("Name (A-Z)") {
                        sortOrder = .nameAscending
                    }
                    Button("Name (Z-A)") {
                        sortOrder = .nameDescending
                    }
                } label: {
                    HStack {
                        Image(systemName: "arrow.up.arrow.down")
                        Text("Sort")
                        Image(systemName: "chevron.down")
                            .font(.caption)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.gray.opacity(0.1))
                    .foregroundColor(.primary)
                    .cornerRadius(8)
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 8)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Filter controls
                filterControls

                // Loading indicator
                if isLoadingFromAPI {
                    ProgressView("Loading projects...")
                        .padding()
                }

                // Projects list
                if filteredProjects.isEmpty && !isLoadingFromAPI {
                    ContentUnavailableView {
                        Label("No Projects", systemImage: "folder.fill.badge.questionmark")
                    } description: {
                        Text("Create your first project to get started")
                    } actions: {
                        Button("Create Project") {
                            showingCreateProject = true
                        }
                        .buttonStyle(.borderedProminent)
                    }
                } else {
                    List {
                        ForEach(filteredProjects) { project in
                            NavigationLink(destination: ProjectDetailView(project: project)) {
                                ProjectRowView(project: project)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    deleteProject(project)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }

                                Button {
                                    archiveProject(project)
                                } label: {
                                    Label("Archive", systemImage: "archivebox")
                                }
                                .tint(.orange)
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Projects")
            .searchable(text: $searchText, prompt: "Search projects")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingCreateProject = true
                    } label: {
                        Label("New Project", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingCreateProject) {
                CreateProjectView()
            }
            .task {
                await loadProjectsFromAPI()
            }
            .refreshable {
                await loadProjectsFromAPI()
            }
        }
    }

    private func loadProjectsFromAPI() async {
        guard !isLoadingFromAPI else { return }

        // Only load if user is authenticated
        guard AuthenticationService.shared.isAuthenticated else {
            print("Skipping API load - user not authenticated")
            return
        }

        isLoadingFromAPI = true
        apiLoadError = nil

        do {
            let apiProjects = try await ProjectService.shared.listProjects()

            // Sync API projects with local SwiftData
            await MainActor.run {
                print("Loaded \(apiProjects.count) projects from API, syncing to local storage...")

                // Get existing local projects by ID
                let existingProjectIds = Set(projects.map { $0.id })

                // Add or update projects from API
                for apiProject in apiProjects {
                    // Check if project already exists locally
                    if let existingProject = projects.first(where: { $0.id == apiProject.id }) {
                        // Update existing project
                        existingProject.name = apiProject.name
                        existingProject.projectDescription = apiProject.description ?? ""
                        existingProject.industry = apiProject.industry
                        existingProject.address = apiProject.address ?? ""
                        existingProject.clientName = apiProject.clientName ?? ""
                        existingProject.clientEmail = apiProject.clientEmail ?? ""
                        existingProject.clientPhone = apiProject.clientPhone ?? ""
                        existingProject.status = ProjectStatus(rawValue: apiProject.status.rawValue) ?? .active
                        existingProject.lastModified = apiProject.updatedAt
                    } else {
                        // Create new project from API data
                        let newProject = Project(
                            id: apiProject.id,
                            name: apiProject.name,
                            industry: apiProject.industry,
                            address: apiProject.address ?? "",
                            clientName: apiProject.clientName ?? "",
                            clientEmail: apiProject.clientEmail ?? "",
                            clientPhone: apiProject.clientPhone ?? "",
                            projectDescription: apiProject.description ?? "",
                            status: ProjectStatus(rawValue: apiProject.status.rawValue) ?? .active
                        )
                        newProject.createdDate = apiProject.createdAt
                        newProject.lastModified = apiProject.updatedAt
                        modelContext.insert(newProject)
                    }
                }

                print("✅ Synced \(apiProjects.count) projects to local storage")
                isLoadingFromAPI = false
            }
        } catch {
            await MainActor.run {
                print("Error loading projects from API: \(error)")
                apiLoadError = error.localizedDescription
                isLoadingFromAPI = false
                // Continue showing local projects if API fails
            }
        }
    }

    private func deleteProject(_ project: Project) {
        withAnimation {
            modelContext.delete(project)
        }
    }

    private func archiveProject(_ project: Project) {
        withAnimation {
            project.status = .archived
        }
    }

    enum SortOrder {
        case dateDescending, dateAscending, nameAscending, nameDescending
    }
}

struct ProjectRowView: View {
    let project: Project

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                // Industry icon
                if let industry = IndustryModel.allIndustries.first(where: { $0.name == project.industry }) {
                    Image(systemName: industry.icon)
                        .foregroundColor(Color(industry.color))
                        .font(.title3)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(project.name)
                        .font(.headline)

                    if !project.clientName.isEmpty {
                        Text(project.clientName)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                // Status badge
                HStack(spacing: 4) {
                    Image(systemName: project.status.icon)
                        .font(.caption)
                    Text(project.status.rawValue)
                        .font(.caption)
                        .fontWeight(.medium)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color(project.status.color).opacity(0.2))
                .foregroundColor(Color(project.status.color))
                .cornerRadius(8)
            }

            // Progress bar
            if project.progressPercentage > 0 {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Progress")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("\(Int(project.progressPercentage))%")
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    ProgressView(value: project.progressPercentage, total: 100)
                        .tint(.blue)
                }
            }

            // Stats
            HStack(spacing: 16) {
                Label("\(project.photos.count)", systemImage: "photo")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Label("\(project.checklists.count)", systemImage: "checklist")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Text(project.createdDate, style: .date)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Project: \(project.name), Status: \(project.status.rawValue), Progress: \(Int(project.progressPercentage))%")
    }
}

#Preview {
    ProjectsListView()
        .modelContainer(for: Project.self, inMemory: true)
}
