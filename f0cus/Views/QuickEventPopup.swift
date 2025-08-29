//
//  QuickEventPopup.swift
//  f0cus
//
//  Quick event creation popup for calendar time selection
//

import SwiftUI
import SwiftData

struct QuickEventPopup: View {
    @Binding var isPresented: Bool
    let initialStartTime: Date
    let initialEndTime: Date
    let onSave: (Date, Date, BlockedProfile?) -> Void
    let onExpand: () -> Void
    
    @State private var eventTitle = "Focus Session"
    @State private var startTime: Date
    @State private var endTime: Date
    @State private var selectedProfile: BlockedProfile?
    @State private var showProfilePicker = false
    
    @Query private var profiles: [BlockedProfile]
    @Environment(\.colorScheme) var colorScheme
    
    init(isPresented: Binding<Bool>, 
         initialStartTime: Date, 
         initialEndTime: Date,
         onSave: @escaping (Date, Date, BlockedProfile?) -> Void,
         onExpand: @escaping () -> Void) {
        self._isPresented = isPresented
        self.initialStartTime = initialStartTime
        self.initialEndTime = initialEndTime
        self.onSave = onSave
        self.onExpand = onExpand
        self._startTime = State(initialValue: initialStartTime)
        self._endTime = State(initialValue: initialEndTime)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("New Focus Session")
                    .font(.headline)
                
                Spacer()
                
                // Expand button
                Button(action: {
                    onExpand()
                    isPresented = false
                }) {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .help("Expand to full editor")
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))
            
            Divider()
            
            // Content
            VStack(spacing: 16) {
                // Title field
                TextField("Session Name", text: $eventTitle)
                    .textFieldStyle(.roundedBorder)
                
                // Time selection
                VStack(alignment: .leading, spacing: 12) {
                    // Start time
                    HStack {
                        Label("Start", systemImage: "play.circle")
                            .frame(width: 80, alignment: .leading)
                        
                        DatePicker("", selection: $startTime, displayedComponents: [.hourAndMinute])
                            .labelsHidden()
                            .onChange(of: startTime) { oldValue, newValue in
                                // Ensure end time is after start time
                                if endTime <= newValue {
                                    endTime = newValue.addingTimeInterval(1800) // Add 30 minutes
                                }
                            }
                        
                        Spacer()
                    }
                    
                    // End time
                    HStack {
                        Label("End", systemImage: "stop.circle")
                            .frame(width: 80, alignment: .leading)
                        
                        DatePicker("", selection: $endTime, displayedComponents: [.hourAndMinute])
                            .labelsHidden()
                            .onChange(of: endTime) { oldValue, newValue in
                                // Ensure end time is after start time
                                if newValue <= startTime {
                                    startTime = newValue.addingTimeInterval(-1800) // Subtract 30 minutes
                                }
                            }
                        
                        Spacer()
                    }
                    
                    // Duration display
                    HStack {
                        Label("Duration", systemImage: "clock")
                            .frame(width: 80, alignment: .leading)
                        
                        Text(formatDuration(endTime.timeIntervalSince(startTime)))
                            .foregroundColor(.secondary)
                        
                        Spacer()
                    }
                }
                
                Divider()
                
                // Profile selection
                VStack(alignment: .leading, spacing: 8) {
                    Text("Focus Profile")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    if let profile = selectedProfile {
                        HStack {
                            Image(systemName: profile.icon)
                                .foregroundColor(Color(hex: profile.colorHex))
                            Text(profile.name)
                                .fontWeight(.medium)
                            
                            Spacer()
                            
                            Button("Change") {
                                showProfilePicker = true
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color(hex: profile.colorHex).opacity(0.1))
                        .cornerRadius(8)
                    } else {
                        Button(action: { showProfilePicker = true }) {
                            HStack {
                                Image(systemName: "plus.circle")
                                Text("Select Profile (Optional)")
                                Spacer()
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                        }
                        .buttonStyle(.bordered)
                    }
                }
                
                // Quick profile suggestions
                if !profiles.isEmpty && selectedProfile == nil {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(profiles.prefix(4)) { profile in
                                Button(action: { selectedProfile = profile }) {
                                    HStack(spacing: 4) {
                                        Image(systemName: profile.icon)
                                            .font(.caption)
                                        Text(profile.name)
                                            .font(.caption)
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color(hex: profile.colorHex).opacity(0.2))
                                    .foregroundColor(Color(hex: profile.colorHex))
                                    .cornerRadius(12)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding()
            
            Divider()
            
            // Actions
            HStack {
                Button("Discard") {
                    isPresented = false
                }
                .buttonStyle(.bordered)
                .keyboardShortcut(.escape)
                
                Spacer()
                
                Button("Save") {
                    onSave(startTime, endTime, selectedProfile)
                    isPresented = false
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.return)
            }
            .padding()
        }
        .frame(width: 400)
        .background(Color(NSColor.windowBackgroundColor))
        .cornerRadius(12)
        .shadow(radius: 20)
        .sheet(isPresented: $showProfilePicker) {
            ProfilePickerSheet(
                profiles: profiles,
                selectedProfile: $selectedProfile
            )
        }
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        
        if hours > 0 && minutes > 0 {
            return "\(hours)h \(minutes)m"
        } else if hours > 0 {
            return "\(hours) hour\(hours > 1 ? "s" : "")"
        } else {
            return "\(minutes) minutes"
        }
    }
}

struct ProfilePickerSheet: View {
    let profiles: [BlockedProfile]
    @Binding var selectedProfile: BlockedProfile?
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            List(profiles) { profile in
                HStack {
                    Image(systemName: profile.icon)
                        .font(.title2)
                        .foregroundColor(Color(hex: profile.colorHex))
                        .frame(width: 30)
                    
                    VStack(alignment: .leading) {
                        Text(profile.name)
                            .font(.headline)
                        HStack {
                            Text("\(profile.blockedApps.count) apps")
                            Text("•")
                            Text("\(profile.blockedWebsites.count) sites")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    if selectedProfile?.id == profile.id {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.accentColor)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    selectedProfile = profile
                    dismiss()
                }
            }
            .navigationTitle("Select Profile")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Clear") {
                        selectedProfile = nil
                        dismiss()
                    }
                    .disabled(selectedProfile == nil)
                }
            }
        }
        .frame(width: 350, height: 400)
    }
}

#Preview {
    @Previewable @State var isPresented = true
    
    return QuickEventPopup(
        isPresented: $isPresented,
        initialStartTime: Date(),
        initialEndTime: Date().addingTimeInterval(3600),
        onSave: { _, _, _ in },
        onExpand: { }
    )
    .frame(width: 400, height: 600)
}