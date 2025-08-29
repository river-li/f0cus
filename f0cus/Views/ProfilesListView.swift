//
//  ProfilesListView.swift
//  f0cus
//
//  View for managing focus profiles
//

import SwiftUI
import SwiftData

struct ProfilesListView: View {
    @Query private var profiles: [BlockedProfile]
    @Environment(\.modelContext) private var modelContext
    @State private var showingCreateProfile = false
    @State private var profileToEdit: BlockedProfile?
    
    var body: some View {
        List {
            ForEach(profiles) { profile in
                ProfileRow(profile: profile)
                    .onTapGesture {
                        profileToEdit = profile
                    }
            }
            .onDelete(perform: deleteProfiles)
        }
        .navigationTitle("Focus Profiles")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: { showingCreateProfile = true }) {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showingCreateProfile) {
            ProfileEditView(profile: nil)
        }
        .sheet(item: $profileToEdit) { profile in
            ProfileEditView(profile: profile)
        }
    }
    
    private func deleteProfiles(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(profiles[index])
        }
    }
}

struct ProfileRow: View {
    let profile: BlockedProfile
    
    var body: some View {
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
                
                HStack {
                    if profile.usageCount > 0 {
                        Label("\(profile.usageCount) uses", systemImage: "clock")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    if profile.strictMode {
                        Label("Strict", systemImage: "lock.fill")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                }
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
}