//
//  SlideshowView.swift
//  Piccy
//

import SwiftUI

struct SlideshowView: View {
    let event: Event
    @State private var photos: [Photo] = []
    @State private var currentIndex = 0
    @State private var isLoading = true
    @State private var timer: Timer?
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()
            
            if isLoading {
                ProgressView()
                    .scaleEffect(1.5)
                    .tint(.white)
            } else if photos.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                    Text("No photos to display")
                        .font(.system(size: 18))
                        .foregroundColor(.gray)
                }
            } else {
                // Photo display with vertical scrolling
                ScrollViewReader { proxy in
                        ScrollView(.vertical, showsIndicators: false) {
                            VStack(spacing: 40) {
                                ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
                                    AsyncImage(url: URL(string: photo.imageUrl)) { phase in
                                        switch phase {
                                        case .empty:
                                            Rectangle()
                                                .fill(Color(.systemBackground))
                                                .frame(maxWidth: .infinity)
                                                .frame(height: UIScreen.main.bounds.height - 100)
                                                .overlay(
                                                    ProgressView()
                                                        .scaleEffect(1.5)
                                                )
                                        case .success(let image):
                                            image
                                                .resizable()
                                                .aspectRatio(contentMode: .fit)
                                                .cornerRadius(12)
                                                .padding(.horizontal, 20)
                                        case .failure:
                                            Rectangle()
                                                .fill(Color(.systemBackground))
                                                .frame(maxWidth: .infinity)
                                                .frame(height: UIScreen.main.bounds.height - 100)
                                                .overlay(
                                                    VStack(spacing: 12) {
                                                        Image(systemName: "exclamationmark.triangle")
                                                            .font(.system(size: 50))
                                                            .foregroundColor(.gray)
                                                        Text("Failed to load")
                                                            .foregroundColor(.gray)
                                                    }
                                                )
                                        @unknown default:
                                            Rectangle()
                                                .fill(Color(.systemBackground))
                                                .frame(maxWidth: .infinity)
                                                .frame(height: UIScreen.main.bounds.height - 100)
                                        }
                                    }
                                    .id(index)
                                }
                            }
                        }
                        .onChange(of: currentIndex) { oldValue, newValue in
                            withAnimation(.easeInOut(duration: 1.0)) {
                                proxy.scrollTo(newValue, anchor: .center)
                            }
                        }
                        .onAppear {
                            if !photos.isEmpty {
                                proxy.scrollTo(0, anchor: .center)
                            }
                        }
                    }
            }
        }
        .onAppear {
            loadPhotos()
        }
        .onDisappear {
            stopTimer()
        }
    }
    
    private func loadPhotos() {
        Task {
            do {
                let fetchedPhotos = try await PhotoService.shared.fetchPhotosForEvent(eventId: event.id)
                await MainActor.run {
                    photos = fetchedPhotos
                    isLoading = false
                    if !photos.isEmpty {
                        startTimer()
                    }
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                }
            }
        }
    }
    
    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { _ in
            withAnimation {
                currentIndex = (currentIndex + 1) % photos.count
            }
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}

#Preview {
    SlideshowView(event: Event(
        name: "Sample Event",
        description: "Test event",
        ownerId: "user123",
        startDate: Date(),
        endDate: Date(),
        location: EventLocation(latitude: 0, longitude: 0, address: "Test Location")
    ))
}
