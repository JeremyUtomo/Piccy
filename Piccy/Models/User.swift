//
//  User.swift
//  Piccy
//

import Foundation

struct User: Identifiable, Codable {
    let id: String
    let email: String
    var displayName: String  // Changed to var so it can be updated
    var firstName: String
    var lastName: String
    let createdAt: Date
    
    init(id: String, email: String, displayName: String, firstName: String, lastName: String, createdAt: Date = Date()) {
        self.id = id
        self.email = email
        self.displayName = displayName
        self.firstName = firstName
        self.lastName = lastName
        self.createdAt = createdAt
    }
}
