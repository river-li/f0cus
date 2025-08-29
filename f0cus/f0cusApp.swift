//
//  f0cusApp.swift
//  f0cus
//
//  Created by River Li on 8/28/25.
//

import SwiftUI
import SwiftData

@main
struct f0cusApp: App {
    let modelContainer: ModelContainer
    @StateObject private var blockingService = MacOSBlockingService.shared
    @StateObject private var sessionManager = FocusSessionManager()
    @StateObject private var eventMonitor = CalendarEventMonitor()
    
    init() {
        let schema = Schema([
            FocusSession.self,
            BlockedProfile.self,
            SessionHistory.self,
            FocusEvent.self,
            RecurrenceRule.self
        ])
        
        // Create model configuration with explicit URL to allow for cleanup if needed
        let url = URL.applicationSupportDirectory.appending(path: "f0cus_database.sqlite")
        let modelConfiguration = ModelConfiguration(schema: schema, url: url)
        
        do {
            self.modelContainer = try ModelContainer(for: schema, configurations: [modelConfiguration])
            // Perform any needed migrations
            DataMigrationService.performMigrationIfNeeded(for: modelContainer)
        } catch {
            print("Failed to initialize ModelContainer: \(error)")
            print("Attempting to reset and recreate database...")
            
            do {
                // Reset the database
                try DataMigrationService.resetDatabaseIfCorrupted(at: url)
                
                // Try again with fresh database
                self.modelContainer = try ModelContainer(for: schema, configurations: [modelConfiguration])
                DataMigrationService.performMigrationIfNeeded(for: modelContainer)
                print("Successfully recreated database")
            } catch {
                print("Fatal error creating ModelContainer: \(error)")
                // Create in-memory container as fallback
                let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
                self.modelContainer = try! ModelContainer(for: schema, configurations: [modelConfiguration])
                print("Using in-memory database as fallback")
            }
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .modelContainer(modelContainer)
                .environmentObject(blockingService)
                .environmentObject(sessionManager)
                .environmentObject(eventMonitor)
                .task {
                    // Request notification permissions
                    try? await NotificationService.shared.requestAuthorization()
                    
                    // Set up session manager context
                    sessionManager.setModelContext(modelContainer.mainContext)
                    sessionManager.loadActiveSessions()
                    
                    // Set up event monitor context
                    eventMonitor.setModelContext(modelContainer.mainContext)
                }
        }
    }
}
