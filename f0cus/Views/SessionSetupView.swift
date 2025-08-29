//
//  SessionSetupView.swift
//  f0cus
//
//  View for creating and configuring focus sessions
//

import SwiftUI
import SwiftData

struct SessionSetupView: View {
    @ObservedObject var sessionManager: FocusSessionManager
    @Environment(\.dismiss) private var dismiss
    @Query private var profiles: [BlockedProfile]
    
    @State private var sessionName = ""
    @State private var duration: TimeInterval = 1800 // 30 minutes default
    @State private var selectedProfile: BlockedProfile?
    @State private var startTime = Date()
    @State private var isScheduled = false
    @State private var isRecurring = false
    @State private var selectedDays: Set<Int> = []
    @State private var showingAppPicker = false
    @State private var customWebsites: [String] = []
    @State private var newWebsite = ""
    
    private let durationOptions: [(String, TimeInterval)] = [
        ("15 minutes", 900),
        ("30 minutes", 1800),
        ("45 minutes", 2700),
        ("1 hour", 3600),
        ("1.5 hours", 5400),
        ("2 hours", 7200),
        ("3 hours", 10800),
        ("4 hours", 14400)
    ]
    
    private let weekdays = [
        (1, "Sun"), (2, "Mon"), (3, "Tue"), (4, "Wed"),
        (5, "Thu"), (6, "Fri"), (7, "Sat")
    ]
    
    var body: some View {
        NavigationStack {
            Form {
                // Basic Settings
                Section("Session Details") {
                    TextField("Session Name", text: $sessionName)
                    
                    Picker("Duration", selection: $duration) {
                        ForEach(durationOptions, id: \.1) { option in
                            Text(option.0).tag(option.1)
                        }
                    }
                    
                    // Profile Selection
                    if !profiles.isEmpty {
                        Picker("Profile", selection: $selectedProfile) {
                            Text("None").tag(nil as BlockedProfile?)
                            ForEach(profiles) { profile in
                                Label(profile.name, systemImage: profile.icon)
                                    .tag(profile as BlockedProfile?)
                            }
                        }
                    }
                }
                
                // Scheduling
                Section("Schedule") {
                    Toggle("Schedule for Later", isOn: $isScheduled)
                    
                    if isScheduled {
                        DatePicker(
                            "Start Time",
                            selection: $startTime,
                            displayedComponents: [.date, .hourAndMinute]
                        )
                        
                        Toggle("Recurring", isOn: $isRecurring)
                        
                        if isRecurring {
                            VStack(alignment: .leading) {
                                Text("Repeat on")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                
                                HStack {
                                    ForEach(weekdays, id: \.0) { day in
                                        DayToggle(
                                            day: day.1,
                                            isSelected: selectedDays.contains(day.0)
                                        ) {
                                            if selectedDays.contains(day.0) {
                                                selectedDays.remove(day.0)
                                            } else {
                                                selectedDays.insert(day.0)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                
                // App & Website Selection
                Section("Apps & Websites to Block") {
                    Button(action: { showingAppPicker = true }) {
                        HStack {
                            Label("Select Apps to Block", systemImage: "app.badge.checkmark")
                            Spacer()
                            if !sessionManager.selectedApps.applicationIdentifiers.isEmpty {
                                Text("\(sessionManager.selectedApps.applicationIdentifiers.count)")
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    
                    // Custom Websites
                    VStack(alignment: .leading) {
                        Text("Additional Websites")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        HStack {
                            TextField("example.com", text: $newWebsite)
                                .textFieldStyle(.roundedBorder)
                            
                            Button("Add") {
                                addWebsite()
                            }
                            .disabled(newWebsite.isEmpty)
                        }
                        
                        ForEach(customWebsites, id: \.self) { website in
                            HStack {
                                Image(systemName: "globe")
                                    .foregroundColor(.secondary)
                                Text(website)
                                Spacer()
                                Button(action: { removeWebsite(website) }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.red)
                                }
                            }
                        }
                    }
                }
                
                // Quick Settings
                Section("Options") {
                    Toggle("Block Notifications", isOn: .constant(true))
                    Toggle("Strict Mode (No Override)", isOn: .constant(false))
                    Toggle("Allow Emergency Contacts", isOn: .constant(false))
                }
            }
            .navigationTitle("New Focus Session")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Start") {
                        startSession()
                    }
                    .disabled(sessionName.isEmpty)
                }
            }
            .sheet(isPresented: $showingAppPicker) {
                AppPickerView(selection: $sessionManager.selectedApps)
            }
        }
    }
    
    private func addWebsite() {
        let website = newWebsite.trimmingCharacters(in: .whitespacesAndNewlines)
        if !website.isEmpty && !customWebsites.contains(website) {
            customWebsites.append(website)
            newWebsite = ""
        }
    }
    
    private func removeWebsite(_ website: String) {
        customWebsites.removeAll { $0 == website }
    }
    
    private func startSession() {
        let session = FocusSession(
            name: sessionName.isEmpty ? "Focus Session" : sessionName,
            duration: duration,
            scheduledStart: isScheduled ? startTime : nil,
            isRecurring: isRecurring,
            recurringDays: Array(selectedDays)
        )
        
        // Apply profile settings if selected
        if let profile = selectedProfile {
            session.activitySelection = AppSelection(
                apps: Set(profile.isAppWhitelistMode ? profile.allowedApps : profile.blockedApps),
                websites: Set(profile.isWebsiteWhitelistMode ? profile.allowedWebsites : profile.blockedWebsites)
            )
            session.profileID = profile.id
        } else {
            session.activitySelection = sessionManager.selectedApps
        }
        
        if isScheduled {
            sessionManager.scheduleSession(session, at: startTime)
        } else {
            Task {
                try? await sessionManager.startSession(session)
            }
        }
        
        dismiss()
    }
}

struct DayToggle: View {
    let day: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(day)
                .font(.caption)
                .frame(width: 36, height: 36)
                .background(isSelected ? Color.accentColor : Color.gray.opacity(0.2))
                .foregroundColor(isSelected ? .white : .primary)
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
    }
}