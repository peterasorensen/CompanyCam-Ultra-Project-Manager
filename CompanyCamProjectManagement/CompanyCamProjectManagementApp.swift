//
//  CompanyCamProjectManagementApp.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI
import SwiftData

@main
struct CompanyCamProjectManagementApp: App {
    @StateObject private var coordinator: AppCoordinator
    @StateObject private var authService = AuthenticationService.shared

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Project.self,
            Photo.self,
            Checklist.self,
            ChecklistItem.self,
            ChecklistTemplate.self,
            TemplateItem.self,
            MediaAttachment.self,
            DetectedObject.self,
            BoundingBox.self,
            PhotoAnnotation.self,
            CGPointData.self
        ])
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true,
            cloudKitDatabase: .none
        )

        do {
            let container = try ModelContainer(for: schema, configurations: [modelConfiguration])
            print("✅ ModelContainer created successfully")
            return container
        } catch {
            print("❌ ModelContainer creation failed: \(error)")
            print("Error details: \(error.localizedDescription)")

            // Try to provide more helpful error information
            if let nsError = error as NSError? {
                print("Error domain: \(nsError.domain)")
                print("Error code: \(nsError.code)")
                print("Error userInfo: \(nsError.userInfo)")
            }

            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    init() {
        let container = {
            let schema = Schema([
                Project.self,
                Photo.self,
                Checklist.self,
                ChecklistItem.self,
                ChecklistTemplate.self,
                TemplateItem.self,
                MediaAttachment.self,
                DetectedObject.self,
                BoundingBox.self,
                PhotoAnnotation.self,
                CGPointData.self
            ])
            let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

            do {
                return try ModelContainer(for: schema, configurations: [modelConfiguration])
            } catch {
                fatalError("Could not create ModelContainer: \(error)")
            }
        }()

        let context = ModelContext(container)
        _coordinator = StateObject(wrappedValue: AppCoordinator(modelContext: context))
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if authService.isAuthenticated {
                    MainTabView()
                        .environmentObject(coordinator)
                } else {
                    AuthView()
                }
            }
        }
        .modelContainer(sharedModelContainer)
    }
}

struct MainView: View {
    @EnvironmentObject var coordinator: AppCoordinator
    @State private var selectedProjectId: String?
    @State private var showingCreateProject = false

    var body: some View {
        Group {
            if let projectId = selectedProjectId {
                ChecklistListView(
                    viewModel: coordinator.checklistViewModel,
                    projectId: projectId
                )
            } else {
                welcomeView
            }
        }
        .task {
            // Create a sample project for demo
            selectedProjectId = await coordinator.createSampleProject()
        }
    }

    private var welcomeView: some View {
        VStack(spacing: 30) {
            Image(systemName: "checklist.checked")
                .font(.system(size: 80))
                .foregroundColor(.blue)

            VStack(spacing: 10) {
                Text("Welcome to CompanyCam")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Text("Talk, Photo & Video for Checklists")
                    .font(.title3)
                    .foregroundColor(.secondary)
            }

            VStack(alignment: .leading, spacing: 15) {
                FeatureRow(
                    icon: "mic.fill",
                    title: "Voice Commands",
                    description: "Update tasks using natural language"
                )

                FeatureRow(
                    icon: "camera.fill",
                    title: "Photo Analysis",
                    description: "Auto-detect completed tasks from photos"
                )

                FeatureRow(
                    icon: "video.fill",
                    title: "Video Processing",
                    description: "Track progress through video frames"
                )

                FeatureRow(
                    icon: "arrow.triangle.2.circlepath",
                    title: "Real-time Sync",
                    description: "Changes sync instantly across devices"
                )
            }
            .padding()

            Button("Get Started") {
                Task {
                    selectedProjectId = await coordinator.createSampleProject()
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding()
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(spacing: 15) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.blue)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
}
