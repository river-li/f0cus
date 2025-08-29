//
//  ProfileEditView.swift
//  f0cus
//
//  View for creating and editing focus profiles
//

import SwiftUI
import SwiftData

struct ProfileEditView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    let profile: BlockedProfile?
    
    @State private var name: String = ""
    @State private var icon: String = "target"
    @State private var colorHex: String = "#007AFF"
    @State private var selectedColor: Color = .blue
    
    // App management
    @State private var isAppWhitelistMode: Bool = false
    @State private var blockedApps: Set<String> = []
    @State private var allowedApps: Set<String> = []
    
    // Website management
    @State private var isWebsiteWhitelistMode: Bool = false
    @State private var blockedWebsites: Set<String> = []
    @State private var allowedWebsites: Set<String> = []
    @State private var newWebsite: String = ""
    
    // Settings
    @State private var blockNotifications: Bool = true
    @State private var strictMode: Bool = false
    @State private var allowEmergencyContacts: Bool = false
    
    @State private var showingAppPicker: Bool = false
    @State private var appPickerMode: AppPickerMode = .blocked
    
    enum AppPickerMode {
        case blocked
        case allowed
    }
    
    private let iconOptions = [
        "target", "brain.head.profile", "book.fill", "paintbrush.fill",
        "laptopcomputer", "cup.and.saucer.fill", "figure.walk", "moon.fill",
        "sun.max.fill", "star.fill", "flame.fill", "bolt.fill"
    ]
    
    init(profile: BlockedProfile? = nil) {
        self.profile = profile
    }
    
    var body: some View {
        NavigationStack {
            Form {
                // Basic Information
                Section("Profile Details") {
                    TextField("Profile Name", text: $name)
                    
                    // Icon Picker
                    VStack(alignment: .leading) {
                        Text("Icon")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                            ForEach(iconOptions, id: \.self) { iconName in
                                Button(action: { icon = iconName }) {
                                    Image(systemName: iconName)
                                        .font(.title2)
                                        .frame(width: 40, height: 40)
                                        .background(icon == iconName ? selectedColor.opacity(0.2) : Color.gray.opacity(0.1))
                                        .foregroundColor(icon == iconName ? selectedColor : .primary)
                                        .cornerRadius(8)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    
                    ColorPicker("Color", selection: $selectedColor)
                }
                
                // App Management
                Section("App Management") {
                    Picker("Mode", selection: $isAppWhitelistMode) {
                        Text("Block Selected Apps").tag(false)
                        Text("Allow Only Selected Apps").tag(true)
                    }
                    .pickerStyle(.segmented)
                    
                    VStack(alignment: .leading) {
                        HStack {
                            Label(isAppWhitelistMode ? "Allowed Apps" : "Blocked Apps", 
                                  systemImage: isAppWhitelistMode ? "checkmark.app" : "xmark.app")
                            Spacer()
                            Button("Select Apps") {
                                appPickerMode = isAppWhitelistMode ? .allowed : .blocked
                                showingAppPicker = true
                            }
                        }
                        
                        if !(isAppWhitelistMode ? allowedApps : blockedApps).isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack {
                                    ForEach(Array(isAppWhitelistMode ? allowedApps : blockedApps), id: \.self) { appId in
                                        AppChip(
                                            appId: appId,
                                            onRemove: {
                                                if isAppWhitelistMode {
                                                    allowedApps.remove(appId)
                                                } else {
                                                    blockedApps.remove(appId)
                                                }
                                            }
                                        )
                                    }
                                }
                            }
                            .frame(height: 40)
                        } else {
                            Text(isAppWhitelistMode ? "No apps selected" : "No apps blocked")
                                .font(.caption)
                                .foregroundColor(.secondary)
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
                            ScrollView {
                                VStack(alignment: .leading, spacing: 8) {
                                    ForEach(Array(isWebsiteWhitelistMode ? allowedWebsites : blockedWebsites).sorted(), id: \.self) { website in
                                        HStack {
                                            Image(systemName: "globe")
                                                .foregroundColor(.secondary)
                                            Text(website)
                                            Spacer()
                                            Button(action: {
                                                if isWebsiteWhitelistMode {
                                                    allowedWebsites.remove(website)
                                                } else {
                                                    blockedWebsites.remove(website)
                                                }
                                            }) {
                                                Image(systemName: "xmark.circle.fill")
                                                    .foregroundColor(.red)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                        .padding(.vertical, 4)
                                    }
                                }
                            }
                            .frame(maxHeight: 150)
                        } else {
                            Text(isWebsiteWhitelistMode ? "No websites allowed" : "No websites blocked")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                // Settings
                Section("Settings") {
                    Toggle("Block Notifications", isOn: $blockNotifications)
                    Toggle("Strict Mode (No Override)", isOn: $strictMode)
                    Toggle("Allow Emergency Contacts", isOn: $allowEmergencyContacts)
                }
                
                // Quick Presets
                if profile == nil {
                    Section("Quick Presets") {
                        Button("Load Deep Work Preset") {
                            loadDeepWorkPreset()
                        }
                        
                        Button("Load Study Mode Preset") {
                            loadStudyPreset()
                        }
                        
                        Button("Load Meeting Preset") {
                            loadMeetingPreset()
                        }
                    }
                }
            }
            .navigationTitle(profile == nil ? "New Profile" : "Edit Profile")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveProfile()
                    }
                    .disabled(name.isEmpty)
                }
            }
            .sheet(isPresented: $showingAppPicker) {
                AppSelectionView(
                    selectedApps: appPickerMode == .blocked ? $blockedApps : $allowedApps,
                    mode: appPickerMode == .blocked ? .blocked : .allowed
                )
            }
        }
        .onAppear {
            loadProfileData()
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
    
    private func loadProfileData() {
        if let profile = profile {
            name = profile.name
            icon = profile.icon
            colorHex = profile.colorHex
            selectedColor = Color(hex: colorHex)
            
            isAppWhitelistMode = profile.isAppWhitelistMode
            blockedApps = Set(profile.blockedApps)
            allowedApps = Set(profile.allowedApps)
            
            isWebsiteWhitelistMode = profile.isWebsiteWhitelistMode
            blockedWebsites = Set(profile.blockedWebsites)
            allowedWebsites = Set(profile.allowedWebsites)
            
            blockNotifications = profile.blockNotifications
            strictMode = profile.strictMode
            allowEmergencyContacts = profile.allowEmergencyContacts
        }
    }
    
    private func saveProfile() {
        let profileToSave: BlockedProfile
        
        if let profile = profile {
            profileToSave = profile
        } else {
            profileToSave = BlockedProfile(
                name: name,
                icon: icon,
                colorHex: selectedColor.toHex() ?? "#007AFF"
            )
            modelContext.insert(profileToSave)
        }
        
        profileToSave.name = name
        profileToSave.icon = icon
        profileToSave.colorHex = selectedColor.toHex() ?? "#007AFF"
        
        profileToSave.isAppWhitelistMode = isAppWhitelistMode
        profileToSave.blockedApps = Array(blockedApps)
        profileToSave.allowedApps = Array(allowedApps)
        
        profileToSave.isWebsiteWhitelistMode = isWebsiteWhitelistMode
        profileToSave.blockedWebsites = Array(blockedWebsites)
        profileToSave.allowedWebsites = Array(allowedWebsites)
        
        profileToSave.blockNotifications = blockNotifications
        profileToSave.strictMode = strictMode
        profileToSave.allowEmergencyContacts = allowEmergencyContacts
        
        profileToSave.updatedAt = Date()
        
        do {
            try modelContext.save()
            dismiss()
        } catch {
            print("Failed to save profile: \(error)")
        }
    }
    
    private func loadDeepWorkPreset() {
        name = "Deep Work"
        icon = "brain.head.profile"
        selectedColor = Color(hex: "#5856D6")
        blockedWebsites = [
            "twitter.com", "x.com", "facebook.com",
            "instagram.com", "youtube.com", "reddit.com",
            "tiktok.com", "linkedin.com"
        ]
        strictMode = true
    }
    
    private func loadStudyPreset() {
        name = "Study Mode"
        icon = "book.fill"
        selectedColor = Color(hex: "#34C759")
        blockedWebsites = [
            "netflix.com", "twitch.tv", "discord.com",
            "spotify.com", "youtube.com", "reddit.com"
        ]
    }
    
    private func loadMeetingPreset() {
        name = "Meeting"
        icon = "video.fill"
        selectedColor = Color(hex: "#FF9500")
        allowEmergencyContacts = true
        blockedWebsites = [
            "facebook.com", "instagram.com", "twitter.com",
            "reddit.com", "youtube.com"
        ]
    }
}