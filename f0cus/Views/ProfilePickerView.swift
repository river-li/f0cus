//
//  ProfilePickerView.swift
//  f0cus
//
//  Quick profile selection for starting sessions
//

import SwiftUI
import SwiftData

struct ProfilePickerView: View {
    let profiles: [BlockedProfile]
    let selectedDuration: TimeInterval
    let sessionManager: FocusSessionManager
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            List(profiles) { profile in
                Button(action: { selectProfile(profile) }) {
                    HStack {
                        Image(systemName: profile.icon)
                            .font(.title2)
                            .foregroundColor(Color(hex: profile.colorHex))
                            .frame(width: 40, height: 40)
                            .background(Color(hex: profile.colorHex).opacity(0.1))
                            .cornerRadius(8)
                        
                        VStack(alignment: .leading) {
                            Text(profile.name)
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            if !profile.blockedWebsites.isEmpty {
                                Text("\(profile.blockedWebsites.count) websites blocked")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        Spacer()
                        
                        Image(systemName: "chevron.right")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Select Profile")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func selectProfile(_ profile: BlockedProfile) {
        Task {
            try? await sessionManager.startQuickSession(
                duration: selectedDuration,
                profile: profile
            )
            dismiss()
        }
    }
}