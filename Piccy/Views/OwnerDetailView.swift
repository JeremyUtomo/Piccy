//
//  OwnerDetailView.swift
//  Piccy
//

import SwiftUI
// No local 'struct UserInfo' here. It uses the one from Piccy/Models/UserInfo.swift

struct OwnerDetailView: View {
    let event: Event
    let eventViewModel: EventViewModel
    
    // State
    @State private var participants: [UserInfo] = []
    @State private var isLoading = true
    @State private var selectedParticipant: UserInfo? = nil
    @State private var isKicking = false
    @State private var kickError: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {

            // Settings Button
            Button(action: {}) {
                HStack {
                    Image(systemName: "gearshape")
                        .font(.system(size: 18))
                    Text("Event Settings")
                        .font(.system(size: 18, weight: .semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color(.secondarySystemGroupedBackground))
                .foregroundColor(Color(red: 0.5, green: 0.5, blue: 1.0))
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color(red: 0.5, green: 0.5, blue: 1.0), lineWidth: 2)
                )
            }

            // Participants List
            VStack(alignment: .leading, spacing: 12) {
                Text("Participants")
                    .font(.headline)
                    .padding(.bottom, 4)
                
                if isLoading {
                    ProgressView()
                } else {
                    // Use the helper function to sort
                    ForEach(sortedParticipants(), id: \.id) { participant in
                        Button(action: {
                            selectedParticipant = participant
                        }) {
                            HStack(spacing: 12) {
                                if participant.id == event.ownerId {
                                    Image(systemName: "crown.fill")
                                        .foregroundColor(.orange)
                                        .font(.system(size: 18))
                                } else {
                                    Circle()
                                        .fill(Color.blue.opacity(0.3))
                                        .frame(width: 36, height: 36)
                                        .overlay(
                                            Text(String(participant.displayName.prefix(1)))
                                                .font(.headline)
                                                .foregroundColor(.blue)
                                        )
                                }
                                
                                Text("\(participant.firstName) \(participant.lastName)")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundColor(.primary)
                                
                                Spacer()
                            }
                            .padding(.vertical, 8)
                            .padding(.horizontal, 8)
                        }
                    }
                }
            }
            Spacer()
        }
        .padding(24)
        .background(Color(.systemBackground))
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
                        kickParticipant(participant)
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
        .onAppear {
            loadParticipants()
        }
    }

    // MARK: - Helper Functions

    func loadParticipants() {
        isLoading = true
        Task {
            var loaded: [UserInfo] = []
            for id in event.participantIds {
                if let user = try? await eventViewModel.fetchUser(id: id) {
                    loaded.append(UserInfo(
                        id: user.id,
                        firstName: user.firstName,
                        lastName: user.lastName,
                        displayName: user.displayName
                    ))
                }
            }
            await MainActor.run {
                participants = loaded
                isLoading = false
            }
        }
    }

    func sortedParticipants() -> [UserInfo] {
        guard let owner = participants.first(where: { $0.id == event.ownerId }) else { return participants }
        let others = participants.filter { $0.id != event.ownerId }
        return [owner] + others
    }
    
    func kickParticipant(_ participant: UserInfo) {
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
    }
}

#Preview {
    OwnerDetailView(
        event: Event(
            name: "Event Name",
            description: "Event description goes here.",
            ownerId: "user123",
            startDate: Date(),
            endDate: Date().addingTimeInterval(86400),
            location: EventLocation(latitude: 0, longitude: 0, address: "The Grand Hotel, New York"),
            participantIds: ["user1", "user2", "user3"]
        ),
        eventViewModel: EventViewModel()
    )
}
