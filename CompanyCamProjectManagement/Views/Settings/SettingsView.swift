//
//  SettingsView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI

struct SettingsView: View {
    @AppStorage("enableAIDetection") private var enableAIDetection = true
    @AppStorage("enableVoiceInput") private var enableVoiceInput = true
    @AppStorage("autoTagPhotos") private var autoTagPhotos = true
    @AppStorage("enableNotifications") private var enableNotifications = true
    @AppStorage("preferredIndustry") private var preferredIndustry = "Roofing"

    @StateObject private var authService = AuthenticationService.shared
    @State private var showingAbout = false
    @State private var showingSignOutConfirmation = false

    var body: some View {
        NavigationStack {
            List {
                // User profile
                Section {
                    HStack(spacing: 16) {
                        Image(systemName: "person.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.blue)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(authService.currentUser?.email ?? "User")
                                .font(.headline)
                            if let emailVerified = authService.currentUser?.emailVerified {
                                HStack(spacing: 4) {
                                    Image(systemName: emailVerified ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                                        .font(.caption)
                                        .foregroundColor(emailVerified ? .green : .orange)
                                    Text(emailVerified ? "Verified" : "Not Verified")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }

                        Spacer()
                    }
                    .padding(.vertical, 8)
                }

                // AI Features
                Section {
                    Toggle(isOn: $enableAIDetection) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("AI Detection", systemImage: "brain")
                            Text("Automatically detect damage and materials")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }

                    Toggle(isOn: $autoTagPhotos) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("Auto-Tag Photos", systemImage: "tag.fill")
                            Text("Automatically tag photos based on content")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }

                    Toggle(isOn: $enableVoiceInput) {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("Voice Input", systemImage: "mic.fill")
                            Text("Enable voice commands for checklists")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                } header: {
                    Text("AI Features")
                }

                // Notifications
                Section {
                    Toggle(isOn: $enableNotifications) {
                        Label("Push Notifications", systemImage: "bell.fill")
                    }

                    NavigationLink(destination: NotificationSettingsView()) {
                        Label("Notification Preferences", systemImage: "bell.badge")
                    }
                } header: {
                    Text("Notifications")
                }

                // Industry
                Section {
                    Picker("Preferred Industry", selection: $preferredIndustry) {
                        ForEach(IndustryModel.allIndustries.filter { $0.isMainIndustry }, id: \.name) { industry in
                            Text(industry.name).tag(industry.name)
                        }
                    }
                } header: {
                    Text("Default Settings")
                } footer: {
                    Text("New projects will default to this industry")
                }

                // Accessibility
                Section {
                    NavigationLink(destination: AccessibilitySettingsView()) {
                        Label("Accessibility", systemImage: "accessibility")
                    }

                    NavigationLink(destination: DisplaySettingsView()) {
                        Label("Display & Text Size", systemImage: "textformat.size")
                    }
                } header: {
                    Text("Accessibility")
                }

                // Data & Storage
                Section {
                    NavigationLink(destination: StorageView()) {
                        HStack {
                            Label("Storage", systemImage: "internaldrive")
                            Spacer()
                            Text("2.3 GB")
                                .foregroundColor(.secondary)
                        }
                    }

                    Button {
                        // Export data
                    } label: {
                        Label("Export Data", systemImage: "square.and.arrow.up")
                    }

                    Button(role: .destructive) {
                        // Clear cache
                    } label: {
                        Label("Clear Cache", systemImage: "trash")
                    }
                } header: {
                    Text("Data & Storage")
                }

                // Support
                Section {
                    NavigationLink(destination: HelpView()) {
                        Label("Help & Support", systemImage: "questionmark.circle")
                    }

                    Button {
                        // Send feedback
                    } label: {
                        Label("Send Feedback", systemImage: "envelope")
                    }

                    Button {
                        showingAbout = true
                    } label: {
                        Label("About", systemImage: "info.circle")
                    }
                } header: {
                    Text("Support")
                }

                // Account
                Section {
                    Button(role: .destructive) {
                        showingSignOutConfirmation = true
                    } label: {
                        HStack {
                            Spacer()
                            Label("Sign Out", systemImage: "arrow.right.square")
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showingAbout) {
                AboutView()
            }
            .confirmationDialog("Are you sure you want to sign out?", isPresented: $showingSignOutConfirmation, titleVisibility: .visible) {
                Button("Sign Out", role: .destructive) {
                    authService.signOut()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("You'll need to sign in again to access your projects.")
            }
        }
    }
}

struct NotificationSettingsView: View {
    @AppStorage("notifyTaskDue") private var notifyTaskDue = true
    @AppStorage("notifyProjectUpdate") private var notifyProjectUpdate = true
    @AppStorage("notifyPhotoAnalysis") private var notifyPhotoAnalysis = true

    var body: some View {
        List {
            Toggle("Task Due Dates", isOn: $notifyTaskDue)
            Toggle("Project Updates", isOn: $notifyProjectUpdate)
            Toggle("Photo Analysis Complete", isOn: $notifyPhotoAnalysis)
        }
        .navigationTitle("Notifications")
    }
}

struct AccessibilitySettingsView: View {
    @AppStorage("enableVoiceOver") private var enableVoiceOver = false
    @AppStorage("reduceMotion") private var reduceMotion = false
    @AppStorage("increaseContrast") private var increaseContrast = false

    var body: some View {
        List {
            Section {
                Toggle("VoiceOver Support", isOn: $enableVoiceOver)
                Toggle("Reduce Motion", isOn: $reduceMotion)
                Toggle("Increase Contrast", isOn: $increaseContrast)
            } header: {
                Text("Visual")
            } footer: {
                Text("These settings help make the app more accessible for users with disabilities")
            }

            Section {
                NavigationLink(destination: Text("Voice Control Settings")) {
                    Label("Voice Control", systemImage: "mic.fill")
                }

                NavigationLink(destination: Text("Sound Settings")) {
                    Label("Audio Feedback", systemImage: "speaker.wave.2")
                }
            } header: {
                Text("Audio")
            }
        }
        .navigationTitle("Accessibility")
    }
}

struct DisplaySettingsView: View {
    @AppStorage("textSize") private var textSize: Double = 1.0

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Sample Text")
                        .font(.system(size: 17 * textSize))

                    HStack {
                        Text("A")
                            .font(.caption)
                        Slider(value: $textSize, in: 0.8...1.5, step: 0.1)
                        Text("A")
                            .font(.title3)
                    }
                }
                .padding(.vertical)
            } header: {
                Text("Text Size")
            }

            Section {
                Toggle("Bold Text", isOn: .constant(false))
                Toggle("Button Shapes", isOn: .constant(false))
            } header: {
                Text("Display Options")
            }
        }
        .navigationTitle("Display")
    }
}

struct StorageView: View {
    var body: some View {
        List {
            Section {
                StorageRow(label: "Photos", size: "1.8 GB", color: .blue)
                StorageRow(label: "Videos", size: "350 MB", color: .purple)
                StorageRow(label: "Documents", size: "125 MB", color: .green)
                StorageRow(label: "Cache", size: "45 MB", color: .orange)
            } header: {
                Text("Storage Breakdown")
            }

            Section {
                Button("Optimize Storage") {
                    // Optimize storage
                }
            }
        }
        .navigationTitle("Storage")
    }
}

struct StorageRow: View {
    let label: String
    let size: String
    let color: Color

    var body: some View {
        HStack {
            Circle()
                .fill(color)
                .frame(width: 12, height: 12)

            Text(label)

            Spacer()

            Text(size)
                .foregroundColor(.secondary)
        }
    }
}

struct HelpView: View {
    var body: some View {
        List {
            Section("Getting Started") {
                NavigationLink("Creating Your First Project") {
                    Text("Tutorial content")
                }
                NavigationLink("Using the Camera") {
                    Text("Tutorial content")
                }
                NavigationLink("Managing Checklists") {
                    Text("Tutorial content")
                }
            }

            Section("AI Features") {
                NavigationLink("Understanding AI Detection") {
                    Text("Tutorial content")
                }
                NavigationLink("Voice Input Guide") {
                    Text("Tutorial content")
                }
            }

            Section("Reports") {
                NavigationLink("Generating Insurance Reports") {
                    Text("Tutorial content")
                }
                NavigationLink("Exporting to PDF") {
                    Text("Tutorial content")
                }
            }

            Section("Contact") {
                Button("Email Support") {
                    // Email support
                }
                Button("Visit Help Center") {
                    // Open help center
                }
            }
        }
        .navigationTitle("Help")
    }
}

struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "camera.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.blue)
                    .padding()

                Text("CompanyCam")
                    .font(.title)
                    .fontWeight(.bold)

                Text("Project Management")
                    .font(.title3)
                    .foregroundColor(.secondary)

                Text("Version 1.0.0")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                VStack(spacing: 16) {
                    Text("AI-powered project documentation")
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .foregroundColor(.secondary)

                    VStack(alignment: .leading, spacing: 8) {
                        FeatureBadge(icon: "brain", text: "Intelligent Photo Analysis")
                        FeatureBadge(icon: "mic.fill", text: "Voice-Activated Checklists")
                        FeatureBadge(icon: "doc.text.fill", text: "Professional Reports")
                    }
                }
                .padding()

                Spacer()

                VStack(spacing: 8) {
                    Button("Privacy Policy") {
                        // Show privacy policy
                    }

                    Button("Terms of Service") {
                        // Show terms
                    }

                    Text("© 2025 CompanyCam. All rights reserved.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding()
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct FeatureBadge: View {
    let icon: String
    let text: String

    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.blue)
                .frame(width: 24)
            Text(text)
                .font(.subheadline)
        }
    }
}

#Preview {
    SettingsView()
}
