//
//  ReportsView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI
import SwiftData

struct ReportsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var projects: [Project]

    var body: some View {
        NavigationStack {
            List {
                Section("Quick Reports") {
                    NavigationLink(destination: InsuranceReportView()) {
                        ReportTypeRow(
                            title: "Insurance Claim",
                            icon: "doc.text.fill",
                            color: .blue,
                            description: "Generate insurance claim documentation"
                        )
                    }

                    NavigationLink(destination: DeliveryConfirmationView()) {
                        ReportTypeRow(
                            title: "Delivery Confirmation",
                            icon: "shippingbox.fill",
                            color: .green,
                            description: "Confirm material delivery with photos"
                        )
                    }

                    NavigationLink(destination: MaterialEstimationView()) {
                        ReportTypeRow(
                            title: "Material Estimation",
                            icon: "cube.fill",
                            color: .orange,
                            description: "Estimate materials from photos"
                        )
                    }

                    NavigationLink(destination: ProjectSummaryView()) {
                        ReportTypeRow(
                            title: "Project Summary",
                            icon: "chart.bar.fill",
                            color: .purple,
                            description: "Complete project progress report"
                        )
                    }
                }

                Section("Industry-Specific Reports") {
                    NavigationLink(destination: RoofingInspectionReportView()) {
                        ReportTypeRow(
                            title: "Roofing Inspection",
                            icon: "house.fill",
                            color: .red,
                            description: "Detailed roof assessment report"
                        )
                    }

                    NavigationLink(destination: HVACMaintenanceReportView()) {
                        ReportTypeRow(
                            title: "HVAC Maintenance",
                            icon: "wind",
                            color: .cyan,
                            description: "HVAC system maintenance log"
                        )
                    }

                    NavigationLink(destination: SolarInstallationReportView()) {
                        ReportTypeRow(
                            title: "Solar Installation",
                            icon: "sun.max.fill",
                            color: .yellow,
                            description: "Solar panel installation report"
                        )
                    }
                }

                Section("Recent Reports") {
                    ForEach(0..<3, id: \.self) { index in
                        RecentReportRow(
                            title: "Insurance Claim - Project \(index + 1)",
                            date: Date().addingTimeInterval(-Double(index) * 86400),
                            type: "Insurance"
                        )
                    }
                }
            }
            .navigationTitle("Reports")
        }
    }
}

struct ReportTypeRow: View {
    let title: String
    let icon: String
    let color: Color
    let description: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .frame(width: 40, height: 40)
                .background(color.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)

                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
}

struct RecentReportRow: View {
    let title: String
    let date: Date
    let type: String

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)

                HStack {
                    Text(type)
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.2))
                        .foregroundColor(.blue)
                        .cornerRadius(4)

                    Text(date, style: .date)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            Menu {
                Button {
                    // View report
                } label: {
                    Label("View", systemImage: "eye")
                }

                Button {
                    // Share report
                } label: {
                    Label("Share", systemImage: "square.and.arrow.up")
                }

                Divider()

                Button(role: .destructive) {
                    // Delete report
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .foregroundColor(.blue)
            }
        }
    }
}

#Preview {
    ReportsView()
        .modelContainer(for: Project.self, inMemory: true)
}
