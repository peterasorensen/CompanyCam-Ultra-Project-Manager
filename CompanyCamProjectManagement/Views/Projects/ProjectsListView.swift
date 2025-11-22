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
        guard !isLoadingFromAPI else {
            print("⏳ Already loading from API, skipping...")
            return
        }

        // Only load if user is authenticated
        guard AuthenticationService.shared.isAuthenticated else {
            print("⚠️ Skipping API load - user not authenticated")
            return
        }

        print("📡 Starting to load projects from API...")
        isLoadingFromAPI = true
        apiLoadError = nil

        do {
            let apiProjects = try await ProjectService.shared.listProjects()
            print("✅ API returned \(apiProjects.count) projects")

            // Sync API projects with local SwiftData
            print("💾 Syncing \(apiProjects.count) projects to local SwiftData storage...")
            print("📊 Current local projects count: \(projects.count)")

            // Get existing local projects by ID
            let existingProjectIds = Set(projects.map { $0.id })

            // Add or update projects from API
            for apiProject in apiProjects {
                print("  Processing project: \(apiProject.name) (ID: \(apiProject.id))")
                // Check if project already exists locally
                if let existingProject = projects.first(where: { $0.id == UUID(uuidString: apiProject.id) }) {
                    // Update existing project
                    existingProject.name = apiProject.name
                    existingProject.descriptionText = apiProject.description ?? ""
                    existingProject.industry = apiProject.industry
                    existingProject.address = apiProject.address ?? ""
                    existingProject.clientName = apiProject.clientName ?? ""
                    existingProject.clientEmail = apiProject.clientEmail ?? ""
                    existingProject.clientPhone = apiProject.clientPhone ?? ""
                    existingProject.status = ProjectStatus(rawValue: apiProject.status.rawValue) ?? .active
                } else {
                    // Create new project from API data
                    let newProject = Project(
                        id: UUID(uuidString: apiProject.id) ?? UUID(),
                        name: apiProject.name,
                        descriptionText: apiProject.description ?? "",
                        industry: apiProject.industry,
                        address: apiProject.address ?? "",
                        createdDate: apiProject.createdAt,
                        status: ProjectStatus(rawValue: apiProject.status.rawValue) ?? .active,
                        clientName: apiProject.clientName ?? "",
                        clientPhone: apiProject.clientPhone ?? "",
                        clientEmail: apiProject.clientEmail ?? ""
                    )
                    modelContext.insert(newProject)
                }
            }

            // Save the changes to persist them
            do {
                try modelContext.save()
                print("✅ Successfully saved to SwiftData")

                // Force fetch to verify
                let descriptor = FetchDescriptor<Project>()
                let fetchedProjects = try? modelContext.fetch(descriptor)
                print("📊 Verified SwiftData has \(fetchedProjects?.count ?? 0) projects after save")
                print("📊 @Query reports \(projects.count) projects")
            } catch {
                print("❌ Failed to save to SwiftData: \(error)")
            }

            print("✅ Sync complete - \(apiProjects.count) projects processed")

            // Fetch photos for each project
            print("📸 Fetching photos for all projects...")
            for apiProject in apiProjects {
                guard let projectUUID = UUID(uuidString: apiProject.id) else {
                    print("⚠️ Invalid project ID: \(apiProject.id)")
                    continue
                }

                // Find the local project
                guard let localProject = projects.first(where: { $0.id == projectUUID }) else {
                    print("⚠️ Could not find local project for ID: \(apiProject.id)")
                    continue
                }

                do {
                    let photos = try await PhotoService.shared.fetchPhotos(
                        projectId: apiProject.id,
                        context: modelContext,
                        project: localProject
                    )
                    print("✅ Fetched \(photos.count) photos for project \(apiProject.name)")
                } catch {
                    print("⚠️ Failed to fetch photos for project \(apiProject.name): \(error)")
                    // Continue with other projects even if one fails
                }
            }

            isLoadingFromAPI = false
        } catch {
            await MainActor.run {
                print("❌ Error loading projects from API: \(error)")
                print("❌ Error details: \(error.localizedDescription)")
                if let urlError = error as? URLError {
                    print("❌ URL Error code: \(urlError.code)")
                }
                apiLoadError = error.localizedDescription
                isLoadingFromAPI = false
                // Continue showing local projects if API fails
            }
        }
    }

    private func deleteProject(_ project: Project) {
        // Delete from BOTH backend AND local storage - always delete locally even if backend fails
        Task {
            print("🗑️ Attempting to delete project: \(project.id.uuidString)")
            print("🗑️ Project ID: \(project.id)")
            print("🗑️ Project ID as string: \(project.id.uuidString)")

            // Try to delete from backend API
            do {
                try await ProjectService.shared.deleteProject(id: project.id.uuidString)
                print("✅ Backend delete successful")
            } catch {
                print("⚠️ Backend delete failed (might not exist in backend): \(error)")
                print("⚠️ Error type: \(type(of: error))")
                print("⚠️ Will still delete from local storage...")
            }

            // ALWAYS delete from local SwiftData, regardless of backend result
            await MainActor.run {
                withAnimation {
                    modelContext.delete(project)

                    // Force save to ensure deletion is persisted
                    do {
                        try modelContext.save()
                        print("✅ Local deletion saved successfully")
                    } catch {
                        print("❌ Failed to save local deletion: \(error)")
                    }
                }
            }

            print("✅ Project deleted from local storage (backend delete may have failed)")
        }
    }

    private func archiveProject(_ project: Project) {
        // Update backend first, then update locally if successful
        Task {
            do {
                // Call backend API to update project status to archived
                _ = try await ProjectService.shared.updateProject(
                    id: project.id.uuidString,
                    name: nil,
                    description: nil,
                    status: .archived
                )

                // If backend update succeeds, update local SwiftData
                await MainActor.run {
                    withAnimation {
                        project.status = .archived
                    }
                }

                print("✅ Project archived successfully in backend and local storage")
            } catch {
                print("❌ Failed to archive project in backend: \(error)")
                // Optionally show an error alert to the user
                await MainActor.run {
                    apiLoadError = "Failed to archive project: \(error.localizedDescription)"
                }
            }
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
