//
//  ChecklistDetailView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI
import AVFoundation

struct ChecklistDetailView: View {
    @Bindable var checklist: Checklist
    @State private var showingVoiceInput = false
    @State private var showingAddTask = false
    @State private var expandedTasks: Set<UUID> = []

    var incompleteTasks: [ChecklistItem] {
        checklist.items.filter { !$0.isCompleted }
    }

    var completedTasks: [ChecklistItem] {
        checklist.items.filter { $0.isCompleted }
    }

    private func deleteItem(_ item: ChecklistItem) {
        // Remove from expanded tasks set if it was expanded
        expandedTasks.remove(item.id)

        // Remove the item from the checklist
        if let index = checklist.items.firstIndex(where: { $0.id == item.id }) {
            checklist.items.remove(at: index)
        }

        // Update progress after deletion
        checklist.updateProgress()
    }

    var body: some View {
        VStack(spacing: 0) {
            // Progress header
            VStack(spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(checklist.completedItems) of \(checklist.totalItems) completed")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        // TODO: Add due date display when dueDate property is added to Checklist
                        // TODO: Add due date display when dueDate property is added to Checklist
                        // TODO: Add due date display when dueDate property is added to Checklist
                        // TODO: Add due date display when dueDate property is added to Checklist
                        // TODO: Add due date display when dueDate property is added to Checklist
                        // TODO: Add due date display when dueDate property is added to Checklist
                        // TODO: Add due date display when dueDate property is added to Checklist
                        // TODO: Add due date display when dueDate property is added to Checklist
                    }

                    Spacer()

                    CircularProgressView(progress: checklist.progressPercentage / 100, color: .blue)
                }

                ProgressView(value: checklist.progressPercentage, total: 100)
                    .tint(.blue)
            }
            .padding()
            .background(Color.blue.opacity(0.1))

            // Tasks list
            List {
                if !incompleteTasks.isEmpty {
                    Section("To Do") {
                        ForEach(incompleteTasks) { task in
                            ChecklistItemRow(
                                item: task,
                                isExpanded: expandedTasks.contains(task.id),
                                onToggle: {
                                    withAnimation {
                                        task.isCompleted.toggle()
                                        if task.isCompleted {
                                            task.completedAt = Date()
                                        } else {
                                            task.completedAt = nil
                                        }
                                        checklist.updateProgress()
                                    }
                                },
                                onExpand: {
                                    if expandedTasks.contains(task.id) {
                                        expandedTasks.remove(task.id)
                                    } else {
                                        expandedTasks.insert(task.id)
                                    }
                                }
                            )
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    withAnimation {
                                        deleteItem(task)
                                    }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }

                if !completedTasks.isEmpty {
                    Section("Completed") {
                        ForEach(completedTasks) { task in
                            ChecklistItemRow(
                                item: task,
                                isExpanded: expandedTasks.contains(task.id),
                                onToggle: {
                                    withAnimation {
                                        task.isCompleted.toggle()
                                        if task.isCompleted {
                                            task.completedAt = Date()
                                        } else {
                                            task.completedAt = nil
                                        }
                                        checklist.updateProgress()
                                    }
                                },
                                onExpand: {
                                    if expandedTasks.contains(task.id) {
                                        expandedTasks.remove(task.id)
                                    } else {
                                        expandedTasks.insert(task.id)
                                    }
                                }
                            )
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    withAnimation {
                                        deleteItem(task)
                                    }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)

            // Bottom action bar
            HStack(spacing: 16) {
                // Voice input button
                Button {
                    showingVoiceInput = true
                } label: {
                    HStack {
                        Image(systemName: "mic.fill")
                        Text("Voice Input")
                            .fontWeight(.medium)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }

                // Add task button
                Button {
                    showingAddTask = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundColor(.blue)
                        .frame(width: 50, height: 50)
                        .background(Color.blue.opacity(0.1))
                        .clipShape(Circle())
                }
            }
            .padding()
            .background(Color(.systemBackground))
            .shadow(radius: 2)
        }
        .navigationTitle(checklist.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingVoiceInput) {
            VoiceInputView(checklist: checklist)
        }
        .sheet(isPresented: $showingAddTask) {
            AddTaskView(checklist: checklist)
        }
    }
}

struct ChecklistItemRow: View {
    @Bindable var item: ChecklistItem
    let isExpanded: Bool
    let onToggle: () -> Void
    let onExpand: () -> Void

    @State private var showingPhotoAttachment = false
    @State private var showingVideoAttachment = false
    @State private var showingVoiceAttachment = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Main row - this stays fixed
            HStack(spacing: 12) {
                // Checkbox
                Button(action: onToggle) {
                    Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundColor(item.isCompleted ? .green : .gray)
                }
                .buttonStyle(.plain)

                // Content
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title)
                        .font(.body)
                        .strikethrough(item.isCompleted)
                        .foregroundColor(item.isCompleted ? .secondary : .primary)

                    // Badges
                    HStack(spacing: 8) {
                        // Priority badge
                        if item.priority != .medium {
                            HStack(spacing: 4) {
                                Image(systemName: item.priority.icon)
                                    .font(.caption2)
                                Text(item.priority.rawValue)
                                    .font(.caption2)
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color(item.priority.color).opacity(0.2))
                            .foregroundColor(Color(item.priority.color))
                            .cornerRadius(4)
                        }

                        // Photos
                        if !item.photoIds.isEmpty {
                            HStack(spacing: 2) {
                                Image(systemName: "photo")
                                    .font(.caption2)
                                Text("\(item.photoIds.count)")
                                    .font(.caption2)
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.2))
                            .foregroundColor(.blue)
                            .cornerRadius(4)
                        }

                        // Videos
                        if !item.videoIds.isEmpty {
                            HStack(spacing: 2) {
                                Image(systemName: "video")
                                    .font(.caption2)
                                Text("\(item.videoIds.count)")
                                    .font(.caption2)
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.2))
                            .foregroundColor(.orange)
                            .cornerRadius(4)
                        }

                        // Voice notes
                        if !item.voiceNoteURLs.isEmpty {
                            HStack(spacing: 2) {
                                Image(systemName: "mic")
                                    .font(.caption2)
                                Text("\(item.voiceNoteURLs.count)")
                                    .font(.caption2)
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.purple.opacity(0.2))
                            .foregroundColor(.purple)
                            .cornerRadius(4)
                        }

                        // Old attachments (MediaAttachment objects)
                        if !item.attachments.isEmpty {
                            HStack(spacing: 2) {
                                Image(systemName: "paperclip")
                                    .font(.caption2)
                                Text("\(item.attachments.count)")
                                    .font(.caption2)
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.gray.opacity(0.2))
                            .foregroundColor(.gray)
                            .cornerRadius(4)
                        }
                    }

                    if let completedAt = item.completedAt {
                        Text("Completed \(completedAt, style: .relative)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                // Expand button
                Button(action: onExpand) {
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isExpanded)
                }
                .buttonStyle(.plain)
            }
            .padding(.vertical, 4)

            // Expanded content - only this animates
            if isExpanded {
                VStack(alignment: .leading, spacing: 12) {
                    Divider()
                        .padding(.top, 8)

                    // Description
                    if let description = item.itemDescription, !description.isEmpty {
                        Text(description)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    // Dependencies
                    if !item.dependencyIds.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("Depends on \(item.dependencyIds.count) task(s)", systemImage: "link")
                                .font(.caption)
                                .foregroundColor(.orange)
                        }
                    }

                    // TODO: Add assignedTo support to ChecklistItem model
                    // Assigned to
                    // if let assignedTo = item.assignedTo {
                    //     Label(assignedTo, systemImage: "person.fill")
                    //         .font(.caption)
                    //         .foregroundColor(.blue)
                    // }

                    // Quick actions
                    HStack(spacing: 12) {
                        Button {
                            showingPhotoAttachment = true
                        } label: {
                            Image(systemName: "camera")
                                .font(.caption)
                        }
                        .buttonStyle(.bordered)

                        Button {
                            showingVideoAttachment = true
                        } label: {
                            Image(systemName: "video")
                                .font(.caption)
                        }
                        .buttonStyle(.bordered)

                        Button {
                            showingVoiceAttachment = true
                        } label: {
                            Image(systemName: "mic")
                                .font(.caption)
                        }
                        .buttonStyle(.bordered)
                    }

                    // Voice notes preview
                    if !item.voiceNoteURLs.isEmpty {
                        // TODO: Implement voice notes when VoiceNote model is defined
                        /*
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Voice Notes")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.secondary)

                            ForEach(item.voiceNotes) { note in
                                VoiceNoteRow(note: note)
                            }
                        }
                        */
                    }
                }
                .padding(.leading, 36)
                .padding(.bottom, 8)
                .transition(.asymmetric(
                    insertion: .opacity.combined(with: .move(edge: .top)),
                    removal: .opacity.combined(with: .move(edge: .top))
                ))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.75), value: isExpanded)
        .sheet(isPresented: $showingPhotoAttachment) {
            // Pass the checklist's projectId, checklist ID, and checklist item ID to the camera
            if let projectId = item.getProjectId() {
                CameraView(
                    projectId: projectId,
                    checklistId: item.getChecklistId(),
                    checklistItemId: item.getChecklistItemId()
                )
            } else {
                CameraView()
            }
        }
        .sheet(isPresented: $showingVideoAttachment) {
            VideoRecorderView(
                projectId: item.getProjectId(),
                checklistId: item.getChecklistId(),
                checklistItemId: item.getChecklistItemId()
            )
        }
        .sheet(isPresented: $showingVoiceAttachment) {
            VoiceRecorderView(checklistItemId: item.getChecklistItemId())
        }
    }
}

// TODO: Define VoiceNote model
/*
struct VoiceNoteRow: View {
    let note: VoiceNote
    @State private var isPlaying = false

    var body: some View {
        HStack {
            Button {
                isPlaying.toggle()
            } label: {
                Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.title3)
                    .foregroundColor(.blue)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                if let transcription = note.transcription {
                    Text(transcription)
                        .font(.caption)
                        .lineLimit(2)
                } else {
                    Text("Voice note")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Text(formatDuration(note.duration))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding(8)
        .background(Color.purple.opacity(0.1))
        .cornerRadius(8)
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
*/

struct AddTaskView: View {
    @Bindable var checklist: Checklist
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var description = ""

    init(checklist: Checklist) {
        self._checklist = Bindable(checklist)
        self._priority = State(initialValue: .medium)
    }

    @State private var priority: TaskPriority

    var body: some View {
        NavigationStack {
            Form {
                Section("Task Details") {
                    TextField("Title", text: $title)
                    TextField("Description", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("Priority") {
                    Picker("Priority", selection: $priority) {
                        ForEach(TaskPriority.allCases, id: \.self) { priority in
                            Label(priority.rawValue, systemImage: priority.icon)
                                .tag(priority)
                        }
                    }
                    .pickerStyle(.segmented)
                }
            }
            .navigationTitle("New Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let nextOrder = (checklist.items.map { $0.order }.max() ?? 0) + 1
                        let item = ChecklistItem(
                            title: title,
                            description: description.isEmpty ? nil : description,
                            order: nextOrder,
                            priority: priority
                        )
                        checklist.items.append(item)
                        checklist.updateProgress()
                        dismiss()
                    }
                    .disabled(title.isEmpty)
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        ChecklistDetailView(checklist: Checklist(
            projectId: "preview_project",
            title: "Roof Inspection",
            description: "Complete roof inspection checklist",
            industry: .roofing,
            createdBy: "preview_user"
        ))
    }
}
