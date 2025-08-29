//
//  CalendarEventMonitor.swift
//  f0cus
//
//  Service to monitor and activate calendar events
//

import Foundation
import SwiftData
import Combine
import UserNotifications

@MainActor
class CalendarEventMonitor: ObservableObject {
    @Published var activeEvent: FocusEvent?
    @Published var isEventActive = false
    
    private let blockingService = MacOSBlockingService.shared
    private var timer: Timer?
    private var modelContext: ModelContext?
    
    init() {
        startMonitoring()
    }
    
    func setModelContext(_ context: ModelContext) {
        self.modelContext = context
    }
    
    private func startMonitoring() {
        // Check every minute for active events
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { _ in
            Task { @MainActor in
                self.checkForActiveEvents()
            }
        }
        
        // Initial check
        checkForActiveEvents()
    }
    
    private func checkForActiveEvents() {
        guard let context = modelContext else { return }
        
        let now = Date()
        let descriptor = FetchDescriptor<FocusEvent>(
            predicate: #Predicate { event in
                event.isEnabled &&
                event.startDate <= now &&
                event.endDate >= now
            }
        )
        
        do {
            let activeEvents = try context.fetch(descriptor)
            
            if let event = activeEvents.first {
                if activeEvent?.id != event.id {
                    // New event became active
                    activateEvent(event)
                }
            } else if activeEvent != nil {
                // No active event, deactivate current
                deactivateEvent()
            }
        } catch {
            print("Failed to fetch active events: \(error)")
        }
    }
    
    private func activateEvent(_ event: FocusEvent) {
        activeEvent = event
        isEventActive = true
        
        // Handle app blocking
        if event.isWhitelistMode {
            // Whitelist mode: block everything except allowed apps
            blockingService.startAppMonitoring(blockedAppIdentifiers: getAllAppsExcept(event.allowedApps))
        } else {
            // Blacklist mode: block selected apps
            blockingService.startAppMonitoring(blockedAppIdentifiers: Set(event.blockedApps))
        }
        
        // Handle website blocking
        if event.isWebsiteWhitelistMode {
            // For whitelist mode, we block all except allowed
            // This is complex for websites, so for now just block the specified list
            blockingService.startWebsiteBlocking(websites: Set(event.blockedWebsites))
        } else {
            blockingService.startWebsiteBlocking(websites: Set(event.blockedWebsites))
        }
        
        // Send notification
        Task {
            await NotificationService.shared.sendEventStartNotification(event: event)
        }
    }
    
    private func deactivateEvent() {
        if let event = activeEvent {
            // Send completion notification
            Task {
                await NotificationService.shared.sendEventEndNotification(event: event)
            }
        }
        
        activeEvent = nil
        isEventActive = false
        blockingService.stopAppMonitoring()
        blockingService.stopWebsiteBlocking()
    }
    
    private func getAllAppsExcept(_ allowedApps: [String]) -> Set<String> {
        // Get all installed apps and exclude the allowed ones
        var allApps = Set<String>()
        
        let fileManager = FileManager.default
        let appPaths = [
            "/Applications",
            "/System/Applications",
            "~/Applications".expandingTildeInPath
        ]
        
        for path in appPaths {
            if let appURLs = try? fileManager.contentsOfDirectory(
                at: URL(fileURLWithPath: path),
                includingPropertiesForKeys: nil,
                options: .skipsHiddenFiles
            ) {
                for appURL in appURLs where appURL.pathExtension == "app" {
                    if let bundle = Bundle(url: appURL),
                       let bundleId = bundle.bundleIdentifier,
                       !allowedApps.contains(bundleId) {
                        allApps.insert(bundleId)
                    }
                }
            }
        }
        
        return allApps
    }
    
    deinit {
        timer?.invalidate()
    }
}

// MARK: - Notification Extensions

extension NotificationService {
    func sendEventStartNotification(event: FocusEvent) async {
        let content = UNMutableNotificationContent()
        content.title = "Focus Session Started"
        content.body = "\(event.title) is now active. Stay focused!"
        content.sound = .default
        
        let request = UNNotificationRequest(
            identifier: "event_start_\(event.id)",
            content: content,
            trigger: nil
        )
        
        try? await UNUserNotificationCenter.current().add(request)
    }
    
    func sendEventEndNotification(event: FocusEvent) async {
        let content = UNMutableNotificationContent()
        content.title = "Focus Session Ended"
        content.body = "\(event.title) has ended. Great job staying focused!"
        content.sound = .default
        
        let request = UNNotificationRequest(
            identifier: "event_end_\(event.id)",
            content: content,
            trigger: nil
        )
        
        try? await UNUserNotificationCenter.current().add(request)
    }
}