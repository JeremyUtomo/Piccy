//
//  ParticipantDetailView.swift
//  Piccy
//

import SwiftUI
// No local 'struct UserInfo' here either.

struct ParticipantDetailView: View {
    let participant: UserInfo
    let event: Event
    let isOwner: Bool
    let authManager: AuthManager
    let eventViewModel: EventViewModel
    @Environment(\.dismiss) var dismiss
    @State private var showRemoveConfirmation = false
    @State private var isRemoving = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 24) {
                    // User Info Card
                    VStack(spacing: 16) {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.system(size: 64))
                            .foregroundColor(Color(red: 0.5, green: 0.5, blue: 1.0))
                        
                        VStack(spacing: 4) {
                            Text("\(participant.firstName) \(participant.lastName)")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundColor(.primary)
                            
                            Text("@\(participant.displayName)")
                                .font(.system(size: 16))
                                .foregroundColor(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(24)
                    .background(Color(.secondarySystemGroupedBackground))
                    .cornerRadius(12)
                    
                    // Owner badge
                    if participant.id == event.ownerId {
                        HStack(spacing: 8) {
                            Image(systemName: "crown.fill")
                                .foregroundColor(.orange)
                            Text("Event Owner")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.orange)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(12)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(8)
                    }
                    
                    // Remove Button
                    if isOwner && participant.id != authManager.currentUser?.id {
                        Button(action: {
                            showRemoveConfirmation = true
                        }) {
                            if isRemoving {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                HStack(spacing: 8) {
                                    Image(systemName: "xmark.circle.fill")
                                    Text("Remove from Event")
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(12)
                        .background(Color.red)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                        .disabled(isRemoving)
                    }
                    
                    Spacer()
                }
                .padding(16)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: {
                        dismiss()
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                            Text("Back")
                        }
                        .foregroundColor(Color(red: 0.5, green: 0.5, blue: 1.0))
                    }
                }
            }
        }
        .confirmationDialog(
            "Remove Participant",
            isPresented: $showRemoveConfirmation,
            actions: {
                Button("Remove", role: .destructive) {
                    removeParticipant()
                }
                Button("Cancel", role: .cancel) {}
            },
            message: {
                Text("Are you sure you want to remove \(participant.firstName) from this event?")
            }
        )
    }
    
    private func removeParticipant() {
        isRemoving = true
        Task {
            do {
                try await eventViewModel.removeParticipant(eventId: event.id, userId: participant.id)
                DispatchQueue.main.async {
                    dismiss()
                }
            } catch {
                print("Failed to remove participant: \(error)")
                DispatchQueue.main.async {
                    isRemoving = false
                }
            }
        }
    }
}
