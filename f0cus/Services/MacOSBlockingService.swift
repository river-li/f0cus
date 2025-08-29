//
//  MacOSBlockingService.swift
//  f0cus
//
//  macOS-specific app and website blocking service
//

import Foundation
import AppKit
import SwiftUI

@MainActor
class MacOSBlockingService: ObservableObject {
    static let shared = MacOSBlockingService()
    
    @Published var isAuthorized = true // macOS doesn't require special authorization
    @Published var authorizationStatus: AuthorizationStatus = .approved
    @Published var blockedApps: Set<String> = []
    @Published var blockedWebsites: Set<String> = []
    
    private var activityMonitor: Any?
    private var isMonitoring = false
    private var hostsFileBackup: String?
    
    private init() {}
    
    enum AuthorizationStatus {
        case notDetermined
        case approved
        case denied
        case restricted
    }
    
    // MARK: - App Blocking (using NSWorkspace monitoring)
    
    func startAppMonitoring(blockedAppIdentifiers: Set<String>) {
        guard !isMonitoring else { return }
        
        self.blockedApps = blockedAppIdentifiers
        isMonitoring = true
        
        // Monitor app launches
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(appDidLaunch(_:)),
            name: NSWorkspace.didLaunchApplicationNotification,
            object: nil
        )
    }
    
    func stopAppMonitoring() {
        isMonitoring = false
        blockedApps.removeAll()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }
    
    @objc private func appDidLaunch(_ notification: Notification) {
        guard isMonitoring,
              let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              let bundleId = app.bundleIdentifier else { return }
        
        if blockedApps.contains(bundleId) || 
           blockedApps.contains(where: { app.localizedName?.lowercased().contains($0.lowercased()) ?? false }) {
            // Terminate the blocked app
            app.terminate()
            
            // Show notification
            showBlockedAppNotification(appName: app.localizedName ?? "App")
        }
    }
    
    // MARK: - Website Blocking (using hosts file modification)
    
    func startWebsiteBlocking(websites: Set<String>) {
        blockedWebsites = websites
        updateHostsFile(block: true)
    }
    
    func stopWebsiteBlocking() {
        updateHostsFile(block: false)
        blockedWebsites.removeAll()
    }
    
    private func updateHostsFile(block: Bool) {
        let hostsPath = "/etc/hosts"
        let marker = "# F0CUS APP BLOCKING - DO NOT EDIT"
        let endMarker = "# END F0CUS APP BLOCKING"
        
        do {
            let currentContent = try String(contentsOfFile: hostsPath, encoding: .utf8)
            
            if block {
                // Back up original content
                hostsFileBackup = currentContent
                
                // Remove any existing blocks
                let cleanedContent = removeExistingBlocks(from: currentContent, marker: marker, endMarker: endMarker)
                
                // Add new blocks
                var newContent = cleanedContent
                newContent += "\n\n\(marker)\n"
                for website in blockedWebsites {
                    newContent += "127.0.0.1 \(website)\n"
                    newContent += "127.0.0.1 www.\(website)\n"
                }
                newContent += "\(endMarker)\n"
                
                // Write with admin privileges
                writeHostsFile(content: newContent)
            } else {
                // Restore by removing our blocks
                let cleanedContent = removeExistingBlocks(from: currentContent, marker: marker, endMarker: endMarker)
                writeHostsFile(content: cleanedContent)
            }
        } catch {
            print("Failed to update hosts file: \(error)")
        }
    }
    
    private func removeExistingBlocks(from content: String, marker: String, endMarker: String) -> String {
        guard let startRange = content.range(of: marker),
              let endRange = content.range(of: endMarker) else {
            return content
        }
        
        var result = content
        let rangeToRemove = startRange.lowerBound..<content.index(endRange.upperBound, offsetBy: 1)
        result.removeSubrange(rangeToRemove)
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private func writeHostsFile(content: String) {
        // This requires admin privileges
        let script = """
        do shell script "echo '\(content.replacingOccurrences(of: "'", with: "\\'"))' > /etc/hosts" with administrator privileges
        """
        
        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            appleScript.executeAndReturnError(&error)
            if let error = error {
                print("Failed to write hosts file: \(error)")
            }
        }
    }
    
    // MARK: - Notifications
    
    private func showBlockedAppNotification(appName: String) {
        Task { @MainActor in
            let alert = NSAlert()
            alert.messageText = "App Blocked"
            alert.informativeText = "\(appName) is blocked during your focus session."
            alert.alertStyle = .warning
            alert.addButton(withTitle: "OK")
            alert.runModal()
        }
    }
    
    // MARK: - Emergency Override
    
    func requestEmergencyOverride(reason: String) async -> Bool {
        // Add friction with a delay
        try? await Task.sleep(nanoseconds: 3_000_000_000) // 3 seconds
        return true
    }
}

// MARK: - Simplified Selection Model for macOS

struct AppSelection: Codable {
    var applicationIdentifiers: Set<String> = []
    var websiteDomains: Set<String> = []
    
    init() {}
    
    init(apps: Set<String>, websites: Set<String>) {
        self.applicationIdentifiers = apps
        self.websiteDomains = websites
    }
}