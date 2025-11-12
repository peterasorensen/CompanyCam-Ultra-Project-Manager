//
//  ProjectDetailView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI

struct ProjectDetailView: View {
    @Bindable var project: Project
    @State private var selectedTab = 0
    @State private var showingEditSheet = false

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Header
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        if let industry = IndustryModel.allIndustries.first(where: { $0.name == project.industry }) {
                            Image(systemName: industry.icon)
                                .font(.title)
                                .foregroundColor(Color(industry.color))
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(project.name)
                                .font(.title2)
                                .fontWeight(.bold)

                            Text(project.industry)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        Menu {
                            Button {
                                showingEditSheet = true
                            } label: {
                                Label("Edit Project", systemImage: "pencil")
                            }

                            Button {
                                // Share project
                            } label: {
                                Label("Share", systemImage: "square.and.arrow.up")
                            }

                            Divider()

                            Button(role: .destructive) {
                                // Delete project
                            } label: {
                                Label("Delete Project", systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .font(.title2)
                                .foregroundColor(.blue)
                        }
                    }

                    // Client info
                    if !project.clientName.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Label(project.clientName, systemImage: "person.fill")
                                .font(.subheadline)

                            if !project.clientPhone.isEmpty {
                                Label(project.clientPhone, systemImage: "phone.fill")
                                    .font(.subheadline)
                            }

                            if !project.address.isEmpty {
                                Label(project.address, systemImage: "location.fill")
                                    .font(.subheadline)
                            }
                        }
                        .foregroundColor(.secondary)
                    }

                    // Progress
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Overall Progress")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Spacer()
                            Text("\(Int(project.progressPercentage))%")
                                .font(.subheadline)
                                .fontWeight(.bold)
                                .foregroundColor(.blue)
                        }

                        ProgressView(value: project.progressPercentage, total: 100)
                            .tint(.blue)
                    }
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(12)
                }
                .padding()

                // Stats cards
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        StatCard(
                            title: "Photos",
                            value: "\(project.photos.count)",
                            icon: "photo.fill",
                            color: .blue
                        )

                        StatCard(
                            title: "Checklists",
                            value: "\(project.checklists.count)",
                            icon: "checklist",
                            color: .green
                        )

                        StatCard(
                            title: "Days Active",
                            value: "\(Calendar.current.dateComponents([.day], from: project.createdDate, to: Date()).day ?? 0)",
                            icon: "calendar",
                            color: .orange
                        )

                        if project.estimatedValue > 0 {
                            StatCard(
                                title: "Est. Value",
                                value: "$\(Int(project.estimatedValue))",
                                icon: "dollarsign.circle.fill",
                                color: .purple
                            )
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom)

                // Tabs
                Picker("Section", selection: $selectedTab) {
                    Text("Photos").tag(0)
                    Text("Checklists").tag(1)
                    Text("Details").tag(2)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                // Tab content
                Group {
                    switch selectedTab {
                    case 0:
                        PhotoGalleryView(photos: project.photos)
                    case 1:
                        ProjectChecklistsView(project: project)
                    case 2:
                        ProjectDetailsTab(project: project)
                    default:
                        EmptyView()
                    }
                }
                .padding(.top)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingEditSheet) {
            EditProjectView(project: project)
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)

            Text(value)
                .font(.title3)
                .fontWeight(.bold)

            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(width: 100)
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(12)
    }
}

struct PhotoGalleryView: View {
    let photos: [Photo]
    @State private var showingCamera = false

    var body: some View {
        VStack {
            if photos.isEmpty {
                ContentUnavailableView {
                    Label("No Photos", systemImage: "photo")
                } description: {
                    Text("Capture photos to document this project")
                } actions: {
                    Button("Take Photo") {
                        showingCamera = true
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(height: 300)
            } else {
                LazyVGrid(columns: [
                    GridItem(.adaptive(minimum: 100, maximum: 150), spacing: 8)
                ], spacing: 8) {
                    ForEach(photos) { photo in
                        NavigationLink(destination: PhotoDetailView(photo: photo)) {
                            PhotoThumbnailView(photo: photo)
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
        .sheet(isPresented: $showingCamera) {
            CameraView()
        }
    }
}

struct PhotoThumbnailView: View {
    let photo: Photo

    var body: some View {
        ZStack(alignment: .topTrailing) {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.gray.opacity(0.2))
                .aspectRatio(1, contentMode: .fit)
                .overlay(
                    Image(systemName: "photo")
                        .foregroundColor(.gray)
                )

            // Damage indicator
            if photo.damageDetected {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.red)
                    .padding(4)
            }

            // AI analysis badge
            if photo.aiAnalysisComplete {
                Image(systemName: "brain")
                    .font(.caption2)
                    .foregroundColor(.blue)
                    .padding(4)
            }
        }
    }
}

struct ProjectChecklistsView: View {
    @Bindable var project: Project
    @State private var showingCreateChecklist = false

    var body: some View {
        VStack {
            if project.checklists.isEmpty {
                ContentUnavailableView {
                    Label("No Checklists", systemImage: "checklist")
                } description: {
                    Text("Create a checklist to track project tasks")
                } actions: {
                    Button("Create Checklist") {
                        showingCreateChecklist = true
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(height: 300)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(project.checklists) { checklist in
                        NavigationLink(destination: ChecklistDetailView(checklist: checklist)) {
                            ChecklistCardView(checklist: checklist)
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
        .sheet(isPresented: $showingCreateChecklist) {
            CreateChecklistView(project: project)
        }
    }
}

struct ChecklistCardView: View {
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

                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(checklist.completedItems)/\(checklist.items.count)")
                        .font(.headline)
                        .foregroundColor(.blue)

                    Text("tasks")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            ProgressView(value: checklist.progressPercentage, total: 100)
                .tint(.blue)

            // TODO: Add due date support to Checklist model
            // if let dueDate = checklist.dueDate {
            //     HStack {
            //         Image(systemName: "calendar")
            //             .font(.caption)
            //         Text("Due \(dueDate, style: .date)")
            //             .font(.caption)
            //     }
            //     .foregroundColor(.secondary)
            // }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(12)
    }
}

struct ProjectDetailsTab: View {
    @Bindable var project: Project

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            DetailRow(label: "Status", value: project.status.rawValue, icon: project.status.icon)
            DetailRow(label: "Industry", value: project.industry, icon: "building.2.fill")
            DetailRow(label: "Created", value: project.createdDate.formatted(date: .long, time: .omitted), icon: "calendar")

            if !project.descriptionText.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Description", systemImage: "text.alignleft")
                        .font(.headline)
                    Text(project.descriptionText)
                        .font(.body)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
    }
}

struct DetailRow: View {
    let label: String
    let value: String
    let icon: String

    var body: some View {
        HStack {
            Label(label, systemImage: icon)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
        }
    }
}

struct EditProjectView: View {
    @Bindable var project: Project
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Project Information") {
                    TextField("Project Name", text: $project.name)
                    TextField("Description", text: $project.descriptionText, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("Client Information") {
                    TextField("Client Name", text: $project.clientName)
                    TextField("Phone", text: $project.clientPhone)
                    TextField("Email", text: $project.clientEmail)
                    TextField("Address", text: $project.address)
                }

                Section("Project Details") {
                    Picker("Status", selection: $project.status) {
                        ForEach(ProjectStatus.allCases, id: \.self) { status in
                            Text(status.rawValue).tag(status)
                        }
                    }

                    TextField("Estimated Value", value: $project.estimatedValue, format: .currency(code: "USD"))
                        .keyboardType(.decimalPad)
                }
            }
            .navigationTitle("Edit Project")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        ProjectDetailView(project: Project(
            name: "Sample Roof Repair",
            descriptionText: "Complete roof replacement with new shingles",
            industry: "Roofing",
            address: "123 Main St, Springfield",
            estimatedValue: 15000,
            clientName: "John Doe",
            clientPhone: "(555) 123-4567"
        ))
    }
}
