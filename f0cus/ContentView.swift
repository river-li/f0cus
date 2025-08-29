//
//  ContentView.swift
//  f0cus
//
//  Created by River Li on 8/28/25.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    var body: some View {
        TabView {
            CalendarView()
                .tabItem {
                    Label("Calendar", systemImage: "calendar")
                }
            
            DashboardView()
                .tabItem {
                    Label("Quick Focus", systemImage: "target")
                }
            
            ProfilesListView()
                .tabItem {
                    Label("Profiles", systemImage: "person.2.fill")
                }
            
            SessionHistoryView()
                .tabItem {
                    Label("History", systemImage: "clock.arrow.circlepath")
                }
            
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
        }
    }
}

// Settings view is now in SettingsView.swift

#Preview {
    let schema = Schema([
        FocusSession.self,
        BlockedProfile.self,
        SessionHistory.self,
        FocusEvent.self,
        RecurrenceRule.self
    ])
    let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: schema, configurations: [modelConfiguration])
    
    return ContentView()
        .modelContainer(container)
        .environmentObject(MacOSBlockingService.shared)
        .environmentObject(FocusSessionManager())
}
