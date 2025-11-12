//
//  ChecklistListView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI

struct ChecklistListView: View {
    @Bindable var viewModel: ChecklistViewModel
    let projectId: String

    @State private var showingCreateSheet = false
    @State private var selectedIndustry: Industry = .generalContracting
    @State private var newChecklistTitle = ""
    @State private var newChecklistDescription = ""
    @State private var selectedTemplateId: UUID?

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isLoading && viewModel.checklists.isEmpty {
                    ProgressView("Loading checklists...")
                } else if viewModel.checklists.isEmpty {
                    emptyStateView
                } else {
                    checklistList
                }
            }
            .navigationTitle("Checklists")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingCreateSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingCreateSheet) {
                CreateChecklistSheet(
                    viewModel: viewModel,
                    projectId: projectId,
                    isPresented: $showingCreateSheet
                )
            }
            .task {
                await viewModel.loadChecklists(forProject: projectId)
            }
            .alert("Error", isPresented: .constant(viewModel.error != nil)) {
                Button("OK") {
                    viewModel.clearError()
                }
            } message: {
                if let error = viewModel.error {
                    Text(error.localizedDescription)
                }
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "checklist")
                .font(.system(size: 60))
                .foregroundColor(.gray)

            Text("No Checklists Yet")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Create your first checklist to start managing tasks")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button("Create Checklist") {
                showingCreateSheet = true
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }

    private var checklistList: some View {
        List {
            ForEach(viewModel.checklists, id: \.id) { checklist in
                NavigationLink {
                    ChecklistDetailView(
                        checklist: checklist
                    )
                } label: {
                    ChecklistRow(checklist: checklist)
                }
            }
            .onDelete { indexSet in
                for index in indexSet {
                    let checklist = viewModel.checklists[index]
                    Task {
                        await viewModel.deleteChecklist(checklist)
                    }
                }
            }
        }
    }
}

struct ChecklistRow: View {
    let checklist: Checklist

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(checklist.title)
                .font(.headline)

            HStack {
                Label(checklist.industry.displayName, systemImage: "building.2")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                ProgressView(value: checklist.progressPercentage, total: 100)
                    .frame(width: 80)

                Text("\(Int(checklist.progressPercentage))%")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack {
                Text("\(checklist.completedItems)/\(checklist.totalItems) tasks")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Text(checklist.updatedAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

struct CreateChecklistSheet: View {
    @Bindable var viewModel: ChecklistViewModel
    let projectId: String
    @Binding var isPresented: Bool

    @State private var title = ""
    @State private var description = ""
    @State private var selectedIndustry: Industry = .generalContracting
    @State private var useTemplate = false
    @State private var selectedTemplateId: UUID?
    @State private var availableTemplates: [ChecklistTemplate] = []

    var body: some View {
        NavigationStack {
            Form {
                Section("Basic Information") {
                    TextField("Checklist Title", text: $title)
                    TextField("Description (optional)", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("Industry") {
                    Picker("Industry", selection: $selectedIndustry) {
                        ForEach(Industry.allCases, id: \.self) { industry in
                            Text(industry.displayName).tag(industry)
                        }
                    }
                }

                Section("Template") {
                    Toggle("Use Template", isOn: $useTemplate)

                    if useTemplate && !availableTemplates.isEmpty {
                        Picker("Template", selection: $selectedTemplateId) {
                            Text("None").tag(nil as UUID?)
                            ForEach(availableTemplates, id: \.id) { template in
                                Text(template.name).tag(template.id as UUID?)
                            }
                        }
                    }
                }
            }
            .navigationTitle("New Checklist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        Task {
                            await createChecklist()
                        }
                    }
                    .disabled(title.isEmpty)
                }
            }
        }
    }

    private func createChecklist() async {
        await viewModel.createChecklist(
            projectId: projectId,
            title: title,
            description: description.isEmpty ? nil : description,
            industry: selectedIndustry,
            templateId: useTemplate ? selectedTemplateId : nil,
            createdBy: "current_user"
        )
        isPresented = false
    }
}
