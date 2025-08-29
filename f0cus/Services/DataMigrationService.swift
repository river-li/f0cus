//
//  DataMigrationService.swift
//  f0cus
//
//  Service for handling data migrations between schema versions
//

import Foundation
import SwiftData

class DataMigrationService {
    static let currentSchemaVersion = 1
    static let schemaVersionKey = "f0cus.schemaVersion"
    
    @MainActor
    static func performMigrationIfNeeded(for modelContainer: ModelContainer) {
        let userDefaults = UserDefaults.standard
        let storedVersion = userDefaults.integer(forKey: schemaVersionKey)
        
        if storedVersion < currentSchemaVersion {
            print("Performing migration from version \(storedVersion) to \(currentSchemaVersion)")
            
            do {
                switch storedVersion {
                case 0:
                    // Initial installation or first version
                    try migrateFromV0ToV1(modelContainer: modelContainer)
                default:
                    break
                }
                
                userDefaults.set(currentSchemaVersion, forKey: schemaVersionKey)
                print("Migration completed successfully")
            } catch {
                print("Migration failed: \(error)")
            }
        }
    }
    
    @MainActor
    private static func migrateFromV0ToV1(modelContainer: ModelContainer) throws {
        // This is the initial version, so we just need to ensure default data exists
        let context = modelContainer.mainContext
        
        // Check for default profiles
        let profileDescriptor = FetchDescriptor<BlockedProfile>()
        let existingProfiles = try context.fetch(profileDescriptor)
        
        if existingProfiles.isEmpty {
            // Create default profiles
            context.insert(BlockedProfile.deepWork())
            context.insert(BlockedProfile.study())
            context.insert(BlockedProfile.meeting())
            context.insert(BlockedProfile.creative())
            try context.save()
            print("Created default profiles")
        }
        
        // Clean up any orphaned sessions
        let sessionDescriptor = FetchDescriptor<FocusSession>(
            predicate: #Predicate { session in
                session.isActive == true
            }
        )
        
        let orphanedSessions = try context.fetch(sessionDescriptor)
        let now = Date()
        for session in orphanedSessions {
            if let endTime = session.endTime, endTime < now {
                session.isActive = false
                print("Cleaned up orphaned session: \(session.name)")
            }
        }
        
        if orphanedSessions.contains(where: { session in
            if let endTime = session.endTime {
                return endTime < now
            }
            return false
        }) {
            try context.save()
        }
    }
    
    static func resetDatabaseIfCorrupted(at url: URL) throws {
        // Remove all database files
        let fileManager = FileManager.default
        let files = [
            url,
            url.appendingPathExtension("shm"),
            url.appendingPathExtension("wal"),
            url.appendingPathExtension("ckpt")
        ]
        
        for file in files {
            if fileManager.fileExists(atPath: file.path) {
                try fileManager.removeItem(at: file)
                print("Removed corrupted database file: \(file.lastPathComponent)")
            }
        }
        
        // Reset schema version to trigger fresh setup
        UserDefaults.standard.removeObject(forKey: schemaVersionKey)
    }
}