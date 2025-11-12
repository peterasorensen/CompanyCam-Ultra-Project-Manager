//
//  AppCoordinator.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import Foundation
import SwiftData

@MainActor
class AppCoordinator: ObservableObject {
    // Services
    let syncService: SyncService
    let nlpService: NLPService
    let voiceService: VoiceProcessingService
    let photoVideoService: PhotoVideoAnalysisService
    let checklistService: ChecklistService

    // ViewModels
    @Published var checklistViewModel: ChecklistViewModel

    // Model context
    let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext

        // Initialize services
        self.syncService = SyncService(
            baseURL: AppConfiguration.backendBaseURL
        )

        self.nlpService = NLPService(
            apiKey: AppConfiguration.openAIAPIKey
        )

        self.voiceService = VoiceProcessingService(
            nlpService: nlpService
        )

        self.photoVideoService = PhotoVideoAnalysisService(
            openAIAPIKey: AppConfiguration.openAIAPIKey,
            replicateAPIKey: AppConfiguration.replicateAPIKey
        )

        self.checklistService = ChecklistService(
            modelContext: modelContext,
            syncService: syncService
        )

        // Initialize ViewModels
        self.checklistViewModel = ChecklistViewModel(
            checklistService: checklistService,
            voiceService: voiceService,
            photoVideoService: photoVideoService
        )

        // Setup real-time sync if enabled
        // Note: WebSocket endpoint not configured yet, will enable later
        // if AppConfiguration.enableRealTimeSync {
        //     syncService.connectWebSocket()
        // }

        // Validate configuration
        validateConfiguration()

        // Initialize default templates
        Task {
            await initializeDefaultTemplates()
        }
    }

    deinit {
        syncService.disconnectWebSocket()
    }

    private func validateConfiguration() {
        let errors = AppConfiguration.validate()
        if !errors.isEmpty {
            print("Configuration warnings:")
            for error in errors {
                print("- \(error)")
            }
        }
    }

    @MainActor
    private func initializeDefaultTemplates() async {
        // Check if templates already exist
        let descriptor = FetchDescriptor<ChecklistTemplate>(
            predicate: #Predicate { $0.isDefault == true }
        )

        do {
            let existingTemplates = try modelContext.fetch(descriptor)
            if !existingTemplates.isEmpty {
                print("Default templates already exist")
                return
            }

            // Create templates from industry definitions
            let templateDefinitions = IndustryTemplates.getAllTemplates()

            for definition in templateDefinitions {
                // Convert TemplateItemDefinition to the format expected by createTemplate
                let items = definition.items.map { itemDef in
                    (title: itemDef.title,
                     description: itemDef.description,
                     isRequired: itemDef.isRequired,
                     estimatedDuration: itemDef.estimatedDuration,
                     keywords: itemDef.keywords)
                }

                _ = try await checklistService.createTemplate(
                    name: definition.name,
                    description: definition.description,
                    industry: definition.industry,
                    category: definition.category,
                    createdBy: "system",
                    items: items
                )
            }
            print("Initialized \(templateDefinitions.count) default templates")

        } catch {
            print("Error initializing templates: \(error)")
        }
    }

    // Helper methods for common operations
    func createSampleProject() async -> String {
        // Create a sample project ID (in production, this would come from the backend)
        return "project_\(UUID().uuidString)"
    }

    func setupDemoData() async {
        let projectId = await createSampleProject()

        // Create a sample checklist
        do {
            let templates = try checklistService.getTemplates(forIndustry: Industry.roofing)
            if let template = templates.first {
                _ = try await checklistService.createChecklist(
                    projectId: projectId,
                    title: "Demo Roofing Project",
                    description: "Sample checklist for demonstration",
                    industry: Industry.roofing,
                    templateId: template.id,
                    createdBy: "demo_user"
                )
            }
        } catch {
            print("Error creating demo data: \(error)")
        }
    }
}
