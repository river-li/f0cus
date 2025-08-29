//
//  FocusSessionManager.swift
//  f0cus
//
//  Manages focus session lifecycle and coordination
//

import Foundation
import SwiftUI
import SwiftData
import Combine

@MainActor
class FocusSessionManager: ObservableObject {
    @Published var currentSession: FocusSession?
    @Published var isSessionActive = false
    @Published var remainingTime: TimeInterval = 0
    @Published var sessionProgress: Double = 0
    @Published var selectedApps = AppSelection()
    @Published var showingAppPicker = false
    
    private let blockingService = MacOSBlockingService.shared
    private var timer: Timer?
    private var modelContext: ModelContext?
    
    init() {
        setupTimer()
    }
    
    func setModelContext(_ context: ModelContext) {
        self.modelContext = context
    }
    
    // MARK: - Session Management
    
    func startSession(_ session: FocusSession) async throws {
        guard blockingService.isAuthorized else {
            throw FocusSessionError.notAuthorized
        }
        
        // Stop any existing session
        if let current = currentSession, current.isActive {
            await stopSession()
        }
        
        // Start new session
        session.start()
        currentSession = session
        isSessionActive = true
        
        // Apply restrictions
        if let selection = session.activitySelection {
            blockingService.startAppMonitoring(blockedAppIdentifiers: selection.applicationIdentifiers)
            blockingService.startWebsiteBlocking(websites: selection.websiteDomains)
        }
        
        // Save to database
        saveSession(session)
        
        // Schedule notifications
        await scheduleNotifications(for: session)
    }
    
    func pauseSession() {
        guard let session = currentSession, session.isActive else { return }
        
        session.pause()
        saveSession(session)
        
        // Temporarily remove restrictions
        blockingService.stopAppMonitoring()
        blockingService.stopWebsiteBlocking()
    }
    
    func resumeSession() async throws {
        guard let session = currentSession, session.isActive && session.isPaused else { return }
        
        session.resume()
        saveSession(session)
        
        // Re-apply restrictions
        if let selection = session.activitySelection {
            blockingService.startAppMonitoring(blockedAppIdentifiers: selection.applicationIdentifiers)
            blockingService.startWebsiteBlocking(websites: selection.websiteDomains)
        }
    }
    
    func stopSession() async {
        guard let session = currentSession else { return }
        
        session.stop()
        isSessionActive = false
        
        // Remove all restrictions
        blockingService.stopAppMonitoring()
        blockingService.stopWebsiteBlocking()
        
        // Create history entry
        if let context = modelContext {
            let history = SessionHistory(from: session)
            context.insert(history)
        }
        
        saveSession(session)
        currentSession = nil
        
        // Clear notifications
        await NotificationService.shared.cancelAllNotifications()
    }
    
    func extendSession(by minutes: Int) {
        guard let session = currentSession, session.isActive else { return }
        
        session.duration += TimeInterval(minutes * 60)
        saveSession(session)
        
        // Reschedule notifications
        Task {
            await scheduleNotifications(for: session)
        }
    }
    
    // MARK: - Quick Sessions
    
    func startQuickSession(duration: TimeInterval, profile: BlockedProfile? = nil) async throws {
        let session = FocusSession(
            name: profile?.name ?? "Quick Focus",
            duration: duration
        )
        
        if let profile = profile {
            // Copy profile settings to session
            session.activitySelection = AppSelection(
                apps: Set(profile.isAppWhitelistMode ? profile.allowedApps : profile.blockedApps),
                websites: Set(profile.isWebsiteWhitelistMode ? profile.allowedWebsites : profile.blockedWebsites)
            )
            session.profileID = profile.id
            profile.recordUsage()
        } else {
            session.activitySelection = selectedApps
        }
        
        try await startSession(session)
    }
    
    // MARK: - Timer Management
    
    private func setupTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            Task { @MainActor in
                self.updateSessionStatus()
            }
        }
    }
    
    private func updateSessionStatus() {
        guard let session = currentSession, session.isActive else {
            remainingTime = 0
            sessionProgress = 0
            return
        }
        
        if !session.isPaused {
            remainingTime = session.remainingTime
            sessionProgress = session.progress
            
            // Check if session completed
            if remainingTime <= 0 {
                Task {
                    await stopSession()
                    await NotificationService.shared.sendSessionComplete()
                }
            }
        }
    }
    
    // MARK: - Persistence
    
    private func saveSession(_ session: FocusSession) {
        guard let context = modelContext else { return }
        
        if context.model(for: session.id) == nil {
            context.insert(session)
        }
        
        do {
            try context.save()
        } catch {
            print("Failed to save session: \(error)")
        }
    }
    
    func loadActiveSessions() {
        guard let context = modelContext else { return }
        
        let descriptor = FetchDescriptor<FocusSession>(
            predicate: #Predicate { $0.isActive == true }
        )
        
        if let sessions = try? context.fetch(descriptor),
           let activeSession = sessions.first {
            currentSession = activeSession
            isSessionActive = true
        }
    }
    
    // MARK: - Scheduling
    
    func scheduleSession(_ session: FocusSession, at date: Date) {
        // Create a task to start the session at the scheduled time
        let timeInterval = date.timeIntervalSinceNow
        
        if timeInterval > 0 {
            Task {
                try? await Task.sleep(nanoseconds: UInt64(timeInterval * 1_000_000_000))
                try? await startSession(session)
            }
            
            // Schedule a notification
            Task {
                await NotificationService.shared.scheduleSessionReminder(
                    session: session,
                    at: date
                )
            }
        }
    }
    
    private func scheduleNotifications(for session: FocusSession) async {
        guard let endTime = session.endTime else { return }
        
        // 5-minute warning
        let warningTime = endTime.addingTimeInterval(-300)
        if warningTime > Date() {
            await NotificationService.shared.schedule5MinuteWarning(at: warningTime)
        }
        
        // Session complete
        await NotificationService.shared.scheduleSessionComplete(at: endTime)
    }
    
    // MARK: - Emergency Override
    
    func requestEmergencyStop() async -> Bool {
        let result = await blockingService.requestEmergencyOverride(
            reason: "Emergency stop requested"
        )
        
        if result {
            await stopSession()
        }
        
        return result
    }
}

// MARK: - Errors

enum FocusSessionError: LocalizedError {
    case notAuthorized
    case sessionAlreadyActive
    case noActiveSession
    case saveFailed
    
    var errorDescription: String? {
        switch self {
        case .notAuthorized:
            return "Screen Time permissions required to start session."
        case .sessionAlreadyActive:
            return "A session is already active."
        case .noActiveSession:
            return "No active session to perform this action."
        case .saveFailed:
            return "Failed to save session data."
        }
    }
}