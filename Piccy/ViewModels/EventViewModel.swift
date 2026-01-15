//
//  EventViewModel.swift
//  Piccy
//

import Foundation
import Combine

@MainActor
class EventViewModel: ObservableObject {
    @Published var currentEvent: Event?
    @Published var userEvents: [Event] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let eventService = EventService.shared
    
    // MARK: - Event Management
    
    func createEvent(name: String, description: String, ownerId: String, 
                    startDate: Date, endDate: Date, location: EventLocation) async {
        print("EventViewModel: Starting event creation")
        isLoading = true
        errorMessage = nil
        
        do {
            let newEvent = Event(
                name: name,
                description: description,
                ownerId: ownerId,
                startDate: startDate,
                endDate: endDate,
                location: location,
                participantIds: [ownerId] // Add owner as first participant
            )
            
            print("EventViewModel: Calling EventService.createEvent")
            try await eventService.createEvent(newEvent)
            
            print("EventViewModel: Event created successfully")
            currentEvent = newEvent
            userEvents.append(newEvent)
        } catch {
            print("EventViewModel: Error creating event - \(error.localizedDescription)")
            errorMessage = "Failed to create event: \(error.localizedDescription)"
        }
        
        print("EventViewModel: Setting isLoading to false")
        isLoading = false
    }
    
    func joinEvent(qrCode: String, userId: String) async {
        isLoading = true
        errorMessage = nil
        
        do {
            let event = try await eventService.joinEvent(qrCode: qrCode, userId: userId)
            print("EventViewModel: Joined event. Participant count: \(event.participantIds.count)")
            print("EventViewModel: Participant IDs: \(event.participantIds)")
            currentEvent = event
            
            if !userEvents.contains(where: { $0.id == event.id }) {
                userEvents.append(event)
            }
        } catch {
            print("EventViewModel: Failed to join event - \(error.localizedDescription)")
            errorMessage = "Failed to join event: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    func fetchUserEvents(userId: String) async {
        isLoading = true
        errorMessage = nil
        
        do {
            userEvents = try await eventService.fetchUserEvents(userId: userId)
        } catch {
            errorMessage = "Failed to fetch events: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    func fetchEvent(id: String) async {
        print("EventViewModel: Fetching event with id: \(id)")
        isLoading = true
        errorMessage = nil
        
        do {
            currentEvent = try await eventService.fetchEvent(id: id)
            print("EventViewModel: Fetched event. Participant count: \(currentEvent?.participantIds.count ?? 0)")
            print("EventViewModel: Participant IDs: \(currentEvent?.participantIds ?? [])")
        } catch {
            print("EventViewModel: Failed to fetch event - \(error.localizedDescription)")
            errorMessage = "Failed to fetch event: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    // MARK: - User Management
    
    func fetchUser(id: String) async throws -> User? {
        return try await eventService.fetchUser(id: id)
    }
    
    func removeParticipant(eventId: String, userId: String) async throws {
        try await eventService.removeParticipant(eventId: eventId, userId: userId)
        
        // Update local state
        if var event = currentEvent {
            event.participantIds.removeAll { $0 == userId }
            currentEvent = event
        }
        
        userEvents = userEvents.map { event in
            var updated = event
            if event.id == eventId {
                updated.participantIds.removeAll { $0 == userId }
            }
            return updated
        }
    }
}
