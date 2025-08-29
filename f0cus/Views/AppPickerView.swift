//
//  AppPickerView.swift
//  f0cus
//
//  Custom app picker for macOS
//

import SwiftUI
import AppKit

struct AppPickerView: View {
    @Binding var selection: AppSelection
    @Environment(\.dismiss) private var dismiss
    @State private var availableApps: [AppInfo] = []
    @State private var searchText = ""
    
    var filteredApps: [AppInfo] {
        if searchText.isEmpty {
            return availableApps
        } else {
            return availableApps.filter { 
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                $0.bundleIdentifier.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack {
                // Search bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    TextField("Search apps...", text: $searchText)
                        .textFieldStyle(.plain)
                }
                .padding(8)
                .background(Color(NSColor.controlBackgroundColor))
                .cornerRadius(8)
                .padding()
                
                // Apps list
                List {
                    ForEach(filteredApps) { app in
                        AppRow(
                            app: app,
                            isSelected: selection.applicationIdentifiers.contains(app.bundleIdentifier)
                        ) {
                            toggleApp(app)
                        }
                    }
                }
                
                // Selected count
                HStack {
                    Text("\(selection.applicationIdentifiers.count) apps selected")
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .padding(.horizontal)
            }
            .navigationTitle("Select Apps to Block")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .frame(width: 600, height: 500)
        .onAppear {
            loadInstalledApps()
        }
    }
    
    private func toggleApp(_ app: AppInfo) {
        if selection.applicationIdentifiers.contains(app.bundleIdentifier) {
            selection.applicationIdentifiers.remove(app.bundleIdentifier)
        } else {
            selection.applicationIdentifiers.insert(app.bundleIdentifier)
        }
    }
    
    private func loadInstalledApps() {
        let workspace = NSWorkspace.shared
        _ = workspace.runningApplications
        
        // Get all applications from /Applications folder
        let fileManager = FileManager.default
        let appPaths = [
            "/Applications",
            "/System/Applications",
            "~/Applications".expandingTildeInPath
        ]
        
        var apps: [AppInfo] = []
        
        for path in appPaths {
            if let appURLs = try? fileManager.contentsOfDirectory(
                at: URL(fileURLWithPath: path),
                includingPropertiesForKeys: nil,
                options: .skipsHiddenFiles
            ) {
                for appURL in appURLs where appURL.pathExtension == "app" {
                    if let bundle = Bundle(url: appURL),
                       let bundleId = bundle.bundleIdentifier,
                       let appName = bundle.object(forInfoDictionaryKey: "CFBundleName") as? String {
                        
                        let icon = NSWorkspace.shared.icon(forFile: appURL.path)
                        apps.append(AppInfo(
                            name: appName,
                            bundleIdentifier: bundleId,
                            icon: icon
                        ))
                    }
                }
            }
        }
        
        // Sort alphabetically and remove duplicates
        let uniqueApps = Array(Set(apps)).sorted { $0.name < $1.name }
        availableApps = uniqueApps
    }
}

struct AppInfo: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let bundleIdentifier: String
    let icon: NSImage
    
    static func == (lhs: AppInfo, rhs: AppInfo) -> Bool {
        lhs.bundleIdentifier == rhs.bundleIdentifier
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(bundleIdentifier)
    }
}

struct AppRow: View {
    let app: AppInfo
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(nsImage: app.icon)
                    .resizable()
                    .frame(width: 32, height: 32)
                
                VStack(alignment: .leading) {
                    Text(app.name)
                        .font(.headline)
                    Text(app.bundleIdentifier)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .accentColor : .secondary)
                    .font(.title2)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}

extension String {
    var expandingTildeInPath: String {
        return (self as NSString).expandingTildeInPath
    }
}