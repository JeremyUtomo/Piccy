//
//  EventGalleryView.swift
//  Piccy
//

import SwiftUI
import PhotosUI
import Combine

struct EventGalleryView: View {
    let event: Event
    @EnvironmentObject var authManager: AuthManager
    @State private var photos: [Photo] = []
    @State private var isLoading = true
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var isUploadingPhoto = false
    @State private var uploadError: String? = nil
    @State private var showPhotoDetail = false
    @State private var selectedPhoto: Photo? = nil
    
    // Grid layout
    private let columns = [
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2)
    ]
    
    private var canUploadPhotos: Bool {
        // Owner can always upload
        if authManager.currentUser?.id == event.ownerId {
            return true
        }
        
        // Participants can only upload during event
        // Check current time directly each time this is evaluated
        let now = Date()
        let canUpload = now >= event.startDate && now <= event.endDate
        
        // Debug logging
        print("EventGalleryView: Checking upload permission")
        print("EventGalleryView: Current time: \(now)")
        print("EventGalleryView: Event start: \(event.startDate)")
        print("EventGalleryView: Event end: \(event.endDate)")
        print("EventGalleryView: Is during event: \(canUpload)")
        print("EventGalleryView: User is owner: \(authManager.currentUser?.id == event.ownerId)")
        
        return canUpload
    }
    
    var body: some View {
        ZStack {
            // Changed to an adaptive system background color
            Color(.systemBackground)
                .ignoresSafeArea()
            
            if photos.isEmpty {
                // Empty state
                VStack(spacing: 16) {
                    if isLoading {
                        ProgressView()
                            .scaleEffect(1.5)
                        Text("Loading photos...")
                            .font(.system(size: 16))
                            .foregroundColor(.secondary)
                            .padding(.top, 8)
                    } else {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 80))
                            .foregroundColor(.gray.opacity(0.5))
                        
                        Text("No photos yet")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundColor(.primary)
                        
                        Text("Be the first to share a moment!")
                            .font(.system(size: 16))
                            .foregroundColor(.secondary)
                        
                        if canUploadPhotos {
                            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                                HStack {
                                    if isUploadingPhoto {
                                        ProgressView()
                                            .tint(.white)
                                    } else {
                                        Image(systemName: "camera.fill")
                                    }
                                    Text(isUploadingPhoto ? "Uploading..." : "Upload Photo")
                                        .font(.system(size: 16, weight: .semibold))
                                }
                                .foregroundColor(.white)
                                .padding(.horizontal, 24)
                                .padding(.vertical, 12)
                                .background(
                                    LinearGradient(
                                        colors: [Color(red: 0.4, green: 0.6, blue: 1.0), Color(red: 0.6, green: 0.4, blue: 1.0)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .cornerRadius(12)
                            }
                            .disabled(isUploadingPhoto)
                            .padding(.top, 8)
                        } else {
                            Text("Photo uploads are only available during the event")
                                .font(.system(size: 14))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                                .padding(.top, 8)
                        }
                        
                        if let error = uploadError {
                            Text(error)
                                .font(.system(size: 14))
                                .foregroundColor(.red)
                                .padding(.top, 8)
                        }
                    }
                }
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 2) {
                        ForEach(photos) { photo in
                            ZStack(alignment: .topTrailing) {
                                AsyncImage(url: URL(string: photo.thumbnailUrl)) { phase in
                                    switch phase {
                                    case .empty:
                                        Rectangle()
                                            .fill(Color(.systemFill))
                                            .aspectRatio(1, contentMode: .fill)
                                            .overlay(
                                                ProgressView()
                                                    .scaleEffect(0.8)
                                            )
                                    case .success(let image):
                                        image
                                            .resizable()
                                            .aspectRatio(contentMode: .fill)
                                            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
                                            .clipped()
                                            .aspectRatio(1, contentMode: .fill)
                                    case .failure:
                                        Rectangle()
                                            .fill(Color(.systemFill))
                                            .aspectRatio(1, contentMode: .fill)
                                            .overlay(
                                                Image(systemName: "exclamationmark.triangle")
                                                    .foregroundColor(.orange)
                                            )
                                    @unknown default:
                                        Rectangle()
                                            .fill(Color(.systemFill))
                                            .aspectRatio(1, contentMode: .fill)
                                    }
                                }
                                .id(photo.id)
                                
                                // Verification badge
                                if photo.location != nil {
                                    Image(systemName: photo.isVerified ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                        .foregroundColor(photo.isVerified ? .green : .orange)
                                        .background(
                                            Circle()
                                                .fill(Color.white)
                                                .padding(2)
                                        )
                                        .font(.system(size: 16))
                                        .padding(4)
                                }
                            }
                            .onTapGesture {
                                showPhotoDetail(for: photo)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(event.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                if canUploadPhotos {
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        if isUploadingPhoto {
                            ProgressView()
                                .tint(Color(red: 0.5, green: 0.5, blue: 1.0))
                        } else {
                            Image(systemName: "camera.fill")
                                .foregroundColor(Color(red: 0.5, green: 0.5, blue: 1.0))
                        }
                    }
                    .disabled(isUploadingPhoto)
                }
            }
        }
        .onAppear {
            loadPhotos()
        }
        .refreshable {
            loadPhotos()
        }
        .onChange(of: selectedPhotoItem) { oldValue, newValue in
            if let newValue {
                uploadPhoto(from: newValue)
            }
        }
        .sheet(isPresented: $showPhotoDetail) {
            if let photo = selectedPhoto {
                PhotoDetailView(
                    photo: photo,
                    event: event,
                    onPhotoDeleted: {
                        photos.removeAll { $0.id == photo.id }
                    }
                )
                .environmentObject(authManager)
                .id(photo.id) // Force view recreation for each photo
            }
        }
        .onChange(of: showPhotoDetail) { oldValue, newValue in
            if !newValue {
                // Clear selected photo when sheet is dismissed
                selectedPhoto = nil
            }
        }
    }
    
    private func loadPhotos() {
        isLoading = true
        print("EventGalleryView: Loading photos for event: \(event.id)")
        Task {
            do {
                let fetchedPhotos = try await PhotoService.shared.fetchPhotosForEvent(eventId: event.id)
                print("EventGalleryView: Loaded \(fetchedPhotos.count) photos")
                await MainActor.run {
                    photos = fetchedPhotos
                    isLoading = false
                    print("EventGalleryView: UI updated with \(photos.count) photos")
                }
            } catch {
                print("EventGalleryView: ERROR loading photos: \(error)")
                print("EventGalleryView: Error details: \(error.localizedDescription)")
                await MainActor.run {
                    uploadError = "Failed to load photos: \(error.localizedDescription)"
                    isLoading = false
                }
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
                    await MainActor.run {
                        uploadError = "Failed to load image"
                        isUploadingPhoto = false
                    }
                    return
                }
                
                // Create optimistic photo placeholder with local image URL
                let tempId = UUID().uuidString
                let optimisticPhoto = Photo(
                    id: tempId,
                    eventId: event.id,
                    uploaderId: userId,
                    imageUrl: "temp://\(tempId)",
                    thumbnailUrl: "temp://\(tempId)",
                    capturedAt: Date()
                )
                
                // Show photo immediately in gallery
                await MainActor.run {
                    photos.insert(optimisticPhoto, at: 0)
                }
                
                // Upload in background
                let newPhoto = try await PhotoService.shared.uploadPhoto(
                    eventId: event.id,
                    uploaderId: userId,
                    image: image,
                    originalImageData: data,
                    eventLocation: event.location
                )
                
                // Replace optimistic photo with real one
                await MainActor.run {
                    if let index = photos.firstIndex(where: { $0.id == tempId }) {
                        photos[index] = newPhoto
                    }
                    selectedPhotoItem = nil
                    isUploadingPhoto = false
                }
            } catch {
                // Remove optimistic photo on error
                await MainActor.run {
                    photos.removeAll { $0.imageUrl.hasPrefix("temp://") }
                    uploadError = "Upload failed: \(error.localizedDescription)"
                    isUploadingPhoto = false
                }
            }
        }
    }
    
    private func showPhotoDetail(for photo: Photo) {
        selectedPhoto = photo
        showPhotoDetail = true
    }
}

#Preview {
    NavigationStack {
        EventGalleryView(event: Event(
            name: "Sample Event",
            description: "Test event",
            ownerId: "user123",
            startDate: Date(),
            endDate: Date(),
            location: EventLocation(latitude: 0, longitude: 0, address: "Test Location")
        ))
    }
}

