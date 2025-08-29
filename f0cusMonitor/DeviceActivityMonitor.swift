//
//  DeviceActivityMonitor.swift
//  f0cusMonitor
//
//  Device Activity Monitor Extension for f0cus app
//

import DeviceActivity
import ManagedSettings
import FamilyControls
import SwiftUI

class DeviceActivityMonitorExtension: DeviceActivityMonitor {
    let store = ManagedSettingsStore()
    
    // Called when a monitored activity interval starts
    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        
        // Apply shields when the monitoring period starts
        let selection = loadSavedSelection()
        applyShields(for: selection)
    }
    
    // Called when a monitored activity interval ends
    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        
        // Remove all shields when the monitoring period ends
        store.clearAllSettings()
        
        // Send completion notification
        scheduleCompletionNotification()
    }
    
    // Called when a usage threshold is reached
    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        
        switch event {
        case DeviceActivityEvent.Name("warningThreshold"):
            // 5-minute warning
            schedule5MinuteWarning()
            
        case DeviceActivityEvent.Name("sessionComplete"):
            // Session complete
            handleSessionCompletion()
            
        default:
            break
        }
    }
    
    // Called when the user selects a restricted application
    override func eventWillReachThresholdWarning(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventWillReachThresholdWarning(event, activity: activity)
        
        // Optionally show a warning before reaching the threshold
    }
    
    // MARK: - Helper Methods
    
    private func loadSavedSelection() -> FamilyActivitySelection {
        // Load the saved selection from shared container
        guard let sharedDefaults = UserDefaults(suiteName: "group.com.f0cus.shared"),
              let data = sharedDefaults.data(forKey: "savedSelection"),
              let selection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) else {
            return FamilyActivitySelection()
        }
        return selection
    }
    
    private func applyShields(for selection: FamilyActivitySelection) {
        // Apply application shields
        let applications = selection.applicationTokens
        let categories = selection.categoryTokens
        let webDomains = selection.webDomainTokens
        
        store.shield.applications = applications.isEmpty ? nil : applications
        store.shield.applicationCategories = categories.isEmpty ? nil : .specific(categories)
        store.shield.webDomains = webDomains.isEmpty ? nil : webDomains
        
        // Configure shield appearance
        store.shield.backgroundBlurStyle = .systemMaterial
    }
    
    private func schedule5MinuteWarning() {
        // Create a local notification for 5-minute warning
        let content = UNMutableNotificationContent()
        content.title = "5 Minutes Remaining"
        content.body = "Your focus session will end in 5 minutes"
        content.sound = .default
        
        let request = UNNotificationRequest(
            identifier: "5_minute_warning_\(Date().timeIntervalSince1970)",
            content: content,
            trigger: nil
        )
        
        UNUserNotificationCenter.current().add(request)
    }
    
    private func handleSessionCompletion() {
        // Clear all shields
        store.clearAllSettings()
        
        // Update session state in shared container
        if let sharedDefaults = UserDefaults(suiteName: "group.com.f0cus.shared") {
            sharedDefaults.set(false, forKey: "isSessionActive")
            sharedDefaults.set(Date(), forKey: "lastSessionEndTime")
        }
        
        // Send completion notification
        scheduleCompletionNotification()
    }
    
    private func scheduleCompletionNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Focus Session Complete!"
        content.body = "Great job staying focused! You've completed your session."
        content.sound = UNNotificationSound(named: UNNotificationSoundName("success.aiff"))
        content.badge = 1
        
        let request = UNNotificationRequest(
            identifier: "session_complete_\(Date().timeIntervalSince1970)",
            content: content,
            trigger: nil
        )
        
        UNUserNotificationCenter.current().add(request)
    }
}

// MARK: - Shield Configuration Extension

extension ManagedSettingsStore {
    func configureShield(with configuration: ShieldConfiguration) {
        shield.primaryButtonLabel = configuration.primaryButtonLabel
        shield.secondaryButtonLabel = configuration.secondaryButtonLabel
    }
}

struct ShieldConfiguration {
    let primaryButtonLabel: String?
    let secondaryButtonLabel: String?
    
    static let `default` = ShieldConfiguration(
        primaryButtonLabel: "Request Access",
        secondaryButtonLabel: "Not Now"
    )
    
    static let strict = ShieldConfiguration(
        primaryButtonLabel: nil,
        secondaryButtonLabel: nil
    )
}