//
//  AuthManager.swift
//  Piccy
//

import Foundation
import FirebaseAuth
import FirebaseFirestore
import Combine

@MainActor
class AuthManager: ObservableObject {
    @Published var currentUser: User?
    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let auth = Auth.auth()
    private let db = Firestore.firestore()
    private var authStateHandler: AuthStateDidChangeListenerHandle?
    
    init() {
        registerAuthStateHandler()
    }
    
    deinit {
        if let handler = authStateHandler {
            auth.removeStateDidChangeListener(handler)
        }
    }
    
    // MARK: - Auth State Listener
    
    private func registerAuthStateHandler() {
        authStateHandler = auth.addStateDidChangeListener { [weak self] _, firebaseUser in
            Task { @MainActor in
                guard let self = self else { return }
                
                print("Auth state changed - user: \(firebaseUser?.uid ?? "nil")")
                
                if let firebaseUser = firebaseUser {
                    // User is signed in, fetch their profile from Firestore
                    do {
                        try await self.fetchUserProfile(userId: firebaseUser.uid)
                        // Successfully authenticated - stop loading
                        self.isLoading = false
                        print("Auth complete - isAuthenticated: \(self.isAuthenticated), isLoading: \(self.isLoading)")
                    } catch {
                        print("Error fetching user profile during auth state change: \(error.localizedDescription)")
                        self.errorMessage = "Failed to load user profile. Please try again."
                        self.currentUser = nil
                        self.isAuthenticated = false
                        self.isLoading = false
                        // If fetching the profile fails, consider the user not fully authenticated in the app
                        try? self.auth.signOut() // Optionally sign out from Firebase too
                    }
                } else {
                    // User is signed out
                    print("User signed out")
                    self.currentUser = nil
                    self.isAuthenticated = false
                    self.isLoading = false
                }
            }
        }
    }
    
    // MARK: - Sign In
    
    func signIn(email: String, password: String) async {
        guard !email.isEmpty, !password.isEmpty else {
            errorMessage = "Please enter both email and password"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            print("Attempting sign in for: \(email)")
            _ = try await auth.signIn(withEmail: email, password: password)
            print("Firebase sign in successful - auth state handler will fetch profile")
            // Note: The auth state handler will automatically fetch the user profile and set isLoading = false
        } catch {
            let error = handleAuthError(error)
            errorMessage = error
            isLoading = false
            print("Sign in error: \(error)")
        }
    }
    
    // MARK: - Sign Up
    
    func signUp(email: String, password: String, displayName: String, firstName: String, lastName: String) async {
        guard !email.isEmpty, !password.isEmpty, !displayName.isEmpty, !firstName.isEmpty, !lastName.isEmpty else {
            errorMessage = "Please fill in all fields"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            print("Attempting sign up for: \(email)")
            let result = try await auth.createUser(withEmail: email, password: password)
            print("Firebase account created: \(result.user.uid)")
            
            // Create user profile in Firestore
            let newUser = User(
                id: result.user.uid,
                email: email,
                displayName: displayName,
                firstName: firstName,
                lastName: lastName,
                createdAt: Date()
            )
            
            try await createUserProfile(user: newUser)
            print("User profile created in Firestore - auth state handler will authenticate")
            // Note: The auth state handler will automatically fetch the user profile, set isAuthenticated, and set isLoading = false
        } catch {
            let error = handleAuthError(error)
            errorMessage = error
            isLoading = false
            print("Sign up error: \(error)")
        }
    }
    
    // MARK: - Sign Out
    
    func signOut() {
        do {
            try auth.signOut()
            currentUser = nil
            isAuthenticated = false
            print("User signed out successfully")
        } catch {
            errorMessage = "Failed to sign out: \(error.localizedDescription)"
        }
    }
    
    // MARK: - Password Reset
    
    func resetPassword(email: String) async {
        guard !email.isEmpty else {
            errorMessage = "Please enter your email address"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        defer {
            isLoading = false
        }
        
        do {
            try await auth.sendPasswordReset(withEmail: email)
            print("Password reset email sent to: \(email)")
        } catch {
            errorMessage = handleAuthError(error)
            print("Password reset error: \(errorMessage ?? "")")
        }
    }
    
    // MARK: - Update Display Name
    
    func updateDisplayName(_ newDisplayName: String) async {
        guard let user = currentUser, !newDisplayName.isEmpty else {
            errorMessage = "Please enter a valid display name"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        defer {
            isLoading = false
        }
        
        do {
            let userRef = db.collection("users").document(user.id)
            try await userRef.updateData(["displayName": newDisplayName])
            
            // Update local user object
            currentUser?.displayName = newDisplayName
            print("Display name updated to: \(newDisplayName)")
        } catch {
            errorMessage = "Failed to update display name: \(error.localizedDescription)"
            print("Update display name error: \(errorMessage ?? "")")
        }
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
    
    private func fetchUserProfile(userId: String) async throws {
        print("Fetching user profile for: \(userId)")
        let userRef = db.collection("users").document(userId)
        let snapshot = try await userRef.getDocument()
        
        guard snapshot.exists,
              let data = snapshot.data(),
              let email = data["email"] as? String,
              let displayName = data["displayName"] as? String,
              let firstName = data["firstName"] as? String,
              let lastName = data["lastName"] as? String,
              let timestamp = data["createdAt"] as? Timestamp else {
            
            print("User profile not found in Firestore, creating from Firebase Auth")
            // User profile doesn't exist in Firestore, create it from Firebase Auth
            if let firebaseUser = auth.currentUser {
                let newUser = User(
                    id: firebaseUser.uid,
                    email: firebaseUser.email ?? "",
                    displayName: firebaseUser.displayName ?? firebaseUser.email?.components(separatedBy: "@").first ?? "User",
                    firstName: "",
                    lastName: "",
                    createdAt: Date()
                )
                try await createUserProfile(user: newUser)
                currentUser = newUser
                isAuthenticated = true
                print("Created missing user profile")
            } else {
                throw NSError(domain: "AuthManager", code: -1, userInfo: [NSLocalizedDescriptionKey: "No Firebase user found"])
            }
            return
        }
        
        let user = User(
            id: userId,
            email: email,
            displayName: displayName,
            firstName: firstName,
            lastName: lastName,
            createdAt: timestamp.dateValue()
        )
        
        currentUser = user
        isAuthenticated = true
        print("User profile loaded: \(displayName)")
    }
    
    // MARK: - Error Handling
    
    private func handleAuthError(_ error: Error) -> String {
        guard let authError = error as? AuthErrorCode else {
            return error.localizedDescription
        }
        
        switch authError.code {
        case .emailAlreadyInUse:
            return "This email is already registered"
        case .invalidEmail:
            return "Invalid email address"
        case .weakPassword:
            return "Password is too weak (minimum 6 characters)"
        case .userNotFound:
            return "No account found with this email"
        case .wrongPassword:
            return "Incorrect password"
        case .networkError:
            return "Network error. Please check your connection"
        case .tooManyRequests:
            return "Too many attempts. Please try again later"
        default:
            return error.localizedDescription
        }
    }
}

