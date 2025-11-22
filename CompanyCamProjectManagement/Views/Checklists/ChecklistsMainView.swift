//
//  ChecklistsMainView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI
import SwiftData

struct ChecklistsMainView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var projects: [Project]
    @State private var selectedFilter: ChecklistFilter = .all
    @State private var searchText = ""
    @State private var showingCreateChecklist = false
    @State private var showingDeleteAlert = false

    var allChecklists: [Checklist] {
        projects.flatMap { $0.checklists }
    }

    var filteredChecklists: [Checklist] {
        var filtered = allChecklists

        // Apply filter
        switch selectedFilter {
        case .all:
            break
        case .active:
            filtered = filtered.filter { $0.progressPercentage < 100 }
        case .completed:
            filtered = filtered.filter { $0.progressPercentage == 100 }
        case .overdue:
            // TODO: Implement overdue logic when due dates are added to Checklist model
            filtered = filtered.filter { $0.progressPercentage < 50 }
        }

        // Apply search
        if !searchText.isEmpty {
            filtered = filtered.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                ($0.checklistDescription?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }

        return filtered.sorted { (lhs: Checklist, rhs: Checklist) in
            lhs.createdAt > rhs.createdAt
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Filter picker
                Picker("Filter", selection: $selectedFilter) {
                    ForEach(ChecklistFilter.allCases, id: \.self) { filter in
                        Text(filter.rawValue).tag(filter)
                    }
                }
                .pickerStyle(.segmented)
                .padding()

                // Checklists list
                if filteredChecklists.isEmpty {
                    ContentUnavailableView {
                        Label("No Checklists", systemImage: "checklist")
                    } description: {
                        Text(emptyStateMessage)
                    } actions: {
                        if selectedFilter == .all {
                            Button("Create Checklist") {
                                showingCreateChecklist = true
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                } else {
                    List {
                        ForEach(filteredChecklists) { checklist in
                            NavigationLink(destination: ChecklistDetailView(checklist: checklist)) {
                                ChecklistListRow(checklist: checklist)
                            }
                        }
                        .onDelete(perform: deleteChecklists)
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Checklists")
            .searchable(text: $searchText, prompt: "Search checklists")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingCreateChecklist = true
                    } label: {
                        Label("New Checklist", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingCreateChecklist) {
                if let project = projects.first {
                    CreateChecklistView(project: project)
                } else {
                    Text("No project available")
                }
            }
            .alert("Cannot Delete Default Checklist", isPresented: $showingDeleteAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("The default checklist cannot be deleted. You can create additional checklists and delete those instead.")
            }
        }
    }

    private func deleteChecklists(at offsets: IndexSet) {
        var hasDefaultChecklist = false

        for index in offsets {
            let checklist = filteredChecklists[index]

            // Prevent deletion of default checklists
            if checklist.isDefault {
                hasDefaultChecklist = true
                continue
            }

            // Delete from backend asynchronously
            Task {
                do {
                    try await APIClient.shared.request(
                        .deleteChecklist(id: checklist.id.uuidString),
                        method: .delete,
                        body: nil as String?
                    ) as EmptyResponse
                } catch {
                    print("Failed to delete checklist from backend: \(error)")
                }
            }

            // Delete from local storage immediately
            modelContext.delete(checklist)
        }

        // Show alert if user tried to delete a default checklist
        if hasDefaultChecklist {
            showingDeleteAlert = true
        }

        do {
            try modelContext.save()
        } catch {
            print("Failed to save after deleting checklist: \(error)")
        }
    }

    private var emptyStateMessage: String {
        switch selectedFilter {
        case .all:
            return "Create your first checklist to get started"
        case .active:
            return "No active checklists found"
        case .completed:
            return "No completed checklists yet"
        case .overdue:
            return "No overdue checklists"
        }
    }
}

enum ChecklistFilter: String, CaseIterable {
    case all = "All"
    case active = "Active"
    case completed = "Completed"
    case overdue = "Overdue"
}

struct ChecklistListRow: View {
    let checklist: Checklist

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(checklist.title)
                        .font(.headline)

                    if let description = checklist.checklistDescription, !description.isEmpty {
                        Text(description)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                    }
                }

                Spacer()

                // Progress circle
                ZStack {
                    Circle()
                        .stroke(Color.gray.opacity(0.2), lineWidth: 4)

                    Circle()
                        .trim(from: 0, to: checklist.progressPercentage / 100)
                        .stroke(progressColor, lineWidth: 4)
                        .rotationEffect(.degrees(-90))

                    Text("\(Int(checklist.progressPercentage))%")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(progressColor)
                }
                .frame(width: 50, height: 50)
            }

            // Task count
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                Text("\(checklist.completedItems) of \(checklist.items.count) tasks")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                // TODO: Add due date support to Checklist model
                // if let dueDate = checklist.dueDate {
                //     HStack(spacing: 4) {
                //         Image(systemName: isOverdue(dueDate) ? "exclamationmark.triangle.fill" : "calendar")
                //             .foregroundColor(isOverdue(dueDate) ? .red : .secondary)
                //         Text(dueDate, style: .date)
                //             .foregroundColor(isOverdue(dueDate) ? .red : .secondary)
                //     }
                //     .font(.caption)
                // }
            }
        }
        .padding(.vertical, 4)
    }

    private var progressColor: Color {
        if checklist.progressPercentage == 100 {
            return .green
        } else if checklist.progressPercentage > 50 {
            return .blue
        } else {
            return .orange
        }
    }

    private func isOverdue(_ date: Date) -> Bool {
        date < Date()
    }
}

#Preview {
    ChecklistsMainView()
        .modelContainer(for: Project.self, inMemory: true)
}
