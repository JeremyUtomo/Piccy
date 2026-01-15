//
//  AccountView.swift
//  Piccy
//

import SwiftUI

struct AccountView: View {
    @EnvironmentObject var authManager: AuthManager
    @Environment(\.dismiss) var dismiss
    
    @State private var showUpdateNameAlert = false
    @State private var showResetPasswordAlert = false
    @State private var showSignOutConfirmation = false
    @State private var newDisplayName = ""
    @State private var resetEmail = ""
    @State private var showSuccessMessage = false
    @State private var successMessage = ""
    
    var body: some View {
        ZStack {
            // Changed to an adaptive system background color
            Color(.systemBackground)
                .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    // Profile Header
                    VStack(spacing: 16) {
                        Image(systemName: "person.circle.fill")
                            .font(.system(size: 80))
                            .foregroundColor(Color(red: 0.5, green: 0.5, blue: 1.0)) // Custom accent color, keeping as is
                        
                        if let user = authManager.currentUser {
                            Text(user.displayName)
                                .font(.system(size: 28, weight: .bold))
                                .foregroundColor(.primary)
                            
                            Text(user.email)
                                .font(.system(size: 16))
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.top, 40)
                    .padding(.bottom, 20)
                    
                    // Account Actions
                    VStack(spacing: 12) {
                        AccountButton(
                            icon: "pencil",
                            title: "Change Username",
                            subtitle: "Update your display name",
                            color: .blue,
                            action: {
                                newDisplayName = authManager.currentUser?.displayName ?? ""
                                showUpdateNameAlert = true
                            }
                        )
                        
                        AccountButton(
                            icon: "lock.rotation",
                            title: "Reset Password",
                            subtitle: "Send password reset email",
                            color: .orange,
                            action: {
                                resetEmail = authManager.currentUser?.email ?? ""
                                showResetPasswordAlert = true
                            }
                        )
                        
                        AccountButton(
                            icon: "arrow.right.square",
                            title: "Sign Out",
                            subtitle: "Log out of your account",
                            color: .red,
                            action: {
                                showSignOutConfirmation = true
                            }
                        )
                    }
                    .padding(.horizontal, 24)
                    
                    if let error = authManager.errorMessage {
                        Text(error)
                            .font(.system(size: 14))
                            .foregroundColor(.red)
                            .padding(.horizontal, 24)
                            .padding(.top, 8)
                    }
                    
                    if showSuccessMessage {
                        Text(successMessage)
                            .font(.system(size: 14))
                            .foregroundColor(.green)
                            .padding(.horizontal, 24)
                            .padding(.top, 8)
                    }
                }
            }
        }
        .navigationTitle("Account")
        .navigationBarTitleDisplayMode(.large)
        .alert("Change Username", isPresented: $showUpdateNameAlert) {
            TextField("New display name", text: $newDisplayName)
            Button("Cancel", role: .cancel) { }
            Button("Update") {
                Task {
                    await authManager.updateDisplayName(newDisplayName)
                    if authManager.errorMessage == nil {
                        successMessage = "Username updated successfully!"
                        showSuccessMessage = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                            showSuccessMessage = false
                        }
                    }
                }
            }
        } message: {
            Text("Enter your new display name")
        }
        .alert("Reset Password", isPresented: $showResetPasswordAlert) {
            TextField("Email", text: $resetEmail)
            Button("Cancel", role: .cancel) { }
            Button("Send Reset Email") {
                Task {
                    await authManager.resetPassword(email: resetEmail)
                    if authManager.errorMessage == nil {
                        successMessage = "Password reset email sent! Check your inbox."
                        showSuccessMessage = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                            showSuccessMessage = false
                        }
                    }
                }
            }
        } message: {
            Text("A password reset link will be sent to your email")
        }
        .alert("Sign Out", isPresented: $showSignOutConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Sign Out", role: .destructive) {
                authManager.signOut()
                dismiss()
            }
        } message: {
            Text("Are you sure you want to sign out?")
        }
    }
}

struct AccountButton: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 24))
                    .foregroundColor(color)
                    .frame(width: 40)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.primary)
                    
                    Text(subtitle)
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.secondary)
            }
            .padding(20)
            // Changed to adaptive grouped background color
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(12)
            // Changed to adaptive shadow color
            .shadow(color: Color(.separator).opacity(0.3), radius: 5, x: 0, y: 2)
        }
    }
}

#Preview {
    NavigationStack {
        AccountView()
            .environmentObject(AuthManager())
    }
}

