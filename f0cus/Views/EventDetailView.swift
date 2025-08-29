//
//  EventDetailView.swift
//  f0cus
//
//  Detail view for creating/editing focus events
//

import SwiftUI
import SwiftData

struct EventDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    let event: FocusEvent?
    let suggestedDate: Date
    let suggestedEndDate: Date?
    
    @State private var title: String = ""
    @State private var startDate: Date = Date()
    @State private var endDate: Date = Date().addingTimeInterval(3600)
    @State private var isAllDay: Bool = false
    @State private var color: Color = .blue
    
    @State private var isWhitelistMode: Bool = false
    @State private var blockedApps: Set<String> = []
    @State private var allowedApps: Set<String> = []
    
    @State private var isWebsiteWhitelistMode: Bool = false
    @State private var blockedWebsites: Set<String> = []
    @State private var allowedWebsites: Set<String> = []
    @State private var newWebsite: String = ""
    
    @State private var isRecurring: Bool = false
    @State private var recurrenceFrequency: RecurrenceFrequency = .daily
    @State private var recurrenceInterval: Int = 1
    
    @State private var notes: String = ""
    @State private var reminderMinutes: Int = 15
    @State private var hasReminder: Bool = false
    
    @State private var showingAppPicker: Bool = false
    @State private var appPickerMode: AppPickerMode = .blocked
    
    enum AppPickerMode {
        case blocked
        case allowed
    }
    
    init(event: FocusEvent? = nil, suggestedDate: Date = Date(), suggestedEndDate: Date? = nil) {
        self.event = event
        self.suggestedDate = suggestedDate
        self.suggestedEndDate = suggestedEndDate
    }
    
    var body: some View {
        NavigationStack {
            Form {
                // Basic Information
                Section("Event Details") {
                    TextField("Event Title", text: $title)
                    
                    Toggle("All Day", isOn: $isAllDay)
                    
                    DatePicker(
                        "Start",
                        selection: $startDate,
                        displayedComponents: isAllDay ? [.date] : [.date, .hourAndMinute]
                    )
                    
                    DatePicker(
                        "End",
                        selection: $endDate,
                        in: startDate...,
                        displayedComponents: isAllDay ? [.date] : [.date, .hourAndMinute]
                    )
                    
                    ColorPicker("Color", selection: $color)
                }
                
                // App Management
                Section("App Management") {
                    Picker("Mode", selection: $isWhitelistMode) {
                        Text("Block Selected Apps").tag(false)
                        Text("Allow Only Selected Apps").tag(true)
                    }
                    .pickerStyle(.segmented)
                    
                    if !isWhitelistMode {
                        // Blocked Apps List
                        VStack(alignment: .leading) {
                            HStack {
                                Label("Blocked Apps", systemImage: "xmark.app")
                                Spacer()
                                Button("Add Apps") {
                                    appPickerMode = .blocked
                                    showingAppPicker = true
                                }
                            }
                            
                            if !blockedApps.isEmpty {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack {
                                        ForEach(Array(blockedApps), id: \.self) { appId in
                                            AppChip(
                                                appId: appId,
                                                onRemove: {
                                                    blockedApps.remove(appId)
                                                }
                                            )
                                        }
                                    }
                                }
                                .frame(height: 40)
                            } else {
                                Text("No apps blocked")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    } else {
                        // Allowed Apps List
                        VStack(alignment: .leading) {
                            HStack {
                                Label("Allowed Apps", systemImage: "checkmark.app")
                                Spacer()
                                Button("Add Apps") {
                                    appPickerMode = .allowed
                                    showingAppPicker = true
                                }
                            }
                            
                            if !allowedApps.isEmpty {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack {
                                        ForEach(Array(allowedApps), id: \.self) { appId in
                                            AppChip(
                                                appId: appId,
                                                onRemove: {
                                                    allowedApps.remove(appId)
                                                }
                                            )
                                        }
                                    }
                                }
                                .frame(height: 40)
                            } else {
                                Text("No apps allowed")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
                
                // Website Management
                Section("Website Management") {
                    Picker("Mode", selection: $isWebsiteWhitelistMode) {
                        Text("Block Selected Websites").tag(false)
                        Text("Allow Only Selected Websites").tag(true)
                    }
                    .pickerStyle(.segmented)
                    
                    VStack(alignment: .leading) {
                        HStack {
                            Label(isWebsiteWhitelistMode ? "Allowed Websites" : "Blocked Websites", 
                                  systemImage: "globe")
                            Spacer()
                        }
                        
                        HStack {
                            TextField("example.com", text: $newWebsite)
                                .textFieldStyle(.roundedBorder)
                            
                            Button("Add") {
                                addWebsite()
                            }
                            .disabled(newWebsite.isEmpty)
                        }
                        
                        if !(isWebsiteWhitelistMode ? allowedWebsites : blockedWebsites).isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack {
                                    ForEach(Array(isWebsiteWhitelistMode ? allowedWebsites : blockedWebsites), id: \.self) { website in
                                        WebsiteChip(
                                            website: website,
                                            onRemove: {
                                                if isWebsiteWhitelistMode {
                                                    allowedWebsites.remove(website)
                                                } else {
                                                    blockedWebsites.remove(website)
                                                }
                                            }
                                        )
                                    }
                                }
                            }
                            .frame(height: 40)
                        } else {
                            Text(isWebsiteWhitelistMode ? "No websites allowed" : "No websites blocked")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                // Recurrence
                Section("Recurrence") {
                    Toggle("Repeat", isOn: $isRecurring)
                    
                    if isRecurring {
                        Picker("Frequency", selection: $recurrenceFrequency) {
                            ForEach(RecurrenceFrequency.allCases, id: \.self) { frequency in
                                Text(frequency.rawValue).tag(frequency)
                            }
                        }
                        
                        Stepper("Every \(recurrenceInterval) \(recurrenceFrequency.rawValue.lowercased())",
                               value: $recurrenceInterval, in: 1...100)
                    }
                }
                
                // Additional Options
                Section("Additional Options") {
                    Toggle("Reminder", isOn: $hasReminder)
                    
                    if hasReminder {
                        Picker("Remind me", selection: $reminderMinutes) {
                            Text("5 minutes before").tag(5)
                            Text("15 minutes before").tag(15)
                            Text("30 minutes before").tag(30)
                            Text("1 hour before").tag(60)
                        }
                    }
                    
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle(event == nil ? "New Focus Event" : "Edit Focus Event")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveEvent()
                    }
                    .disabled(title.isEmpty)
                }
            }
            .sheet(isPresented: $showingAppPicker) {
                AppSelectionView(
                    selectedApps: appPickerMode == .blocked ? $blockedApps : $allowedApps,
                    mode: appPickerMode
                )
            }
        }
        .onAppear {
            loadEventData()
        }
    }
    
    private func addWebsite() {
        let website = newWebsite.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !website.isEmpty {
            if isWebsiteWhitelistMode {
                allowedWebsites.insert(website)
            } else {
                blockedWebsites.insert(website)
            }
            newWebsite = ""
        }
    }
    
    private func loadEventData() {
        if let event = event {
            title = event.title
            startDate = event.startDate
            endDate = event.endDate
            isAllDay = event.isAllDay
            color = Color(hex: event.color)
            isWhitelistMode = event.isWhitelistMode
            blockedApps = Set(event.blockedApps)
            allowedApps = Set(event.allowedApps)
            isRecurring = event.isRecurring
            notes = event.notes ?? ""
            
            if let reminder = event.reminder {
                hasReminder = true
                reminderMinutes = reminder
            }
            
            if let rule = event.recurrenceRule {
                recurrenceFrequency = rule.frequency
                recurrenceInterval = rule.interval
            }
        } else {
            // Set suggested date for new event
            startDate = suggestedDate
            endDate = suggestedEndDate ?? suggestedDate.addingTimeInterval(3600)
        }
    }
    
    private func saveEvent() {
        let eventToSave: FocusEvent
        
        if let event = event {
            eventToSave = event
        } else {
            eventToSave = FocusEvent(
                title: title,
                startDate: startDate,
                endDate: endDate,
                isAllDay: isAllDay
            )
            modelContext.insert(eventToSave)
        }
        
        eventToSave.title = title
        eventToSave.startDate = startDate
        eventToSave.endDate = endDate
        eventToSave.isAllDay = isAllDay
        eventToSave.color = color.toHex() ?? "#007AFF"
        eventToSave.updateApps(
            blocked: Array(blockedApps),
            allowed: Array(allowedApps),
            whitelistMode: isWhitelistMode
        )
        eventToSave.isRecurring = isRecurring
        eventToSave.notes = notes.isEmpty ? nil : notes
        eventToSave.reminder = hasReminder ? reminderMinutes : nil
        
        if isRecurring {
            let rule = RecurrenceRule(frequency: recurrenceFrequency, interval: recurrenceInterval)
            eventToSave.recurrenceRule = rule
        } else {
            eventToSave.recurrenceRule = nil
        }
        
        do {
            try modelContext.save()
            dismiss()
        } catch {
            print("Failed to save event: \(error)")
        }
    }
}

// MARK: - App Selection View

struct AppSelectionView: View {
    @Binding var selectedApps: Set<String>
    let mode: EventDetailView.AppPickerMode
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
                
                // Selected count
                if !selectedApps.isEmpty {
                    HStack {
                        Text("\(selectedApps.count) apps selected")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                        Button("Clear All") {
                            selectedApps.removeAll()
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal)
                }
                
                // Apps list
                List {
                    ForEach(filteredApps) { app in
                        AppSelectionRow(
                            app: app,
                            isSelected: selectedApps.contains(app.bundleIdentifier)
                        ) {
                            if selectedApps.contains(app.bundleIdentifier) {
                                selectedApps.remove(app.bundleIdentifier)
                            } else {
                                selectedApps.insert(app.bundleIdentifier)
                            }
                        }
                    }
                }
            }
            .navigationTitle(mode == .blocked ? "Select Apps to Block" : "Select Apps to Allow")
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
        .frame(width: 500, height: 600)
        .onAppear {
            loadInstalledApps()
        }
    }
    
    private func loadInstalledApps() {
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
                       let appName = bundle.object(forInfoDictionaryKey: "CFBundleName") as? String ?? bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String {
                        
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
        
        availableApps = Array(Set(apps)).sorted { $0.name < $1.name }
    }
}

struct AppSelectionRow: View {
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

// MARK: - App Chip Component

struct AppChip: View {
    let appId: String
    let onRemove: () -> Void
    
    @State private var appName: String = ""
    @State private var appIcon: NSImage?
    
    var body: some View {
        HStack(spacing: 4) {
            if let icon = appIcon {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 16, height: 16)
            }
            
            Text(appName.isEmpty ? appId : appName)
                .font(.caption)
                .lineLimit(1)
            
            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill")
                    .font(.caption)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.accentColor.opacity(0.1))
        .cornerRadius(12)
        .onAppear {
            loadAppInfo()
        }
    }
    
    private func loadAppInfo() {
        // Try to find the app and get its name
        let workspace = NSWorkspace.shared
        if let appURL = workspace.urlForApplication(withBundleIdentifier: appId) {
            appIcon = workspace.icon(forFile: appURL.path)
            if let bundle = Bundle(url: appURL),
               let name = bundle.object(forInfoDictionaryKey: "CFBundleName") as? String {
                appName = name
            }
        }
    }
}

// MARK: - Website Chip Component

struct WebsiteChip: View {
    let website: String
    let onRemove: () -> Void
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "globe")
                .font(.caption)
            
            Text(website)
                .font(.caption)
                .lineLimit(1)
            
            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill")
                    .font(.caption)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.blue.opacity(0.1))
        .cornerRadius(12)
    }
}

// MARK: - Color Extension

extension Color {
    func toHex() -> String? {
        guard let components = NSColor(self).cgColor.components else { return nil }
        
        let r = Int(components[0] * 255)
        let g = Int(components[1] * 255)
        let b = Int(components[2] * 255)
        
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}