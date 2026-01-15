//
//  Photo.swift
//  Piccy
//

import Foundation

struct Photo: Identifiable, Codable {
    let id: String
    let eventId: String
    let uploaderId: String
    let imageUrl: String
    let thumbnailUrl: String
    let uploadedAt: Date
    let capturedAt: Date
    let location: PhotoLocation?
    let isVerified: Bool
    
    init(id: String = UUID().uuidString,
         eventId: String,
         uploaderId: String,
         imageUrl: String,
         thumbnailUrl: String,
         uploadedAt: Date = Date(),
         capturedAt: Date,
         location: PhotoLocation? = nil,
         isVerified: Bool = false) {
        self.id = id
        self.eventId = eventId
        self.uploaderId = uploaderId
        self.imageUrl = imageUrl
        self.thumbnailUrl = thumbnailUrl
        self.uploadedAt = uploadedAt
        self.capturedAt = capturedAt
        self.location = location
        self.isVerified = isVerified
    }
}

struct PhotoLocation: Codable {
    let latitude: Double
    let longitude: Double
}
