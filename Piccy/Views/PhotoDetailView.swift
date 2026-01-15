//
//  PhotoDetailView.swift
//  Piccy
//

import SwiftUI

struct PhotoDetailView: View {
    let photo: Photo
    let event: Event
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authManager: AuthManager
    @State private var isDeleting = false
    @State private var showDeleteConfirmation = false
    @State private var uploaderName: String = ""
    @State private var isLoadingUploader = true
    var onPhotoDeleted: (() -> Void)?
    
    private var isOwner: Bool {
        authManager.currentUser?.id == event.ownerId
    }
    
    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                HStack {
                    Spacer()
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(.secondary)
                    }
                    .padding()
                }
                
                Spacer()
                
                // Photo
                AsyncImage(url: URL(string: photo.imageUrl)) { phase in
                    switch phase {
                    case .empty:
                        ProgressView()
                            .scaleEffect(1.5)
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .cornerRadius(12)
                            .padding(.horizontal, 20)
                    case .failure(let error):
                        VStack(spacing: 12) {
                            Image(systemName: "exclamationmark.triangle")
                                .font(.system(size: 50))
                                .foregroundColor(.orange)
                            Text("Failed to load image")
                                .foregroundColor(.secondary)
                            Text(error.localizedDescription)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }
                    @unknown default:
                        ProgressView()
                    }
                }
                .id(photo.id) // Force reload when photo changes
                
                Spacer()
                
                // Info Section
                VStack(spacing: 16) {
                    // Uploader info
                    HStack(spacing: 12) {
                        Image(systemName: "person.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(Color(red: 0.5, green: 0.5, blue: 1.0))
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Uploaded by")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                            if isLoadingUploader {
                                ProgressView()
                                    .scaleEffect(0.8)
                            } else {
                                Text(uploaderName)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.primary)
                            }
                        }
                        
                        Spacer()
                        
                        // Verification badge
                        if photo.location != nil {
                            HStack(spacing: 6) {
                                Image(systemName: photo.isVerified ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                    .foregroundColor(photo.isVerified ? .green : .orange)
                                Text(photo.isVerified ? "Verified" : "Unverified")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(photo.isVerified ? .green : .orange)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(
                                (photo.isVerified ? Color.green : Color.orange).opacity(0.15)
                            )
                            .cornerRadius(8)
                        }
                    }
                    .padding(.horizontal, 24)
                    
                    // Delete button (only for event owner)
                    if isOwner {
                        Button(action: { showDeleteConfirmation = true }) {
                            HStack {
                                if isDeleting {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Image(systemName: "trash.fill")
                                }
                                Text(isDeleting ? "Deleting..." : "Delete Photo")
                                    .font(.system(size: 16, weight: .semibold))
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.red)
                            .cornerRadius(12)
                        }
                        .disabled(isDeleting)
                        .padding(.horizontal, 24)
                        .padding(.top, 8)
                    }
                }
                .padding(.bottom, 32)
            }
        }
        .alert("Delete Photo", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                deletePhoto()
            }
        } message: {
            Text("Are you sure you want to delete this photo? This action cannot be undone.")
        }
        .onAppear {
            loadUploaderName()
        }
    }
    
    private func loadUploaderName() {
        Task {
            do {
                let user = try await AuthService.shared.fetchUserProfile(userId: photo.uploaderId)
                await MainActor.run {
                    uploaderName = user.displayName
                    isLoadingUploader = false
                }
            } catch {
                print("PhotoDetailView: Error fetching uploader: \(error)")
                await MainActor.run {
                    uploaderName = "Unknown User"
                    isLoadingUploader = false
                }
            }
        }
    }
    
    private func deletePhoto() {
        isDeleting = true
        Task {
            do {
                try await PhotoService.shared.deletePhoto(photoId: photo.id)
                await MainActor.run {
                    onPhotoDeleted?()
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    isDeleting = false
                    // Could show error alert here
                    print("PhotoDetailView: Error deleting photo: \(error)")
                }
            }
        }
    }
}

#Preview {
    PhotoDetailView(
        photo: Photo(
            eventId: "event123",
            uploaderId: "user123",
            imageUrl: "https://picsum.photos/800",
            thumbnailUrl: "https://picsum.photos/400",
            capturedAt: Date(),
            location: PhotoLocation(latitude: 0, longitude: 0),
            isVerified: true
        ),
        event: Event(
            name: "Sample Event",
            description: "Test event",
            ownerId: "owner123",
            startDate: Date(),
            endDate: Date(),
            location: EventLocation(latitude: 0, longitude: 0, address: "Test Location")
        )
    )
}
