//
//  LoginView.swift
//  Piccy
//

import SwiftUI

struct LoginView: View {
    enum AuthAction {
        case create
        case join
    }
    
    let action: AuthAction
    
    @EnvironmentObject var authManager: AuthManager
    @Environment(\.dismiss) var dismiss
    
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var displayName = ""
    @State private var firstName = ""
    @State private var lastName = ""
    @State private var isSignUp = false
    @State private var passwordError: String?
    @State private var currentStep = 1
    
    var body: some View {
        ZStack {
            // Changed to an adaptive system background color
            Color(.systemBackground)
                .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 8) {
                        Text(isSignUp ? "Create Account" : "Welcome Back")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundColor(.primary)
                        
                        Text(action == .create ? "Create your event" : "Join the fun")
                            .font(.system(size: 16))
                            .foregroundColor(.secondary)
                        
                        // Step indicator for sign up
                        if isSignUp {
                            HStack(spacing: 8) {
                                ForEach(1...3, id: \.self) { step in
                                    Circle()
                                        // Changed inactive step color to an adaptive system fill
                                        .fill(step <= currentStep ? Color(red: 0.5, green: 0.5, blue: 1.0) : Color(.tertiarySystemFill))
                                        .frame(width: 10, height: 10)
                                }
                            }
                            .padding(.top, 8)
                        }
                    }
                    .padding(.top, 40)
                    
                    // Form
                    VStack(spacing: 16) {
                        if isSignUp {
                            // Step 1: First and Last Name
                            if currentStep == 1 {
                                InputField(
                                    icon: "person.fill",
                                    placeholder: "First Name",
                                    text: $firstName
                                )
                                
                                InputField(
                                    icon: "person.fill",
                                    placeholder: "Last Name",
                                    text: $lastName
                                )
                            }
                            
                            // Step 2: Username and Email
                            if currentStep == 2 {
                                InputField(
                                    icon: "person.fill",
                                    placeholder: "Display Name",
                                    text: $displayName
                                )
                                
                                InputField(
                                    icon: "envelope.fill",
                                    placeholder: "Email",
                                    text: $email,
                                    keyboardType: .emailAddress
                                )
                            }
                            
                            // Step 3: Password
                            if currentStep == 3 {
                                InputField(
                                    icon: "lock.fill",
                                    placeholder: "Password",
                                    text: $password,
                                    isSecure: true
                                )
                                
                                InputField(
                                    icon: "lock.fill",
                                    placeholder: "Confirm Password",
                                    text: $confirmPassword,
                                    isSecure: true
                                )
                            }
                        } else {
                            // Sign in form (no steps)
                            InputField(
                                icon: "envelope.fill",
                                placeholder: "Email",
                                text: $email,
                                keyboardType: .emailAddress
                            )
                            
                            InputField(
                                icon: "lock.fill",
                                placeholder: "Password",
                                text: $password,
                                isSecure: true
                            )
                        }
                        
                        if let error = passwordError {
                            Text(error)
                                .font(.system(size: 14))
                                .foregroundColor(.red)
                                .padding(.horizontal)
                                .multilineTextAlignment(.leading)
                        }
                        
                        if let error = authManager.errorMessage {
                            Text(error)
                                .font(.system(size: 14))
                                .foregroundColor(.red)
                                .padding(.horizontal)
                        }
                        
                        // Navigation buttons for sign up
                        if isSignUp {
                            HStack(spacing: 12) {
                                // Back button (only show if not on first step)
                                if currentStep > 1 {
                                    Button(action: {
                                        withAnimation {
                                            currentStep -= 1
                                            passwordError = nil
                                        }
                                    }) {
                                        Text("Back")
                                            .font(.system(size: 18, weight: .semibold))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 16)
                                            // Changed to adaptive system fill color
                                            .background(Color(.tertiarySystemFill))
                                            .foregroundColor(.primary)
                                            .cornerRadius(12)
                                    }
                                }
                                
                                // Next/Sign Up button
                                Button(action: {
                                    if currentStep < 3 {
                                        handleNextStep()
                                    } else {
                                        handleAuthentication()
                                    }
                                }) {
                                    HStack {
                                        if authManager.isLoading {
                                            ProgressView()
                                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        } else {
                                            Text(currentStep < 3 ? "Next" : "Sign Up")
                                                .font(.system(size: 18, weight: .semibold))
                                        }
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 16)
                                    .background(
                                        LinearGradient(
                                            colors: [Color(red: 0.4, green: 0.6, blue: 1.0), Color(red: 0.6, green: 0.4, blue: 1.0)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .foregroundColor(.white)
                                    .cornerRadius(12)
                                }
                                .disabled(authManager.isLoading)
                            }
                            .padding(.top, 8)
                        } else {
                            // Sign in button (no steps)
                            Button(action: handleAuthentication) {
                                HStack {
                                    if authManager.isLoading {
                                        ProgressView()
                                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    } else {
                                        Text("Sign In")
                                            .font(.system(size: 18, weight: .semibold))
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(
                                    LinearGradient(
                                        colors: [Color(red: 0.4, green: 0.6, blue: 1.0), Color(red: 0.6, green: 0.4, blue: 1.0)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .foregroundColor(.white)
                                .cornerRadius(12)
                            }
                            .disabled(authManager.isLoading)
                            .padding(.top, 8)
                        }
                        
                        Button(action: { 
                            withAnimation {
                                isSignUp.toggle()
                                currentStep = 1
                                passwordError = nil
                            }
                        }) {
                            Text(isSignUp ? "Already have an account? Sign In" : "Don't have an account? Sign Up")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(Color(red: 0.5, green: 0.5, blue: 1.0)) // Custom accent color, keeping as is
                        }
                    }
                    .padding(.horizontal, 32)
                }
            }
        }
        .onChange(of: authManager.isAuthenticated) { _, isAuth in
            if isAuth {
                // User authenticated, dismiss LoginView and let StartView handle navigation
                dismiss()
            }
        }
    }
    
    private func handleNextStep() {
        passwordError = nil
        
        // Validate current step
        switch currentStep {
        case 1:
            if firstName.isEmpty || lastName.isEmpty {
                passwordError = "Please enter both first and last name"
                return
            }
        case 2:
            if displayName.isEmpty || email.isEmpty {
                passwordError = "Please enter both display name and email"
                return
            }
            if !email.contains("@") {
                passwordError = "Please enter a valid email address"
                return
            }
        default:
            break
        }
        
        withAnimation {
            currentStep += 1
        }
    }
    
    private func handleAuthentication() {
        // Clear previous password error
        passwordError = nil
        
        Task {
            if isSignUp {
                // Validate fields
                if firstName.isEmpty || lastName.isEmpty || displayName.isEmpty {
                    passwordError = "Please fill in all fields"
                    return
                }
                
                // Validate password
                if let error = validatePassword(password, confirmPassword: confirmPassword) {
                    passwordError = error
                    return
                }
                await authManager.signUp(email: email, password: password, displayName: displayName, firstName: firstName, lastName: lastName)
            } else {
                await authManager.signIn(email: email, password: password)
            }
        }
    }
    
    private func validatePassword(_ password: String, confirmPassword: String) -> String? {
        // Check minimum length
        guard password.count >= 8 else {
            return "Password must be at least 8 characters"
        }
        
        // Check for at least one uppercase letter
        guard password.contains(where: { $0.isUppercase }) else {
            return "Password must contain at least one uppercase letter"
        }
        
        // Check for at least one lowercase letter
        guard password.contains(where: { $0.isLowercase }) else {
            return "Password must contain at least one lowercase letter"
        }
        
        // Check for at least one non-letter character (number or special character)
        guard password.contains(where: { !$0.isLetter }) else {
            return "Password must contain at least one number or special character"
        }
        
        // Check passwords match
        guard password == confirmPassword else {
            return "Passwords do not match"
        }
        
        return nil
    }
}

struct InputField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var isSecure: Bool = false
    var keyboardType: UIKeyboardType = .default
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.gray)
                .frame(width: 20)
            
            if isSecure {
                SecureField(placeholder, text: $text)
            } else {
                TextField(placeholder, text: $text)
                    .keyboardType(keyboardType)
                    .autocapitalization(.none)
            }
        }
        .padding(16)
        // Changed to adaptive grouped background color
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
        // Changed to adaptive shadow color
        .shadow(color: Color(.separator).opacity(0.3), radius: 5, x: 0, y: 2)
    }
}

#Preview {
    NavigationStack {
        LoginView(action: .create)
            .environmentObject(AuthManager())
    }
}

