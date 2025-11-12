//
//  DashboardView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var projects: [Project]

    var activeProjects: [Project] {
        projects.filter { $0.status == .active }
    }

    var allChecklists: [Checklist] {
        projects.flatMap { $0.checklists }
    }

    var overdueChecklists: [Checklist] {
        // TODO: Implement overdue logic when due dates are added to Checklist model
        allChecklists.filter { checklist in
            // For now, consider checklists with low progress as "potentially overdue"
            checklist.progressPercentage < 50
        }
    }

    var recentPhotos: [Photo] {
        Array(projects.flatMap { $0.photos }
            .sorted { $0.captureDate > $1.captureDate }
            .prefix(6))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Welcome header
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Welcome Back!")
                            .font(.title)
                            .fontWeight(.bold)

                        Text("Here's what's happening with your projects")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()

                    // Quick stats
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 16) {
                        QuickStatCard(
                            title: "Active Projects",
                            value: "\(activeProjects.count)",
                            icon: "folder.fill",
                            color: .blue
                        )

                        QuickStatCard(
                            title: "Total Photos",
                            value: "\(projects.flatMap { $0.photos }.count)",
                            icon: "photo.fill",
                            color: .green
                        )

                        QuickStatCard(
                            title: "Checklists",
                            value: "\(allChecklists.count)",
                            icon: "checklist",
                            color: .orange
                        )

                        QuickStatCard(
                            title: "Overdue",
                            value: "\(overdueChecklists.count)",
                            icon: "exclamationmark.triangle.fill",
                            color: .red
                        )
                    }
                    .padding(.horizontal)

                    // Quick actions
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Quick Actions")
                            .font(.headline)
                            .padding(.horizontal)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                QuickActionButton(
                                    icon: "plus.circle.fill",
                                    title: "New Project",
                                    color: .blue
                                )

                                QuickActionButton(
                                    icon: "camera.fill",
                                    title: "Take Photo",
                                    color: .green
                                )

                                QuickActionButton(
                                    icon: "checklist",
                                    title: "New Checklist",
                                    color: .orange
                                )

                                QuickActionButton(
                                    icon: "doc.text.fill",
                                    title: "Generate Report",
                                    color: .purple
                                )
                            }
                            .padding(.horizontal)
                        }
                    }

                    // Recent activity
                    if !recentPhotos.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Recent Photos")
                                    .font(.headline)

                                Spacer()

                                NavigationLink("See All") {
                                    Text("All Photos")
                                }
                                .font(.caption)
                                .foregroundColor(.blue)
                            }
                            .padding(.horizontal)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(recentPhotos) { photo in
                                        NavigationLink(destination: PhotoDetailView(photo: photo)) {
                                            RecentPhotoCard(photo: photo)
                                        }
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                    }

                    // Active projects
                    if !activeProjects.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Active Projects")
                                    .font(.headline)

                                Spacer()

                                NavigationLink("View All") {
                                    ProjectsListView()
                                }
                                .font(.caption)
                                .foregroundColor(.blue)
                            }
                            .padding(.horizontal)

                            VStack(spacing: 12) {
                                ForEach(activeProjects.prefix(3)) { project in
                                    NavigationLink(destination: ProjectDetailView(project: project)) {
                                        DashboardProjectCard(project: project)
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                    }

                    // Overdue tasks alert
                    if !overdueChecklists.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(.red)
                                Text("\(overdueChecklists.count) Overdue Checklist\(overdueChecklists.count == 1 ? "" : "s")")
                                    .font(.headline)
                                    .foregroundColor(.red)
                            }

                            ForEach(overdueChecklists.prefix(3)) { checklist in
                                NavigationLink(destination: ChecklistDetailView(checklist: checklist)) {
                                    OverdueChecklistCard(checklist: checklist)
                                }
                            }
                        }
                        .padding()
                        .background(Color.red.opacity(0.1))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }
                }
                .padding(.bottom)
            }
            .navigationTitle("Dashboard")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        // Notifications
                    } label: {
                        Image(systemName: "bell")
                    }
                }
            }
        }
    }
}

struct QuickStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title)
                .foregroundColor(color)

            Text(value)
                .font(.title)
                .fontWeight(.bold)

            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(12)
    }
}

struct QuickActionButton: View {
    let icon: String
    let title: String
    let color: Color

    var body: some View {
        Button {
            // Action
        } label: {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)

                Text(title)
                    .font(.caption)
                    .foregroundColor(.primary)
            }
            .frame(width: 100)
            .padding()
            .background(color.opacity(0.1))
            .cornerRadius(12)
        }
    }
}

struct RecentPhotoCard: View {
    let photo: Photo

    var body: some View {
        VStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.gray.opacity(0.2))
                .frame(width: 100, height: 100)
                .overlay(
                    Image(systemName: "photo")
                        .foregroundColor(.gray)
                )

            if photo.damageDetected {
                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption2)
                    Text("Damage")
                        .font(.caption2)
                }
                .foregroundColor(.red)
                .padding(4)
            }
        }
    }
}

struct DashboardProjectCard: View {
    let project: Project

    var body: some View {
        HStack(spacing: 12) {
            if let industry = IndustryModel.allIndustries.first(where: { $0.name == project.industry }) {
                Image(systemName: industry.icon)
                    .font(.title2)
                    .foregroundColor(Color(industry.color))
                    .frame(width: 50, height: 50)
                    .background(Color(industry.color).opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(project.name)
                    .font(.headline)
                    .foregroundColor(.primary)

                HStack {
                    Image(systemName: "photo")
                        .font(.caption)
                    Text("\(project.photos.count)")
                        .font(.caption)

                    Image(systemName: "checklist")
                        .font(.caption)
                        .padding(.leading, 8)
                    Text("\(project.checklists.count)")
                        .font(.caption)
                }
                .foregroundColor(.secondary)

                ProgressView(value: project.progressPercentage, total: 100)
                    .tint(.blue)
            }

            Spacer()

            Text("\(Int(project.progressPercentage))%")
                .font(.headline)
                .foregroundColor(.blue)
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(12)
    }
}

struct OverdueChecklistCard: View {
    let checklist: Checklist

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(checklist.title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)

                // TODO: Add due date display when dueDate property is added to Checklist
                // if let dueDate = checklist.dueDate {
                //     Text("Due \(dueDate, style: .date)")
                //         .font(.caption)
                //         .foregroundColor(.red)
                // }
            }

            Spacer()

            Text("\(checklist.completedItems)/\(checklist.totalItems)")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color.white)
        .cornerRadius(8)
    }
}

#Preview {
    DashboardView()
        .modelContainer(for: Project.self, inMemory: true)
}
