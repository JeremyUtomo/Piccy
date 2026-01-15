//
//  AuthService.swift
//  Piccy
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

class AuthService {
    static let shared = AuthService()
    
    private let auth = Auth.auth()
    private let db = Firestore.firestore()
    
    private init() {}
    
    // MARK: - Authentication
    
    func signIn(email: String, password: String) async throws -> User {
        let result = try await auth.signIn(withEmail: email, password: password)
        return try await fetchUserProfile(userId: result.user.uid)
    }
    
    func signUp(email: String, password: String, displayName: String, firstName: String, lastName: String) async throws -> User {
        let result = try await auth.createUser(withEmail: email, password: password)
        
        let newUser = User(
            id: result.user.uid,
            email: email,
            displayName: displayName,
            firstName: firstName,
            lastName: lastName,
            createdAt: Date()
        )
        
        try await createUserProfile(user: newUser)
        return newUser
    }
    
    func signOut() throws {
        try auth.signOut()
    }
    
    func getCurrentUser() -> FirebaseAuth.User? {
        return auth.currentUser
    }
    
    // MARK: - Firestore Operations
    
    private func createUserProfile(user: User) async throws {
        let userRef = db.collection("users").document(user.id)
        
        let userData: [String: Any] = [
            "id": user.id,
            "email": user.email,
            "displayName": user.displayName,
            "firstName": user.firstName,
            "lastName": user.lastName,
            "createdAt": Timestamp(date: user.createdAt)
        ]
        
        try await userRef.setData(userData)
    }
    
    func fetchUserProfile(userId: String) async throws -> User {
        let userRef = db.collection("users").document(userId)
        let snapshot = try await userRef.getDocument()
        
        guard snapshot.exists,
              let data = snapshot.data(),
              let email = data["email"] as? String,
              let displayName = data["displayName"] as? String,
              let firstName = data["firstName"] as? String,
              let lastName = data["lastName"] as? String,
              let timestamp = data["createdAt"] as? Timestamp else {
            throw NSError(domain: "AuthService", code: -1, userInfo: [NSLocalizedDescriptionKey: "User profile not found"])
        }
        
        return User(
            id: userId,
            email: email,
            displayName: displayName,
            firstName: firstName,
            lastName: lastName,
            createdAt: timestamp.dateValue()
        )
    }
    
    func updateUserProfile(userId: String, displayName: String) async throws {
        let userRef = db.collection("users").document(userId)
        try await userRef.updateData(["displayName": displayName])
    }
}

