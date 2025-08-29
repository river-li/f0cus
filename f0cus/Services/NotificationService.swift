//
//  NotificationService.swift
//  f0cus
//
//  Handles local notifications for focus sessions
//

import Foundation
import UserNotifications

@MainActor
class NotificationService {
    static let shared = NotificationService()
    
    private let notificationCenter = UNUserNotificationCenter.current()
    
    private init() {
        setupNotificationCategories()
    }
    
    // MARK: - Authorization
    
    func requestAuthorization() async throws {
        try await notificationCenter.requestAuthorization(options: [.alert, .sound, .badge])
    }
    
    func checkAuthorizationStatus() async -> UNAuthorizationStatus {
        let settings = await notificationCenter.notificationSettings()
        return settings.authorizationStatus
    }
    
    // MARK: - Notification Categories
    
    private func setupNotificationCategories() {
        // Extend session category
        let extendAction = UNNotificationAction(
            identifier: "EXTEND_SESSION",
            title: "Extend 15 min",
            options: []
        )
        
        let stopAction = UNNotificationAction(
            identifier: "STOP_SESSION",
            title: "End Session",
            options: [.destructive]
        )
        
        let sessionCategory = UNNotificationCategory(
            identifier: "SESSION_CATEGORY",
            actions: [extendAction, stopAction],
            intentIdentifiers: [],
            options: []
        )
        
        // Break reminder category
        let takeBreakAction = UNNotificationAction(
            identifier: "TAKE_BREAK",
            title: "Take 5 min break",
            options: []
        )
        
        let skipBreakAction = UNNotificationAction(
            identifier: "SKIP_BREAK",
            title: "Skip",
            options: []
        )
        
        let breakCategory = UNNotificationCategory(
            identifier: "BREAK_CATEGORY",
            actions: [takeBreakAction, skipBreakAction],
            intentIdentifiers: [],
            options: []
        )
        
        notificationCenter.setNotificationCategories([sessionCategory, breakCategory])
    }
    
    // MARK: - Session Notifications
    
    func scheduleSessionReminder(session: FocusSession, at date: Date) async {
        let content = UNMutableNotificationContent()
        content.title = "Focus Session Starting Soon"
        content.body = "Your '\(session.name)' session starts in 5 minutes"
        content.sound = .default
        content.categoryIdentifier = "SESSION_CATEGORY"
        
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: date.addingTimeInterval(-300)
            ),
            repeats: false
        )
        
        let request = UNNotificationRequest(
            identifier: "session_reminder_\(session.id)",
            content: content,
            trigger: trigger
        )
        
        try? await notificationCenter.add(request)
    }
    
    func schedule5MinuteWarning(at date: Date) async {
        let content = UNMutableNotificationContent()
        content.title = "5 Minutes Remaining"
        content.body = "Your focus session ends in 5 minutes"
        content.sound = .default
        content.categoryIdentifier = "SESSION_CATEGORY"
        
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute, .second],
                from: date
            ),
            repeats: false
        )
        
        let request = UNNotificationRequest(
            identifier: "5_minute_warning",
            content: content,
            trigger: trigger
        )
        
        try? await notificationCenter.add(request)
    }
    
    func scheduleSessionComplete(at date: Date) async {
        let content = UNMutableNotificationContent()
        content.title = "Session Complete!"
        content.body = "Great job! You've completed your focus session"
        content.sound = UNNotificationSound(named: UNNotificationSoundName("success.aiff"))
        content.categoryIdentifier = "SESSION_CATEGORY"
        
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute, .second],
                from: date
            ),
            repeats: false
        )
        
        let request = UNNotificationRequest(
            identifier: "session_complete",
            content: content,
            trigger: trigger
        )
        
        try? await notificationCenter.add(request)
    }
    
    func sendSessionComplete() async {
        let content = UNMutableNotificationContent()
        content.title = "Session Complete!"
        content.body = "Excellent work! You stayed focused for the entire session"
        content.sound = .default
        content.badge = 1
        
        let request = UNNotificationRequest(
            identifier: "session_complete_immediate",
            content: content,
            trigger: nil
        )
        
        try? await notificationCenter.add(request)
    }
    
    // MARK: - Break Notifications
    
    func scheduleBreakReminder(after minutes: Int) async {
        let content = UNMutableNotificationContent()
        content.title = "Time for a Break"
        content.body = "You've been focused for \(minutes) minutes. Take a short break!"
        content.sound = .default
        content.categoryIdentifier = "BREAK_CATEGORY"
        
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: TimeInterval(minutes * 60),
            repeats: false
        )
        
        let request = UNNotificationRequest(
            identifier: "break_reminder",
            content: content,
            trigger: trigger
        )
        
        try? await notificationCenter.add(request)
    }
    
    // MARK: - Achievement Notifications
    
    func sendAchievementNotification(title: String, body: String) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = UNNotificationSound(named: UNNotificationSoundName("achievement.aiff"))
        
        let request = UNNotificationRequest(
            identifier: "achievement_\(UUID().uuidString)",
            content: content,
            trigger: nil
        )
        
        try? await notificationCenter.add(request)
    }
    
    // MARK: - Utility Methods
    
    func cancelAllNotifications() async {
        notificationCenter.removeAllPendingNotificationRequests()
        notificationCenter.removeAllDeliveredNotifications()
    }
    
    func cancelNotification(with identifier: String) {
        notificationCenter.removePendingNotificationRequests(withIdentifiers: [identifier])
    }
    
    func clearBadge() async {
        try? await UNUserNotificationCenter.current().setBadgeCount(0)
    }
}