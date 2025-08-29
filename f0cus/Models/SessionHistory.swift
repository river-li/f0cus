//
//  SessionHistory.swift
//  f0cus
//
//  Track completed focus sessions for analytics
//

import Foundation
import SwiftData

@Model
final class SessionHistory {
    var id: UUID
    var sessionName: String
    var profileName: String?
    var startTime: Date
    var endTime: Date
    var plannedDuration: TimeInterval
    var actualDuration: TimeInterval
    var wasCompleted: Bool
    var interruptionCount: Int
    var pauseCount: Int
    var totalPausedTime: TimeInterval
    
    // Analytics
    var blockedAppAttempts: Int
    var blockedWebsiteAttempts: Int
    var productivityScore: Double // 0-100
    
    init(from session: FocusSession) {
        self.id = UUID()
        self.sessionName = session.name
        self.profileName = nil
        let startTime = session.actualStartTime ?? Date()
        let endTime = session.actualEndTime ?? Date()
        self.startTime = startTime
        self.endTime = endTime
        self.plannedDuration = session.duration
        let actualDuration = endTime.timeIntervalSince(startTime)
        self.actualDuration = actualDuration
        self.wasCompleted = actualDuration >= session.duration * 0.95 // 95% completion threshold
        self.interruptionCount = 0
        self.pauseCount = 0
        self.totalPausedTime = session.pausedTime
        self.blockedAppAttempts = 0
        self.blockedWebsiteAttempts = 0
        self.productivityScore = 0 // Initialize first
        self.productivityScore = calculateProductivityScore() // Then calculate
    }
    
    private func calculateProductivityScore() -> Double {
        var score: Double = 100
        
        // Deduct for incompletion
        if !wasCompleted {
            let completionRatio = actualDuration / plannedDuration
            score -= (1 - completionRatio) * 30
        }
        
        // Deduct for interruptions
        score -= Double(interruptionCount) * 5
        
        // Deduct for excessive pausing
        let pauseRatio = totalPausedTime / plannedDuration
        if pauseRatio > 0.1 { // More than 10% paused
            score -= pauseRatio * 20
        }
        
        return max(0, min(100, score))
    }
}

// Analytics extensions
extension SessionHistory {
    static func dailyStats(for date: Date, in context: ModelContext) -> DailyStats {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: date)
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
        
        let predicate = #Predicate<SessionHistory> { session in
            session.startTime >= startOfDay && session.startTime < endOfDay
        }
        
        let descriptor = FetchDescriptor<SessionHistory>(predicate: predicate)
        let sessions = (try? context.fetch(descriptor)) ?? []
        
        return DailyStats(sessions: sessions)
    }
}

struct DailyStats {
    let totalFocusTime: TimeInterval
    let sessionsCompleted: Int
    let averageProductivityScore: Double
    let mostProductiveHour: Int?
    
    init(sessions: [SessionHistory]) {
        self.totalFocusTime = sessions.reduce(0) { $0 + $1.actualDuration }
        self.sessionsCompleted = sessions.filter { $0.wasCompleted }.count
        
        if !sessions.isEmpty {
            self.averageProductivityScore = sessions.reduce(0) { $0 + $1.productivityScore } / Double(sessions.count)
            
            // Find most productive hour
            let hourGroups = Dictionary(grouping: sessions) { session in
                Calendar.current.component(.hour, from: session.startTime)
            }
            self.mostProductiveHour = hourGroups.max { a, b in
                let aScore = a.value.reduce(0) { $0 + $1.productivityScore } / Double(a.value.count)
                let bScore = b.value.reduce(0) { $0 + $1.productivityScore } / Double(b.value.count)
                return aScore < bScore
            }?.key
        } else {
            self.averageProductivityScore = 0
            self.mostProductiveHour = nil
        }
    }
}