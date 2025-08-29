//
//  SessionHistoryView.swift
//  f0cus
//
//  View showing session history and analytics
//

import SwiftUI
import SwiftData

struct SessionHistoryView: View {
    @Query(sort: \SessionHistory.startTime, order: .reverse) private var history: [SessionHistory]
    
    var body: some View {
        List {
            ForEach(history) { session in
                SessionHistoryRow(session: session)
            }
        }
        .navigationTitle("Session History")
    }
}

struct SessionHistoryRow: View {
    let session: SessionHistory
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(session.sessionName)
                    .font(.headline)
                Spacer()
                Image(systemName: session.wasCompleted ? "checkmark.circle.fill" : "xmark.circle")
                    .foregroundColor(session.wasCompleted ? .green : .red)
            }
            
            HStack {
                Label(formatDate(session.startTime), systemImage: "calendar")
                Spacer()
                Label(formatDuration(session.actualDuration), systemImage: "clock")
            }
            .font(.caption)
            .foregroundColor(.secondary)
            
            HStack {
                Text("Productivity Score")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                Spacer()
                Text("\(Int(session.productivityScore))%")
                    .font(.caption)
                    .bold()
                    .foregroundColor(scoreColor(session.productivityScore))
            }
        }
        .padding(.vertical, 4)
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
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
    
    private func scoreColor(_ score: Double) -> Color {
        switch score {
        case 80...100:
            return .green
        case 60..<80:
            return .orange
        default:
            return .red
        }
    }
}