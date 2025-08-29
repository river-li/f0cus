//
//  FocusSession.swift
//  f0cus
//
//  Focus session data model for managing blocking periods
//

import Foundation
import SwiftData

@Model
final class FocusSession {
    var id: UUID
    var name: String
    var duration: TimeInterval
    var scheduledStart: Date?
    var actualStartTime: Date?
    var actualEndTime: Date?
    var isRecurring: Bool
    var recurringDays: [Int] // 1 = Sunday, 7 = Saturday
    var isActive: Bool
    var isPaused: Bool
    var pausedTime: TimeInterval
    
    // Store the selection as data since FamilyActivitySelection isn't directly persistable
    var selectionData: Data?
    
    // Linked profile for reusable configurations
    var profileID: UUID?
    
    var createdAt: Date
    var updatedAt: Date
    
    init(
        name: String,
        duration: TimeInterval,
        scheduledStart: Date? = nil,
        isRecurring: Bool = false,
        recurringDays: [Int] = []
    ) {
        self.id = UUID()
        self.name = name
        self.duration = duration
        self.scheduledStart = scheduledStart
        self.isRecurring = isRecurring
        self.recurringDays = recurringDays
        self.isActive = false
        self.isPaused = false
        self.pausedTime = 0
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    var endTime: Date? {
        guard let start = actualStartTime ?? scheduledStart else { return nil }
        return start.addingTimeInterval(duration)
    }
    
    var remainingTime: TimeInterval {
        guard isActive, let endTime = endTime else { return 0 }
        let remaining = endTime.timeIntervalSinceNow - pausedTime
        return max(0, remaining)
    }
    
    var progress: Double {
        guard duration > 0 else { return 0 }
        let elapsed = duration - remainingTime
        return min(1.0, max(0, elapsed / duration))
    }
}

// Extension to handle AppSelection conversion
extension FocusSession {
    var activitySelection: AppSelection? {
        get {
            guard let data = selectionData else { return nil }
            return try? JSONDecoder().decode(AppSelection.self, from: data)
        }
        set {
            selectionData = try? JSONEncoder().encode(newValue)
            updatedAt = Date()
        }
    }
    
    func start() {
        isActive = true
        actualStartTime = Date()
        isPaused = false
        pausedTime = 0
        updatedAt = Date()
    }
    
    func pause() {
        guard isActive && !isPaused else { return }
        isPaused = true
        updatedAt = Date()
    }
    
    func resume() {
        guard isActive && isPaused else { return }
        isPaused = false
        updatedAt = Date()
    }
    
    func stop() {
        isActive = false
        isPaused = false
        actualEndTime = Date()
        updatedAt = Date()
    }
}