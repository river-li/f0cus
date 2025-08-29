//
//  FocusEvent.swift
//  f0cus
//
//  Calendar event model for scheduled focus sessions
//

import Foundation
import SwiftData

@Model
final class FocusEvent {
    var id: UUID
    var title: String
    var startDate: Date
    var endDate: Date
    var isAllDay: Bool
    var color: String // Hex color
    
    // App management
    var blockedApps: [String] // Bundle IDs of blocked apps
    var allowedApps: [String] // Bundle IDs of allowed apps (whitelist mode)
    var isWhitelistMode: Bool // If true, only allowedApps can run
    
    // Website management
    var blockedWebsites: [String] // Domain names to block
    var allowedWebsites: [String] // Domain names to allow (whitelist mode)
    var isWebsiteWhitelistMode: Bool
    
    // Recurrence
    var recurrenceRule: RecurrenceRule?
    var isRecurring: Bool
    
    // Settings
    var isEnabled: Bool
    var notes: String?
    var reminder: Int? // Minutes before event
    
    var createdAt: Date
    var updatedAt: Date
    
    init(
        title: String,
        startDate: Date,
        endDate: Date,
        isAllDay: Bool = false
    ) {
        self.id = UUID()
        self.title = title
        self.startDate = startDate
        self.endDate = endDate
        self.isAllDay = isAllDay
        self.color = "#007AFF"
        self.blockedApps = []
        self.allowedApps = []
        self.isWhitelistMode = false
        self.blockedWebsites = []
        self.allowedWebsites = []
        self.isWebsiteWhitelistMode = false
        self.isRecurring = false
        self.isEnabled = true
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    var duration: TimeInterval {
        endDate.timeIntervalSince(startDate)
    }
    
    func isActive(at date: Date = Date()) -> Bool {
        return isEnabled && date >= startDate && date <= endDate
    }
    
    func updateApps(blocked: [String], allowed: [String], whitelistMode: Bool) {
        self.blockedApps = blocked
        self.allowedApps = allowed
        self.isWhitelistMode = whitelistMode
        self.updatedAt = Date()
    }
}

@Model
final class RecurrenceRule {
    var frequency: RecurrenceFrequency
    var interval: Int // Every N days/weeks/months
    var endDate: Date?
    var occurrenceCount: Int?
    var daysOfWeek: [Int]? // For weekly recurrence (1=Sunday, 7=Saturday)
    var dayOfMonth: Int? // For monthly recurrence
    
    init(frequency: RecurrenceFrequency, interval: Int = 1) {
        self.frequency = frequency
        self.interval = interval
    }
}

enum RecurrenceFrequency: String, Codable, CaseIterable {
    case daily = "Daily"
    case weekly = "Weekly"
    case monthly = "Monthly"
    case yearly = "Yearly"
}