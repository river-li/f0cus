//
//  DashboardView.swift
//  f0cus
//
//  Main dashboard showing active sessions and quick actions
//

import SwiftUI
import SwiftData

struct DashboardView: View {
    @StateObject private var sessionManager = FocusSessionManager()
    @StateObject private var blockingService = MacOSBlockingService.shared
    @Query private var profiles: [BlockedProfile]
    @Query(sort: \FocusSession.createdAt, order: .reverse) private var recentSessions: [FocusSession]
    
    @State private var showingSessionSetup = false
    @State private var showingProfilePicker = false
    @State private var selectedQuickDuration: TimeInterval?
    @State private var selectedProfile: BlockedProfile?
    @State private var isConfiguring = false
    
    private let quickDurations: [(String, TimeInterval)] = [
        ("15 min", 15 * 60),
        ("30 min", 30 * 60),
        ("45 min", 45 * 60),
        ("1 hour", 60 * 60),
        ("2 hours", 120 * 60)
    ]
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Authorization Status Card (not needed for macOS)
                    // macOS doesn't require special authorization
                    
                    // Active Session Card
                    if sessionManager.isSessionActive {
                        ActiveSessionCard(sessionManager: sessionManager)
                    } else if isConfiguring {
                        QuickFocusConfigView(
                            duration: selectedQuickDuration ?? 1800,
                            profile: selectedProfile,
                            profiles: profiles,
                            onStart: startConfiguredSession,
                            onCancel: cancelConfiguration
                        )
                    } else {
                        QuickStartSection(
                            quickDurations: quickDurations,
                            onQuickStart: handleQuickStart,
                            onCustomSession: { showingSessionSetup = true }
                        )
                    }
                    
                    // Profile Section
                    if !profiles.isEmpty {
                        ProfileSection(
                            profiles: profiles,
                            onSelectProfile: handleProfileSelection
                        )
                    }
                    
                    // Recent Sessions
                    if !recentSessions.isEmpty {
                        RecentSessionsSection(sessions: recentSessions)
                    }
                }
                .padding()
            }
            .navigationTitle("F0cus")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: { showingSessionSetup = true }) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                    }
                }
            }
            .sheet(isPresented: $showingSessionSetup) {
                SessionSetupView(sessionManager: sessionManager)
            }
            .sheet(isPresented: $showingProfilePicker) {
                ProfilePickerView(
                    profiles: profiles,
                    selectedDuration: selectedQuickDuration ?? 1800,
                    sessionManager: sessionManager
                )
            }
        }
        .onAppear {
            sessionManager.loadActiveSessions()
        }
    }
    
    private func handleQuickStart(duration: TimeInterval) {
        selectedQuickDuration = duration
        selectedProfile = nil
        isConfiguring = true
    }
    
    private func handleProfileSelection(_ profile: BlockedProfile) {
        selectedProfile = profile
        selectedQuickDuration = 1800 // Default 30 minutes
        isConfiguring = true
    }
    
    private func startConfiguredSession() {
        Task {
            try? await sessionManager.startQuickSession(
                duration: selectedQuickDuration ?? 1800,
                profile: selectedProfile
            )
            isConfiguring = false
            selectedQuickDuration = nil
            selectedProfile = nil
        }
    }
    
    private func cancelConfiguration() {
        isConfiguring = false
        selectedQuickDuration = nil
        selectedProfile = nil
    }
}


// MARK: - Active Session Card

struct ActiveSessionCard: View {
    @ObservedObject var sessionManager: FocusSessionManager
    @State private var showingStopConfirmation = false
    
    var body: some View {
        VStack(spacing: 16) {
            // Timer Display
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.2), lineWidth: 10)
                
                Circle()
                    .trim(from: 0, to: sessionManager.sessionProgress)
                    .stroke(
                        LinearGradient(
                            colors: [.blue, .purple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1), value: sessionManager.sessionProgress)
                
                VStack {
                    Text(formatTime(sessionManager.remainingTime))
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                    
                    if let session = sessionManager.currentSession {
                        Text(session.name)
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .frame(width: 200, height: 200)
            
            // Control Buttons
            HStack(spacing: 20) {
                if sessionManager.currentSession?.isPaused == true {
                    Button(action: resumeSession) {
                        Label("Resume", systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button(action: pauseSession) {
                        Label("Pause", systemImage: "pause.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                
                Button(action: { showingStopConfirmation = true }) {
                    Label("Stop", systemImage: "stop.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .foregroundColor(.red)
            }
            
            // Extend Button
            HStack {
                Button(action: { extendSession(15) }) {
                    Text("+15 min")
                }
                .buttonStyle(.bordered)
                
                Button(action: { extendSession(30) }) {
                    Text("+30 min")
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(20)
        .alert("Stop Session?", isPresented: $showingStopConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Stop", role: .destructive) {
                Task {
                    await sessionManager.stopSession()
                }
            }
        } message: {
            Text("Are you sure you want to end your focus session early?")
        }
    }
    
    private func formatTime(_ timeInterval: TimeInterval) -> String {
        let minutes = Int(timeInterval) / 60
        let seconds = Int(timeInterval) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    private func pauseSession() {
        sessionManager.pauseSession()
    }
    
    private func resumeSession() {
        Task {
            try? await sessionManager.resumeSession()
        }
    }
    
    private func extendSession(_ minutes: Int) {
        sessionManager.extendSession(by: minutes)
    }
}

// MARK: - Quick Focus Config View

struct QuickFocusConfigView: View {
    let duration: TimeInterval
    let profile: BlockedProfile?
    let profiles: [BlockedProfile]
    let onStart: () -> Void
    let onCancel: () -> Void
    
    @State private var selectedProfile: BlockedProfile?
    @State private var showingProfiles = false
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Quick Focus")
                .font(.headline)
            
            // Selected configuration summary
            HStack(spacing: 20) {
                // Duration
                VStack {
                    Text(formatDuration(duration))
                        .font(.title2)
                        .fontWeight(.bold)
                    Text("Duration")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Divider()
                    .frame(height: 40)
                
                // Profile
                VStack {
                    if let profile = selectedProfile ?? profile {
                        HStack {
                            Image(systemName: profile.icon)
                                .foregroundColor(Color(hex: profile.colorHex))
                            Text(profile.name)
                        }
                        .font(.title3)
                    } else {
                        Text("No Profile")
                            .font(.title3)
                            .foregroundColor(.secondary)
                    }
                    Text("Profile")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Actions
                HStack(spacing: 12) {
                    Button(action: { showingProfiles = true }) {
                        Image(systemName: "person.circle")
                    }
                    .buttonStyle(.bordered)
                    
                    Button(action: onStart) {
                        Label("Start", systemImage: "play.fill")
                            .frame(minWidth: 100)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    
                    Button(action: onCancel) {
                        Image(systemName: "xmark.circle")
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding()
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
        .onAppear {
            selectedProfile = profile
        }
        .sheet(isPresented: $showingProfiles) {
            ProfileSelectorSheet(
                profiles: profiles,
                selectedProfile: $selectedProfile
            )
        }
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes) min"
        }
    }
}

struct ProfileSelectorSheet: View {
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
                        .frame(width: 40)
                    
                    VStack(alignment: .leading) {
                        Text(profile.name)
                            .font(.headline)
                        Text("\(profile.blockedApps.count) apps, \(profile.blockedWebsites.count) websites")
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
                }
            }
        }
        .frame(width: 400, height: 500)
    }
}

// MARK: - Quick Start Section

struct QuickStartSection: View {
    let quickDurations: [(String, TimeInterval)]
    let onQuickStart: (TimeInterval) -> Void
    let onCustomSession: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Start")
                .font(.headline)
            
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 12) {
                ForEach(quickDurations, id: \.1) { duration in
                    Button(action: { onQuickStart(duration.1) }) {
                        Text(duration.0)
                            .font(.subheadline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.bordered)
                }
                
                Button(action: onCustomSession) {
                    Text("Custom")
                        .font(.subheadline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
    }
}

// MARK: - Profile Section

struct ProfileSection: View {
    let profiles: [BlockedProfile]
    let onSelectProfile: (BlockedProfile) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Focus Profiles")
                    .font(.headline)
                Spacer()
                NavigationLink(destination: ProfilesListView()) {
                    HStack(spacing: 4) {
                        Text("See All")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        Image(systemName: "chevron.right")
                            .font(.caption)
                    }
                    .foregroundColor(.accentColor)
                }
                .buttonStyle(.plain)
            }
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(profiles.prefix(4)) { profile in
                        ProfileCard(profile: profile) {
                            onSelectProfile(profile)
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
    }
}

struct ProfileCard: View {
    let profile: BlockedProfile
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: profile.icon)
                    .font(.title2)
                    .foregroundColor(Color(hex: profile.colorHex))
                
                Text(profile.name)
                    .font(.caption)
                    .lineLimit(1)
            }
            .frame(width: 80, height: 80)
            .background(Color(hex: profile.colorHex).opacity(0.1))
            .cornerRadius(12)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Recent Sessions

struct RecentSessionsSection: View {
    let sessions: [FocusSession]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent Sessions")
                    .font(.headline)
                Spacer()
                NavigationLink(destination: SessionHistoryView()) {
                    Text("History")
                        .font(.caption)
                        .foregroundColor(.accentColor)
                }
            }
            
            ForEach(sessions.prefix(3)) { session in
                HStack {
                    VStack(alignment: .leading) {
                        Text(session.name)
                            .font(.subheadline)
                        Text(formatDate(session.createdAt))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    Text(formatDuration(session.duration))
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.accentColor.opacity(0.1))
                        .cornerRadius(6)
                }
                .padding(.vertical, 4)
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration / 60)
        if minutes < 60 {
            return "\(minutes) min"
        } else {
            let hours = minutes / 60
            let remainingMinutes = minutes % 60
            if remainingMinutes == 0 {
                return "\(hours) hr"
            } else {
                return "\(hours)h \(remainingMinutes)m"
            }
        }
    }
}

// MARK: - Stats Overview

struct StatsOverviewCard: View {
    @Query private var history: [SessionHistory]
    @Environment(\.modelContext) private var modelContext
    
    private var todayStats: DailyStats {
        SessionHistory.dailyStats(for: Date(), in: modelContext)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Today's Stats")
                .font(.headline)
            
            HStack(spacing: 16) {
                StatItem(
                    icon: "clock.fill",
                    value: formatTime(todayStats.totalFocusTime),
                    label: "Total Focus"
                )
                
                StatItem(
                    icon: "checkmark.circle.fill",
                    value: "\(todayStats.sessionsCompleted)",
                    label: "Completed"
                )
                
                StatItem(
                    icon: "star.fill",
                    value: String(format: "%.0f%%", todayStats.averageProductivityScore),
                    label: "Productivity"
                )
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
    }
    
    private func formatTime(_ timeInterval: TimeInterval) -> String {
        let hours = Int(timeInterval) / 3600
        let minutes = (Int(timeInterval) % 3600) / 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes) min"
        }
    }
}

struct StatItem: View {
    let icon: String
    let value: String
    let label: String
    
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(.accentColor)
            Text(value)
                .font(.headline)
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Helper Extensions

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}