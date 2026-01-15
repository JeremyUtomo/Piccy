//
//  MyEventsView.swift
//  Piccy
//

import SwiftUI

struct MyEventsView: View {
    @EnvironmentObject var authManager: AuthManager
    @StateObject private var eventViewModel = EventViewModel()
    @State private var selectedEvent: Event?
    @State private var dismissDetailView: Bool = false // Add this new state variable
    
    var body: some View {
        ZStack {
            // Changed to an adaptive system background color
            Color(.systemBackground)
                .ignoresSafeArea()
            
            if eventViewModel.isLoading {
                VStack(spacing: 20) {
                    ProgressView()
                        .scaleEffect(1.5)
                    Text("Loading events...")
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                }
            } else if eventViewModel.userEvents.isEmpty {
                VStack(spacing: 24) {
                    Image(systemName: "calendar.badge.exclamationmark")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                    
                    Text("No Events Yet")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.primary)
                    
                    Text("Create or join an event to get started!")
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
            } else {
                ScrollView {
                    VStack(spacing: 16) {
                        Text("My Events")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 24)
                            .padding(.top, 20)
                        
                        LazyVStack(spacing: 12) {
                            ForEach(eventViewModel.userEvents) { event in
                                EventCard(event: event, currentUserId: authManager.currentUser?.id ?? "")
                                    .onTapGesture {
                                        selectedEvent = event
                                    }
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 32)
                    }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $selectedEvent) { event in
            EventDetailView(event: event, dismissParentBinding: $dismissDetailView)
                .environmentObject(eventViewModel)
        }
        .onAppear {
            loadEvents()
        }
        .refreshable {
            loadEvents()
        }
    }
    
    private func loadEvents() {
        guard let userId = authManager.currentUser?.id else { return }
        
        Task {
            await eventViewModel.fetchUserEvents(userId: userId)
        }
    }
}

struct EventCard: View {
    let event: Event
    let currentUserId: String
    
    var isOwner: Bool {
        event.ownerId == currentUserId
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(event.name)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.primary)
                    
                    if !event.description.isEmpty {
                        Text(event.description)
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                    }
                }
                
                Spacer()
                
                Image(systemName: isOwner ? "crown.fill" : "person.fill")
                    .font(.system(size: 20))
                    .foregroundColor(isOwner ? Color(red: 1.0, green: 0.84, blue: 0.0) : Color(red: 0.5, green: 0.5, blue: 1.0))
            }
            
            Divider()
            
            HStack(spacing: 16) {
                Label(formatDate(event.startDate), systemImage: "calendar")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                
                Label(event.location.address, systemImage: "location.fill")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            
            HStack {
                Label("\(event.participantIds.count) participants", systemImage: "person.2.fill")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Text(isOwner ? "Owner" : "Joined")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(isOwner ? Color(red: 1.0, green: 0.84, blue: 0.0) : Color(red: 0.5, green: 0.5, blue: 1.0))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(
                        (isOwner ? Color(red: 1.0, green: 0.84, blue: 0.0) : Color(red: 0.5, green: 0.5, blue: 1.0)).opacity(0.15)
                    )
                    .cornerRadius(8)
            }
        }
        .padding(16)
        // Changed to an adaptive system grouped background color for cards
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}

#Preview {
    NavigationStack {
        MyEventsView()
            .environmentObject(AuthManager())
    }
}

