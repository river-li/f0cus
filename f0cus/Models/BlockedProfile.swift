//
//  BlockedProfile.swift
//  f0cus
//
//  Reusable blocking profiles for different focus scenarios
//

import Foundation
import SwiftData

@Model
final class BlockedProfile {
    var id: UUID
    var name: String
    var icon: String // SF Symbol name
    var colorHex: String
    
    // App lists
    var blockedApps: [String]
    var allowedApps: [String]
    var isAppWhitelistMode: Bool
    
    // Website lists
    var blockedWebsites: [String]
    var allowedWebsites: [String]
    var isWebsiteWhitelistMode: Bool
    
    // Quick settings
    var blockNotifications: Bool
    var allowEmergencyContacts: Bool
    var strictMode: Bool // Prevents any override attempts
    
    var createdAt: Date
    var updatedAt: Date
    var lastUsedAt: Date?
    var usageCount: Int
    
    init(
        name: String,
        icon: String = "target",
        colorHex: String = "#007AFF"
    ) {
        self.id = UUID()
        self.name = name
        self.icon = icon
        self.colorHex = colorHex
        self.blockedApps = []
        self.allowedApps = []
        self.isAppWhitelistMode = false
        self.blockedWebsites = []
        self.allowedWebsites = []
        self.isWebsiteWhitelistMode = false
        self.blockNotifications = true
        self.allowEmergencyContacts = false
        self.strictMode = false
        self.createdAt = Date()
        self.updatedAt = Date()
        self.usageCount = 0
    }
    
    
    func recordUsage() {
        usageCount += 1
        lastUsedAt = Date()
        updatedAt = Date()
    }
}

// Predefined profile templates
extension BlockedProfile {
    static func deepWork() -> BlockedProfile {
        let profile = BlockedProfile(
            name: "Deep Work",
            icon: "brain.head.profile",
            colorHex: "#5856D6"
        )
        profile.blockedWebsites = [
            "twitter.com", "x.com",
            "facebook.com",
            "instagram.com",
            "youtube.com",
            "reddit.com",
            "tiktok.com"
        ]
        profile.strictMode = true
        return profile
    }
    
    static func study() -> BlockedProfile {
        let profile = BlockedProfile(
            name: "Study Mode",
            icon: "book.fill",
            colorHex: "#34C759"
        )
        profile.blockedWebsites = [
            "netflix.com",
            "twitch.tv",
            "discord.com",
            "spotify.com"
        ]
        return profile
    }
    
    static func meeting() -> BlockedProfile {
        let profile = BlockedProfile(
            name: "Meeting",
            icon: "video.fill",
            colorHex: "#FF9500"
        )
        profile.allowEmergencyContacts = true
        return profile
    }
    
    static func creative() -> BlockedProfile {
        let profile = BlockedProfile(
            name: "Creative Flow",
            icon: "paintbrush.fill",
            colorHex: "#FF2D55"
        )
        profile.blockedWebsites = [
            "news.ycombinator.com",
            "producthunt.com",
            "linkedin.com"
        ]
        return profile
    }
}