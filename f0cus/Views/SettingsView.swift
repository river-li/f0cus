//
//  SettingsView.swift
//  f0cus
//
//  Settings and preferences view
//

import SwiftUI

struct SettingsView: View {
    @AppStorage("appearanceMode") private var appearanceMode = AppearanceMode.system
    @AppStorage("notificationsEnabled") private var notificationsEnabled = true
    @AppStorage("soundEnabled") private var soundEnabled = true
    @AppStorage("strictModeDefault") private var strictModeDefault = false
    @AppStorage("defaultSessionDuration") private var defaultSessionDuration = 30
    
    enum AppearanceMode: String, CaseIterable {
        case system = "System"
        case light = "Light"
        case dark = "Dark"
        
        var icon: String {
            switch self {
            case .system: return "laptopcomputer"
            case .light: return "sun.max"
            case .dark: return "moon"
            }
        }
    }
    
    var body: some View {
        Form {
            // Appearance Section
            Section("Appearance") {
                HStack {
                    Label("Theme", systemImage: "paintbrush")
                    Spacer()
                    Picker("", selection: $appearanceMode) {
                        ForEach(AppearanceMode.allCases, id: \.self) { mode in
                            Label(mode.rawValue, systemImage: mode.icon)
                                .tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 250)
                    .onChange(of: appearanceMode) { oldValue, newValue in
                        updateAppearance(newValue)
                    }
                }
            }
            
            // Notifications Section
            Section("Notifications") {
                Toggle(isOn: $notificationsEnabled) {
                    Label("Enable Notifications", systemImage: "bell")
                }
                
                Toggle(isOn: $soundEnabled) {
                    Label("Play Sound", systemImage: "speaker.wave.2")
                }
                .disabled(!notificationsEnabled)
            }
            
            // Focus Session Defaults
            Section("Focus Session Defaults") {
                HStack {
                    Label("Default Duration", systemImage: "clock")
                    Spacer()
                    Picker("", selection: $defaultSessionDuration) {
                        Text("15 min").tag(15)
                        Text("30 min").tag(30)
                        Text("45 min").tag(45)
                        Text("60 min").tag(60)
                        Text("90 min").tag(90)
                        Text("120 min").tag(120)
                    }
                    .frame(width: 120)
                }
                
                Toggle(isOn: $strictModeDefault) {
                    Label("Strict Mode by Default", systemImage: "lock.shield")
                }
                .help("When enabled, new sessions will use strict mode preventing any overrides")
            }
            
            // About Section
            Section("About") {
                HStack {
                    Text("Version")
                    Spacer()
                    Text("1.0.0")
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    Text("Database Location")
                    Spacer()
                    Text("~/Library/Application Support/f0cus")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Button(action: resetDatabase) {
                    Label("Reset Database", systemImage: "trash")
                        .foregroundColor(.red)
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Settings")
        .onAppear {
            updateAppearance(appearanceMode)
        }
    }
    
    private func updateAppearance(_ mode: AppearanceMode) {
        switch mode {
        case .system:
            NSApp.appearance = nil
        case .light:
            NSApp.appearance = NSAppearance(named: .aqua)
        case .dark:
            NSApp.appearance = NSAppearance(named: .darkAqua)
        }
    }
    
    private func resetDatabase() {
        // Show confirmation dialog
        let alert = NSAlert()
        alert.messageText = "Reset Database?"
        alert.informativeText = "This will delete all your profiles, sessions, and history. This action cannot be undone."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Reset")
        
        if alert.runModal() == .alertSecondButtonReturn {
            // Reset the database
            do {
                let url = URL.applicationSupportDirectory.appending(path: "f0cus_database.sqlite")
                try DataMigrationService.resetDatabaseIfCorrupted(at: url)
                
                // Restart the app
                NSApp.terminate(nil)
            } catch {
                print("Failed to reset database: \(error)")
            }
        }
    }
}

#Preview {
    SettingsView()
        .frame(width: 600, height: 500)
}