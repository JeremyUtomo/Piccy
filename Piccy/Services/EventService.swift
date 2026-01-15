//
//  EventService.swift
//  Piccy
//

import Foundation
import FirebaseFirestore

class EventService {
    static let shared = EventService()
    
    private let db = Firestore.firestore()
    
    private init() {}
    
    // MARK: - Create Event
    
    func createEvent(_ event: Event) async throws {
        print("EventService: Starting Firestore write for event: \(event.id)")
        
        let eventRef = db.collection("events").document(event.id)
        
        let eventData: [String: Any] = [
            "id": event.id,
            "name": event.name,
            "description": event.description,
            "ownerId": event.ownerId,
            "startDate": Timestamp(date: event.startDate),
            "endDate": Timestamp(date: event.endDate),
            "location": [
                "latitude": event.location.latitude,
                "longitude": event.location.longitude,
                "address": event.location.address
            ],
            "qrCode": event.qrCode,
            "createdAt": Timestamp(date: event.createdAt),
            "participantIds": event.participantIds
        ]
        
        do {
            print("EventService: Writing to Firestore...")
            try await eventRef.setData(eventData)
            print("EventService: Successfully wrote to Firestore")
        } catch {
            print("EventService: Firestore write failed - \(error.localizedDescription)")
            throw error
        }
    }
    
    // MARK: - Join Event
    
    func joinEvent(qrCode: String, userId: String) async throws -> Event {
        print("EventService: Searching for event with QR code: \(qrCode)")
        
        // Query for event with matching QR code
        let querySnapshot = try await db.collection("events")
            .whereField("qrCode", isEqualTo: qrCode)
            .limit(to: 1)
            .getDocuments()
        
        guard let document = querySnapshot.documents.first else {
            print("EventService: Event not found")
            throw NSError(domain: "EventService", code: 404, userInfo: [NSLocalizedDescriptionKey: "Event not found"])
        }
        
        guard var event = try? parseEvent(from: document) else {
            print("EventService: Failed to parse event")
            throw NSError(domain: "EventService", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to parse event"])
        }
        
        // Add user to participants if not already added
        if !event.participantIds.contains(userId) {
            print("EventService: Adding user \(userId) to participants")
            var updatedParticipants = event.participantIds
            updatedParticipants.append(userId)
            
            try await document.reference.updateData([
                "participantIds": updatedParticipants
            ])
            
            // Update the local event object to reflect the change
            event.participantIds = updatedParticipants
            print("EventService: User added. Total participants: \(updatedParticipants.count)")
        } else {
            print("EventService: User already a participant")
        }
        
        return event
    }
    
    // MARK: - Fetch Events
    
    func fetchUserEvents(userId: String) async throws -> [Event] {
        // Fetch events where user is owner
        let ownedSnapshot = try await db.collection("events")
            .whereField("ownerId", isEqualTo: userId)
            .getDocuments()
        
        // Fetch events where user is participant
        let participatingSnapshot = try await db.collection("events")
            .whereField("participantIds", arrayContains: userId)
            .getDocuments()
        
        var events: [Event] = []
        
        for document in ownedSnapshot.documents {
            if let event = try? parseEvent(from: document) {
                events.append(event)
            }
        }
        
        var uniqueEvents = Set<Event>(events) // Use a Set to store unique events
        
        for document in participatingSnapshot.documents {
            if let event = try? parseEvent(from: document) {
                uniqueEvents.insert(event) // Insert will only add if not already present
            }
        }
        
        return Array(uniqueEvents).sorted { $0.startDate > $1.startDate } // Convert back to Array and sort
    }
    
    func fetchEvent(id: String) async throws -> Event {
        let document = try await db.collection("events").document(id).getDocument()
        
        guard document.exists,
              let event = try? parseEvent(from: document) else {
            throw NSError(domain: "EventService", code: 404, userInfo: [NSLocalizedDescriptionKey: "Event not found"])
        }
        
        return event
    }
    
    // MARK: - Participant Management
    
    func removeParticipant(eventId: String, userId: String) async throws {
        let eventRef = db.collection("events").document(eventId)
        
        // Get current event data
        let document = try await eventRef.getDocument()
        guard var participantIds = document.data()?["participantIds"] as? [String] else {
            throw NSError(domain: "EventService", code: 404, userInfo: [NSLocalizedDescriptionKey: "Event not found"])
        }
        
        // Remove the participant
        participantIds.removeAll { $0 == userId }
        
        // Update the event
        try await eventRef.updateData([
            "participantIds": participantIds
        ])
    }
    
    // MARK: - User Management
    
    func fetchUser(id: String) async throws -> User? {
        let document = try await db.collection("users").document(id).getDocument()
        
        guard document.exists,
              let data = document.data(),
              let userId = data["id"] as? String,
              let email = data["email"] as? String,
              let displayName = data["displayName"] as? String,
              let firstName = data["firstName"] as? String,
              let lastName = data["lastName"] as? String else {
            return nil
        }
        
        let createdAt = data["createdAt"] as? Timestamp
        
        return User(
            id: userId,
            email: email,
            displayName: displayName,
            firstName: firstName,
            lastName: lastName,
            createdAt: createdAt?.dateValue() ?? Date()
        )
    }
    
    // MARK: - Helper Methods
    
    private func parseEvent(from document: DocumentSnapshot) throws -> Event {
        guard let data = document.data(),
              let id = data["id"] as? String,
              let name = data["name"] as? String,
              let description = data["description"] as? String,
              let ownerId = data["ownerId"] as? String,
              let startDate = data["startDate"] as? Timestamp,
              let endDate = data["endDate"] as? Timestamp,
              let locationData = data["location"] as? [String: Any],
              let latitude = locationData["latitude"] as? Double,
              let longitude = locationData["longitude"] as? Double,
              let address = locationData["address"] as? String,
              let qrCode = data["qrCode"] as? String,
              let createdAt = data["createdAt"] as? Timestamp else {
            throw NSError(domain: "EventService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to parse event data"])
        }
        
        let participantIds = data["participantIds"] as? [String] ?? []
        
        let location = EventLocation(
            latitude: latitude,
            longitude: longitude,
            address: address
        )
        
        return Event(
            id: id,
            name: name,
            description: description,
            ownerId: ownerId,
            startDate: startDate.dateValue(),
            endDate: endDate.dateValue(),
            location: location,
            qrCode: qrCode,
            createdAt: createdAt.dateValue(),
            participantIds: participantIds
        )
    }
}

