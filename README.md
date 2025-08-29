# F0cus - macOS Focus Management App

F0cus is a powerful macOS application that helps users maintain focus by blocking distracting apps and websites during predefined focus sessions using Apple's Screen Time API.

## Features

- **Focus Sessions**: Create timed focus sessions with custom durations (15 min - 4 hours)
- **App & Website Blocking**: Block specific apps and websites during focus sessions
- **Focus Profiles**: Pre-configured profiles for different scenarios (Deep Work, Study, Meeting, Creative)
- **Session Scheduling**: Schedule sessions for later or set up recurring sessions
- **Progress Tracking**: Visual timer with progress indicators
- **Session History**: Track your focus sessions and productivity scores
- **Emergency Override**: Friction-based override system for emergencies
- **Notifications**: Get reminders for upcoming sessions and completion alerts

## Requirements

- macOS 13.0 or later
- Xcode 15.0 or later
- Apple Developer Account (for Screen Time API entitlement)

## Setup Instructions

### 1. Request Screen Time API Entitlement

**IMPORTANT**: Before the app can function properly, you need to request the Family Controls entitlement from Apple:

1. Log in to [Apple Developer Portal](https://developer.apple.com)
2. Navigate to Certificates, Identifiers & Profiles
3. Select your App ID or create a new one
4. Request the `com.apple.developer.family-controls` entitlement
5. Provide a clear explanation of why your app needs this capability
6. Wait for approval (typically 1-2 weeks)

**Note**: Only the Account Holder can request this entitlement, not Admin users.

### 2. Configure the Xcode Project

1. Open `f0cus.xcodeproj` in Xcode
2. Select the main app target
3. Go to Signing & Capabilities
4. Ensure the following capabilities are enabled:
   - App Groups (group.com.f0cus.shared)
   - Family Controls (once entitlement is approved)

### 3. Add the Device Activity Monitor Extension

1. In Xcode, go to File → New → Target
2. Select "Device Activity Monitor Extension"
3. Name it "f0cusMonitor"
4. Set the bundle identifier to `com.f0cus.f0cusMonitor`
5. Copy the provided extension files to the extension target
6. Ensure the extension has the same entitlements as the main app

### 4. Configure App Groups

Both the main app and extension need to share data:

1. Enable App Groups capability for both targets
2. Use the group identifier: `group.com.f0cus.shared`

### 5. Build and Run

1. Select your development team in project settings
2. Build and run the project
3. Grant Screen Time permissions when prompted
4. Grant notification permissions for session alerts

## Project Structure

```
f0cus/
├── Models/
│   ├── FocusSession.swift       # Core session data model
│   ├── BlockedProfile.swift     # Reusable blocking profiles
│   └── SessionHistory.swift     # Session analytics
├── Views/
│   ├── DashboardView.swift      # Main dashboard
│   ├── SessionSetupView.swift   # Session configuration
│   ├── ProfilesListView.swift   # Profile management
│   └── SessionHistoryView.swift # History and stats
├── ViewModels/
│   └── FocusSessionManager.swift # Session lifecycle management
├── Services/
│   ├── ScreenTimeService.swift  # Screen Time API wrapper
│   └── NotificationService.swift # Local notifications
└── f0cusMonitor/
    └── DeviceActivityMonitor.swift # Extension for monitoring
```

## Usage

### Quick Start
1. Launch the app
2. Tap a quick start duration (15, 30, 45 min, etc.)
3. Select a focus profile or use default settings
4. Your session starts immediately

### Custom Sessions
1. Tap the + button
2. Configure session name, duration, and apps to block
3. Optionally schedule for later or make recurring
4. Start your focused work

### During a Session
- View remaining time on the circular progress indicator
- Pause/resume as needed
- Extend session by 15 or 30 minutes
- Emergency stop available with confirmation

## Troubleshooting

### Screen Time Permission Issues
- Ensure you have the approved entitlement from Apple
- Check that the user has granted Screen Time permissions in System Settings
- Verify App Groups are configured correctly

### Apps Not Being Blocked
- Confirm the Device Activity Monitor extension is installed
- Check that the extension has the same entitlements as the main app
- Ensure the FamilyActivitySelection is properly saved

### Notifications Not Working
- Grant notification permissions when prompted
- Check notification settings in System Settings

## Privacy & Security

- All data is stored locally on device
- No tracking or analytics by default
- Screen Time data is handled following Apple's privacy guidelines
- User activity is invisible to the app developer

## Future Enhancements

- Widget for quick session start
- Apple Watch companion app
- Focus mode integration with macOS
- Team/family sharing capabilities
- AI-powered scheduling suggestions
- Detailed productivity analytics

## License

This project is for educational purposes. Please ensure compliance with Apple's App Store guidelines when distributing.

## Support

For issues or questions, please create an issue in the project repository.