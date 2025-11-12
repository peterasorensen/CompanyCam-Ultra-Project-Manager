//
//  MainTabView.swift
//  CompanyCamProjectManagement
//
//  Created by Apple on 11/11/25.
//

import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 0
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        Group {
            if horizontalSizeClass == .regular {
                // iPad and Mac - use sidebar navigation
                NavigationSplitView {
                    SidebarView(selectedTab: $selectedTab)
                } detail: {
                    selectedTabContent
                }
            } else {
                // iPhone - use tab bar
                TabView(selection: $selectedTab) {
                    ProjectsListView()
                        .tabItem {
                            Label("Projects", systemImage: "folder.fill")
                        }
                        .tag(0)

                    CameraView()
                        .tabItem {
                            Label("Camera", systemImage: "camera.fill")
                        }
                        .tag(1)

                    ChecklistsMainView()
                        .tabItem {
                            Label("Checklists", systemImage: "checklist")
                        }
                        .tag(2)

                    ReportsView()
                        .tabItem {
                            Label("Reports", systemImage: "doc.text.fill")
                        }
                        .tag(3)

                    SettingsView()
                        .tabItem {
                            Label("Settings", systemImage: "gear")
                        }
                        .tag(4)
                }
                .accentColor(.blue)
            }
        }
    }

    @ViewBuilder
    private var selectedTabContent: some View {
        switch selectedTab {
        case 0:
            ProjectsListView()
        case 1:
            CameraView()
        case 2:
            ChecklistsMainView()
        case 3:
            ReportsView()
        case 4:
            SettingsView()
        default:
            ProjectsListView()
        }
    }
}

struct SidebarView: View {
    @Binding var selectedTab: Int

    var body: some View {
        List {
            Section("Main") {
                NavigationLink(value: 0) {
                    Label("Projects", systemImage: "folder.fill")
                }
                .tag(0)

                NavigationLink(value: 1) {
                    Label("Camera", systemImage: "camera.fill")
                }
                .tag(1)

                NavigationLink(value: 2) {
                    Label("Checklists", systemImage: "checklist")
                }
                .tag(2)
            }

            Section("Tools") {
                NavigationLink(value: 3) {
                    Label("Reports", systemImage: "doc.text.fill")
                }
                .tag(3)
            }

            Section("Account") {
                NavigationLink(value: 4) {
                    Label("Settings", systemImage: "gear")
                }
                .tag(4)
            }
        }
        .navigationTitle("CompanyCam")
        .listStyle(.sidebar)
    }
}

#Preview {
    MainTabView()
}
