//
//  Event.swift
//  Piccy
//

import Foundation
import CoreLocation

struct Event: Identifiable, Codable, Hashable { // Added Hashable
    let id: String
    let name: String
    let description: String
    let ownerId: String
    let startDate: Date
    let endDate: Date
    let location: EventLocation
    let qrCode: String
    let createdAt: Date
    var participantIds: [String]
    
    init(id: String = UUID().uuidString,
         name: String,
         description: String,
         ownerId: String,
         startDate: Date,
         endDate: Date,
         location: EventLocation,
         qrCode: String = UUID().uuidString,
         createdAt: Date = Date(),
         participantIds: [String] = []) {
        self.id = id
        self.name = name
        self.description = description
        self.ownerId = ownerId
        self.startDate = startDate
        self.endDate = endDate
        self.location = location
        self.qrCode = qrCode
        self.createdAt = createdAt
        self.participantIds = participantIds
    }
}

struct EventLocation: Codable, Hashable { // Added Hashable
    let latitude: Double
    let longitude: Double
    let address: String
    
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

