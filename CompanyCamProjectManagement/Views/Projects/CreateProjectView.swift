//
//  CreateProjectView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI
import SwiftData

struct CreateProjectView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var description = ""
    @State private var selectedIndustry: IndustryModel?
    @State private var address = ""
    @State private var clientName = ""
    @State private var clientPhone = ""
    @State private var clientEmail = ""
    @State private var estimatedValue: Double = 0
    @State private var showingIndustryPicker = false

    var canSave: Bool {
        !name.isEmpty && selectedIndustry != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Project Information") {
                    TextField("Project Name", text: $name)
                        .accessibilityLabel("Project name input")

                    TextField("Description", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                        .accessibilityLabel("Project description input")
                }

                Section("Industry") {
                    Button {
                        showingIndustryPicker = true
                    } label: {
                        HStack {
                            if let industry = selectedIndustry {
                                Image(systemName: industry.icon)
                                    .foregroundColor(.blue)
                                Text(industry.name)
                                    .foregroundColor(.primary)
                            } else {
                                Text("Select Industry")
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }

                Section("Client Information") {
                    TextField("Client Name", text: $clientName)
                        .accessibilityLabel("Client name input")

                    TextField("Phone", text: $clientPhone)
                        .keyboardType(.phonePad)
                        .accessibilityLabel("Client phone input")

                    TextField("Email", text: $clientEmail)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .accessibilityLabel("Client email input")

                    TextField("Address", text: $address)
                        .accessibilityLabel("Project address input")
                }

                Section("Additional Details") {
                    HStack {
                        Text("Estimated Value")
                        Spacer()
                        TextField("Amount", value: $estimatedValue, format: .currency(code: "USD"))
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .accessibilityLabel("Estimated value input")
                    }
                }

            }
            .navigationTitle("New Project")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        createProject()
                    }
                    .disabled(!canSave)
                }
            }
            .sheet(isPresented: $showingIndustryPicker) {
                IndustryPickerView(selectedIndustry: $selectedIndustry)
            }
        }
    }

    private func createProject() {
        guard let industry = selectedIndustry else { return }

        let project = Project(
            name: name,
            descriptionText: description,
            industry: industry.name,
            address: address,
            estimatedValue: estimatedValue,
            clientName: clientName,
            clientPhone: clientPhone,
            clientEmail: clientEmail
        )

        // Create default checklist based on industry
        let industryEnum = Industry(rawValue: industry.name) ?? .generalContracting
        let checklist = Checklist(
            projectId: project.id.uuidString,
            title: "Project Checklist",
            description: "Default checklist for \(industry.name) project",
            industry: industryEnum,
            createdBy: "System"
        )

        project.checklists.append(checklist)

        modelContext.insert(project)

        do {
            try modelContext.save()
            dismiss()
        } catch {
            print("Error saving project: \(error)")
        }
    }

}

struct IndustryPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedIndustry: IndustryModel?

    var body: some View {
        NavigationStack {
            List {
                Section("Main Industries") {
                    ForEach(IndustryModel.allIndustries.filter { $0.isMainIndustry }, id: \.id) { industry in
                        Button {
                            selectedIndustry = industry
                            dismiss()
                        } label: {
                            HStack {
                                Image(systemName: industry.icon)
                                    .foregroundColor(.blue)
                                    .frame(width: 30)

                                Text(industry.name)
                                    .foregroundColor(.primary)

                                Spacer()

                                if selectedIndustry?.id == industry.id {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                    }
                }

                Section("Additional Industries") {
                    ForEach(IndustryModel.allIndustries.filter { !$0.isMainIndustry }, id: \.id) { industry in
                        Button {
                            selectedIndustry = industry
                            dismiss()
                        } label: {
                            HStack {
                                Image(systemName: industry.icon)
                                    .foregroundColor(Color(industry.color))
                                    .frame(width: 30)

                                Text(industry.name)
                                    .foregroundColor(.primary)

                                Spacer()

                                if selectedIndustry?.id == industry.id {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Select Industry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    CreateProjectView()
        .modelContainer(for: Project.self, inMemory: true)
}
