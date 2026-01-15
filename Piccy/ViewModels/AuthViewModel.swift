//
//  AuthViewModel.swift
//  Piccy
//

import Foundation
import Combine

@MainActor
class AuthViewModel: ObservableObject {
    @Published var currentUser: User?
    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // MARK: - Authentication Methods
    
    func signIn(email: String, password: String) async {
        isLoading = true
        errorMessage = nil
        
        // TODO: Implement Firebase authentication
        // Placeholder implementation
        do {
            try await Task.sleep(nanoseconds: 1_000_000_000) // Simulate network delay
            
            // Mock successful login
            let mockUser = User(
                id: UUID().uuidString,
                email: email,
                displayName: email.components(separatedBy: "@").first ?? "User",
                firstName: "",
                lastName: ""
            )
            
            currentUser = mockUser
            isAuthenticated = true
        } catch {
            errorMessage = "Failed to sign in"
        }
        
        isLoading = false
    }
    
    func signUp(email: String, password: String, displayName: String) async {
        isLoading = true
        errorMessage = nil
        
        // TODO: Implement Firebase authentication
        // Placeholder implementation
        do {
            try await Task.sleep(nanoseconds: 1_000_000_000) // Simulate network delay
            
            // Mock successful signup
            let mockUser = User(
                id: UUID().uuidString,
                email: email,
                displayName: displayName,
                firstName: "",
                lastName: ""
            )
            
            currentUser = mockUser
            isAuthenticated = true
        } catch {
            errorMessage = "Failed to create account"
        }
        
        isLoading = false
    }
    
    func signOut() {
        // TODO: Implement Firebase sign out
        currentUser = nil
        isAuthenticated = false
    }
}
