//
//  EventDetailView.swift
//  Piccy
//

import SwiftUI
import PhotosUI

struct EventDetailView: View {
            // 0 = EventDetail, 1 = OwnerDetail
            @State private var selectedPage = 0
        // Computed property for participant display names
    let event: Event
    var shouldNavigateToRoot: Bool = false
    @Binding var dismissParentBinding: Bool
    @EnvironmentObject var eventViewModel: EventViewModel
    @EnvironmentObject var authManager: AuthManager
    @Environment(\.dismiss) var dismiss
    @State private var navigateToGallery = false
    @State private var showQRCode = false
    @State private var currentEvent: Event?
    @State private var isDismissingSelf = false
    @State private var justDismissedSheet = false
    @State private var showParticipants = false
    @State private var showOwnerDashboard = false
    @State private var showOwnerDetail = false
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var isUploadingPhoto = false
    @State private var uploadError: String? = nil
    @State private var showSlideshow = false
    
    var displayEvent: Event {
        currentEvent ?? event
    }
    
    private var canUploadPhotos: Bool {
        // Owner can always upload
        if authManager.currentUser?.id == displayEvent.ownerId {
            return true
        }
        
        // Participants can only upload during event
        let now = Date()
        return now >= displayEvent.startDate && now <= displayEvent.endDate
    }
    
    private var isEventEnded: Bool {
        Date() > displayEvent.endDate
    }
    
    var body: some View {
        ZStack(alignment: .leading) {
            Color(.systemBackground)
                .ignoresSafeArea()

            // Dimmed overlay when dashboard is open
            if showOwnerDashboard {
                Color.black.opacity(0.35)
                    .ignoresSafeArea()
                    .transition(.opacity)
                    .zIndex(1)
                    .onTapGesture {
                        withAnimation { showOwnerDashboard = false }
                    }
            }

            // Owner Dashboard slides in as a panel
            if showOwnerDashboard {
                OwnerDashboardView(
                    event: displayEvent,
                    authManager: authManager,
                    eventViewModel: eventViewModel,
                    isShowing: $showOwnerDashboard,
                    onSettings: { /* TODO: Implement event settings action */ },
                    onBlacklist: { /* TODO: Implement blacklist action */ },
                    onParticipantTap: { _ in }
                )
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Color(.systemBackground))
                        .shadow(color: Color.black.opacity(0.25), radius: 16, x: 0, y: 4)
                )
                .frame(width: UIScreen.main.bounds.width * 0.7, height: UIScreen.main.bounds.height)
                .transition(.asymmetric(
                    insertion: .move(edge: .leading).combined(with: .opacity),
                    removal: .move(edge: .leading).combined(with: .opacity)
                ))
                .zIndex(2)
            }

            // Main content: paged swipe between event detail and owner detail
            VStack(spacing: 0) {
                TabView(selection: $selectedPage) {
                    // Event Detail Page
                    ScrollView {
                        VStack(spacing: 24) {
                            // Event Header
                            VStack(spacing: 16) {
                                Image(systemName: "party.popper.fill")
                                    .font(.system(size: 60))
                                    .foregroundColor(Color(red: 0.5, green: 0.5, blue: 1.0))
                                Text(displayEvent.name)
                                    .font(.system(size: 28, weight: .bold))
                                    .foregroundColor(.primary)
                                    .multilineTextAlignment(.center)
                                if !displayEvent.description.isEmpty {
                                    Text(displayEvent.description)
                                        .font(.system(size: 16))
                                        .foregroundColor(.secondary)
                                        .multilineTextAlignment(.center)
                                        .padding(.horizontal, 32)
                                }
                            }
                            .padding(.top, 20)
                            // Event Details Cards
                            VStack(spacing: 16) {
                                DetailCard(
                                    icon: "calendar",
                                    title: "Duration",
                                    value: formatDateRange(start: displayEvent.startDate, end: displayEvent.endDate)
                                )
                                DetailCard(
                                    icon: "location.fill",
                                    title: "Location",
                                    value: displayEvent.location.address
                                )
                                DetailCard(
                                    icon: "person.2.fill",
                                    title: "Participants",
                                    value: "\(displayEvent.participantIds.count) joined"
                                )
                            }
                            .padding(.horizontal, 24)
                            // QR Code Button
                            Button(action: { showQRCode = true }) {
                                HStack {
                                    Image(systemName: "qrcode")
                                        .font(.system(size: 18))
                                    Text("Show Event QR Code")
                                        .font(.system(size: 18, weight: .semibold))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color(.secondarySystemGroupedBackground))
                                .foregroundColor(Color(red: 0.5, green: 0.5, blue: 1.0))
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color(red: 0.5, green: 0.5, blue: 1.0), lineWidth: 2)
                                )
                            }
                            .padding(.horizontal, 24)
                            // Action Buttons
                            VStack(spacing: 12) {
                                Button(action: { navigateToGallery = true }) {
                                    HStack {
                                        Image(systemName: "photo.on.rectangle.angled")
                                            .font(.system(size: 18))
                                        Text("View Gallery")
                                            .font(.system(size: 18, weight: .semibold))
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
                                
                                if canUploadPhotos {
                                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                                        HStack {
                                            if isUploadingPhoto {
                                                ProgressView()
                                                    .tint(Color(red: 0.5, green: 0.5, blue: 1.0))
                                            } else {
                                                Image(systemName: "camera.fill")
                                                    .font(.system(size: 18))
                                            }
                                            Text(isUploadingPhoto ? "Uploading..." : "Upload Photo")
                                                .font(.system(size: 18, weight: .semibold))
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 16)
                                        .background(Color(.secondarySystemGroupedBackground))
                                        .foregroundColor(Color(red: 0.5, green: 0.5, blue: 1.0))
                                        .cornerRadius(12)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12)
                                                .stroke(Color(red: 0.5, green: 0.5, blue: 1.0), lineWidth: 2)
                                        )
                                    }
                                    .disabled(isUploadingPhoto)
                                } else {
                                    Text("Photo uploads are only available during the event")
                                        .font(.system(size: 14))
                                        .foregroundColor(.secondary)
                                        .multilineTextAlignment(.center)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 16)
                                }
                                
                                if let error = uploadError {
                                    Text(error)
                                        .font(.system(size: 14))
                                        .foregroundColor(.red)
                                        .padding(.horizontal, 24)
                                }
                            }
                            .padding(.horizontal, 24)
                            .padding(.bottom, 32)
                        }
                    }
                    .tag(0)

                    // Owner Detail Page (only for owner)
                    if authManager.currentUser?.id == displayEvent.ownerId {
                        OwnerDetailView(
                            event: displayEvent,
                            eventViewModel: eventViewModel
                        )
                        .tag(1)
                    }
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))

                // Page indicator (dots)
                HStack(spacing: 8) {
                    Circle()
                        .fill(selectedPage == 0 ? Color.blue : Color.gray.opacity(0.4))
                        .frame(width: 8, height: 8)
                    if authManager.currentUser?.id == displayEvent.ownerId {
                        Circle()
                            .fill(selectedPage == 1 ? Color.blue : Color.gray.opacity(0.4))
                            .frame(width: 8, height: 8)
                    }
                }
                .padding(.top, 8)
                .padding(.bottom, 16)
            }
            .offset(x: showOwnerDashboard ? UIScreen.main.bounds.width * -0.7 : 0)
            .animation(.easeInOut(duration: 0.35), value: showOwnerDashboard)
            .zIndex(0)
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(action: {
                    isDismissingSelf = true
                    if shouldNavigateToRoot {
                        dismissParentBinding = false
                    } else {
                        dismiss()
                    }
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                        Text("Home")
                            .font(.system(size: 16))
                    }
                    .foregroundColor(Color(red: 0.5, green: 0.5, blue: 1.0))
                }
            }
        }
        .gesture(
            DragGesture()
                .onEnded { gesture in
                    if gesture.translation.width > 100 {
                        if !showParticipants {
                            withAnimation { showParticipants = true }
                        } else if showParticipants && authManager.currentUser?.id == displayEvent.ownerId && !showOwnerDashboard {
                            withAnimation {
                                showParticipants = false
                                showOwnerDashboard = true
                            }
                        }
                    } else if gesture.translation.width < -100 {
                        // Left swipe: show slideshow if event ended, otherwise show owner detail
                        if isEventEnded && !showParticipants && !showOwnerDashboard && !showOwnerDetail {
                            showSlideshow = true
                        } else if !showParticipants && !showOwnerDashboard && !showOwnerDetail {
                            withAnimation { showOwnerDetail = true }
                        } else if showOwnerDashboard {
                            withAnimation { showOwnerDashboard = false }
                        } else if showParticipants {
                            withAnimation { showParticipants = false }
                        } else if showOwnerDetail {
                            withAnimation { showOwnerDetail = false }
                        }
                    }
                }
        )
        .navigationDestination(isPresented: $navigateToGallery) {
            EventGalleryView(event: displayEvent)
                .environmentObject(authManager)
        }
        .navigationDestination(isPresented: $showSlideshow) {
            SlideshowView(event: displayEvent)
        }
        }
        .sheet(isPresented: $showQRCode) {
            EventQRCodeView(event: displayEvent)
        }
        .onChange(of: showQRCode) { oldValue, newValue in
            if oldValue && !newValue {
                if shouldNavigateToRoot {
                    isDismissingSelf = true
                    dismissParentBinding = false
                } else {
                    justDismissedSheet = true
                }
            }
        }
        .onAppear {
            if !isDismissingSelf && !justDismissedSheet {
                refreshEvent()
            }
            justDismissedSheet = false
        }
        .refreshable {
            refreshEvent()
        }
        .onChange(of: selectedPhotoItem) { oldValue, newValue in
            if let newValue {
                uploadPhoto(from: newValue)
            }
        }
    }
    
    private func uploadPhoto(from item: PhotosPickerItem) {
        guard let userId = authManager.currentUser?.id else { return }
        
        isUploadingPhoto = true
        uploadError = nil
        
        Task {
            do {
                guard let data = try await item.loadTransferable(type: Data.self),
                      let image = UIImage(data: data) else {
                    uploadError = "Failed to load image"
                    isUploadingPhoto = false
                    return
                }
                
                _ = try await PhotoService.shared.uploadPhoto(
                    eventId: displayEvent.id,
                    uploaderId: userId,
                    image: image,
                    originalImageData: data,
                    eventLocation: displayEvent.location
                )
                
                // Clear selection
                selectedPhotoItem = nil
                isUploadingPhoto = false
                
                // Show success feedback (optional)
                print("Photo uploaded successfully")
            } catch {
                uploadError = "Upload failed: \(error.localizedDescription)"
                isUploadingPhoto = false
            }
        }
    }
    
    private func refreshEvent() {
        Task {
            await eventViewModel.fetchEvent(id: event.id)
            if let fetchedEvent = eventViewModel.currentEvent, fetchedEvent.id == event.id {
                currentEvent = fetchedEvent
            }
        }
    }
    
    private func formatDateRange(start: Date, end: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        
        return "\(formatter.string(from: start)) - \(formatter.string(from: end))"
    }
}

struct DetailCard: View {
    let icon: String
    let title: String
    let value: String
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundColor(Color(red: 0.5, green: 0.5, blue: 1.0))
                .frame(width: 40)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                
                Text(value)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.primary)
            }
            
            Spacer()
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
        .shadow(color: Color(.separator).opacity(0.3), radius: 5, x: 0, y: 2)
    }
}

#Preview {
    NavigationStack {
        EventDetailView(
            event: Event(
                name: "Sarah's Wedding",
                description: "Celebrating our special day with family and friends",
                ownerId: "user123",
                startDate: Date(),
                endDate: Date().addingTimeInterval(86400),
                location: EventLocation(latitude: 0, longitude: 0, address: "The Grand Hotel, New York"),
                participantIds: ["user1", "user2", "user3"]
            ),
            dismissParentBinding: .constant(true)
        )
        .environmentObject(EventViewModel())
        .environmentObject(AuthManager())
    }
}

