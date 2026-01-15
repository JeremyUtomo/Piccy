//
//  StartView.swift
//  Piccy
//

import SwiftUI

struct StartView: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var selectedAction: UserAction?
    @State private var showMyEvents = false
    @State private var showAccount = false
    @State private var pendingAction: UserAction?
    
    enum UserAction: Identifiable, Hashable { // Added Hashable conformance to fix the "Unexpected ',' separator"
        case createEvent
        case joinEvent
        
        var id: Self { self }
    }
    
    // Extension to create a binding for `isPresented` from `selectedAction`
    private func isActionBinding(_ action: UserAction) -> Binding<Bool> {
        Binding<Bool>(
            get: { selectedAction == action },
            set: { newValue in
                if !newValue {
                    // Only clear selectedAction if the action being dismissed is the current one
                    if selectedAction == action {
                        selectedAction = nil
                    }
                } else if newValue && selectedAction != action {
                    // If it becomes true and it's not already the action, set it
                    selectedAction = action
                }
            }
        )
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background color matching Piccy logo
                Color(red: 2/255, green: 112/255, blue: 253/255)
                    .ignoresSafeArea()
                
                VStack(spacing: 40) {
                    // Profile icon in top right
                    HStack {
                        Spacer()
                        Button(action: { 
                            if authManager.isAuthenticated {
                                showAccount = true
                            } else {
                                selectedAction = .createEvent  // Use any action to trigger LoginView
                            }
                        }) {
                            Image(systemName: "person.circle.fill")
                                .font(.system(size: 32))
                                .foregroundColor(.white)
                        }
                        .padding(.trailing, 24)
                        .padding(.top, 8)
                    }
                    
                    Spacer()
                    
                    // Logo and Title
                    VStack(spacing: 16) {
                        Image("PiccyLogo")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 120, height: 120)
                        
                        Text("Piccy")
                            .font(.system(size: 48, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        
                        Text("Share moments together")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(.white.opacity(0.9))
                    }
                    
                    Spacer()
                    
                    // Action Buttons
                    VStack(spacing: 16) {
                        ActionButton(
                            title: "Create Event",
                            icon: "plus.circle.fill",
                            action: { 
                                if authManager.isAuthenticated {
                                    selectedAction = .createEvent
                                } else {
                                    pendingAction = .createEvent
                                    // Navigate to login, but clear selectedAction first
                                    // so onChange can trigger navigation after auth
                                    selectedAction = nil
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                        selectedAction = .createEvent
                                    }
                                }
                            }
                        )
                        
                        ActionButton(
                            title: "Join Event",
                            icon: "qrcode.viewfinder",
                            action: { 
                                if authManager.isAuthenticated {
                                    selectedAction = .joinEvent
                                } else {
                                    pendingAction = .joinEvent
                                    // Navigate to login, but clear selectedAction first
                                    // so onChange can trigger navigation after auth
                                    selectedAction = nil
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                        selectedAction = .joinEvent
                                    }
                                }
                            }
                        )
                        
                        // My Events button
                        Button(action: { 
                            if authManager.isAuthenticated {
                                showMyEvents = true
                            } else {
                                selectedAction = .createEvent // Trigger login
                            }
                        }) {
                            HStack {
                                Image(systemName: "rectangle.stack.fill")
                                    .font(.system(size: 16))
                                Text("My Events")
                                    .font(.system(size: 16, weight: .medium))
                            }
                            .foregroundColor(.white)
                            .padding(.top, 8)
                        }
                    }
                    .padding(.horizontal, 32)
                    
                    Spacer()
                }
            }
            .navigationDestination(item: $selectedAction) { action in
                // Check current auth status directly instead of using a flag
                if authManager.isAuthenticated {
                    // User is already authenticated, go directly to the destination
                    switch action {
                    case .createEvent:
                        CreateEventView(isPresented: isActionBinding(.createEvent))
                    case .joinEvent:
                        JoinEventView(isPresented: isActionBinding(.joinEvent))
                    }
                } else {
                    // User needs to login first
                    switch action {
                    case .createEvent:
                        LoginView(action: .create)
                    case .joinEvent:
                        LoginView(action: .join)
                    }
                }
            }
            .navigationDestination(isPresented: $showAccount) {
                AccountView()
            }
            .navigationDestination(isPresented: $showMyEvents) {
                MyEventsView()
                    .environmentObject(authManager)
            }
            .onChange(of: authManager.isAuthenticated) { oldValue, newValue in
                // When user just authenticated, navigate to the pending action
                if !oldValue && newValue, let pending = pendingAction {
                    // Clear first to ensure state change is detected
                    selectedAction = nil
                    pendingAction = nil
                    // Then navigate to the pending action
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        selectedAction = pending
                    }
                }
            }
        }
    }
}

struct ActionButton: View {
    let title: String
    let icon: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 24))
                
                Text(title)
                    .font(.system(size: 20, weight: .semibold))
                
                Spacer()
                
                Image(systemName: "arrow.right")
                    .font(.system(size: 16, weight: .semibold))
            }
            .foregroundColor(Color(red: 0.5, green: 0.5, blue: 1.0))
            .padding(20)
            .frame(maxWidth: .infinity)
            .background(Color.white)
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
        }
    }
}

#Preview {
    StartView()
        .environmentObject(AuthManager())
}

