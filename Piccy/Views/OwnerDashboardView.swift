//
//  OwnerDashboardView.swift
//  Piccy
//

import SwiftUI

struct OwnerDashboardView: View {
    let event: Event
    let authManager: AuthManager
    let eventViewModel: EventViewModel
    @Binding var isShowing: Bool
    
    // Uses the shared UserInfo from Piccy/Models/UserInfo.swift
    @State private var participants: [UserInfo] = []
    @State private var isLoading = true
    @State private var selectedParticipant: UserInfo? = nil
    @State private var isKicking = false
    @State private var kickError: String? = nil
    
    var onSettings: () -> Void
    var onBlacklist: () -> Void
    var onParticipantTap: (UserInfo) -> Void
    
    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                HStack {
                    Button(action: {
                        withAnimation { isShowing = false }
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 16, weight: .semibold))
                            Text("Back")
                        }
                        .foregroundColor(Color(red: 0.5, green: 0.5, blue: 1.0))
                    }
                    Spacer()
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground))
                
                // Event Details
                VStack(spacing: 8) {
                    Text(event.name)
                        .font(.title2.bold())
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.center)
                    
                    if !event.description.isEmpty {
                        Text(event.description)
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 16)
                    }
                }
                .padding(.top, 12)
                .padding(.bottom, 8)
                
                // Settings Button
                Button(action: onSettings) {
                    HStack {
                        Image(systemName: "gearshape")
                        Text("Event Settings")
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color(.secondarySystemGroupedBackground))
                    .cornerRadius(10)
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
                
                // Participants Label
                Text("Participants")
                    .font(.headline)
                    .padding(.top, 16)
                    .padding(.bottom, 4)
                
                // Participants List
                if isLoading {
                    Spacer()
                    ProgressView()
                    Spacer()
                } else if participants.isEmpty {
                    Spacer()
                    Text("No participants found")
                        .foregroundColor(.secondary)
                    Spacer()
                } else {
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(participants) { participant in
                                Button(action: {
                                    selectedParticipant = participant
                                }) {
                                    HStack(spacing: 12) {
                                        if participant.id == event.ownerId {
                                            Image(systemName: "crown.fill")
                                                .foregroundColor(.orange)
                                                .font(.system(size: 16))
                                        } else {
                                            Circle()
                                                .fill(Color(red: 0.5, green: 0.5, blue: 1.0).opacity(0.3))
                                                .frame(width: 8, height: 8)
                                        }
                                        
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text("\(participant.firstName) \(participant.lastName)")
                                                .font(.system(size: 16, weight: .semibold))
                                                .foregroundColor(.primary)
                                            Text("@\(participant.displayName)")
                                                .font(.system(size: 14))
                                                .foregroundColor(.secondary)
                                        }
                                        Spacer()
                                    }
                                    .padding(.vertical, 12)
                                    .padding(.horizontal, 20)
                                    .background(Color(.systemBackground))
                                }
                                .buttonStyle(PlainButtonStyle())
                                Divider()
                            }
                        }
                        .background(Color(.secondarySystemGroupedBackground).opacity(0.5))
                        .cornerRadius(12)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 24)
                    }
                }
                Spacer()
            }
        }
        .sheet(item: $selectedParticipant) { participant in
            VStack(spacing: 24) {
                Text("Participant Info")
                    .font(.title2.bold())
                    .padding(.top, 24)
                
                VStack(spacing: 12) {
                    Text("Username: @\(participant.displayName)")
                        .font(.system(size: 18, weight: .medium))
                    Text("Name: \(participant.firstName) \(participant.lastName)")
                        .font(.system(size: 16))
                }
                
                if participant.id != event.ownerId {
                    if let error = kickError {
                        Text(error)
                            .foregroundColor(.red)
                    }
                    Button(action: {
                        Task {
                            isKicking = true
                            kickError = nil
                            do {
                                try await eventViewModel.removeParticipant(eventId: event.id, userId: participant.id)
                                // Remove from local list
                                participants.removeAll { $0.id == participant.id }
                                selectedParticipant = nil
                            } catch {
                                kickError = "Failed to remove participant: \(error.localizedDescription)"
                            }
                            isKicking = false
                        }
                    }) {
                        if isKicking {
                            ProgressView()
                        } else {
                            Text("Kick from Event")
                                .foregroundColor(.white)
                                .padding(.vertical, 12)
                                .padding(.horizontal, 32)
                                .background(Color.red)
                                .cornerRadius(10)
                        }
                    }
                    .disabled(isKicking)
                } else {
                    Text("Owner cannot be removed.")
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            .padding(32)
        }
        .onAppear { loadParticipants() }
    }
    
    private func loadParticipants() {
        isLoading = true
        Task {
            var loaded: [UserInfo] = []
            for participantId in event.participantIds {
                do {
                    if let user = try await eventViewModel.fetchUser(id: participantId) {
                        loaded.append(UserInfo(
                            id: user.id,
                            firstName: user.firstName,
                            lastName: user.lastName,
                            displayName: user.displayName
                        ))
                    }
                } catch {
                    print("Failed to load user \(participantId): \(error)")
                }
            }
            DispatchQueue.main.async {
                participants = loaded
                isLoading = false
            }
        }
    }
}
