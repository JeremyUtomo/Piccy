//
//  PhotoService.swift
//  Piccy
//

import Foundation
import FirebaseFirestore
import FirebaseStorage
import UIKit
import ImageIO
import CoreLocation

class PhotoService {
    static let shared = PhotoService()
    
    private let db = Firestore.firestore()
    private let storage = Storage.storage()
    
    private init() {}
    
    // MARK: - Upload Photo
    
    func uploadPhoto(eventId: String, uploaderId: String, image: UIImage, originalImageData: Data?, eventLocation: EventLocation) async throws -> Photo {
        print("PhotoService: Starting photo upload for event: \(eventId)")
        print("PhotoService: Uploader ID: \(uploaderId)")
        
        // Resize image to max 1920px for faster upload
        let resizedImage = resizeImage(image, maxDimension: 1920)
        print("PhotoService: Image resized to \(resizedImage.size)")
        
        // Compress image with lower quality for faster upload
        guard let imageData = resizedImage.jpegData(compressionQuality: 0.6) else {
            print("PhotoService: ERROR - Failed to compress image")
            throw NSError(domain: "PhotoService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to compress image"])
        }
        print("PhotoService: Image compressed successfully (\(imageData.count) bytes)")
        
        // Create small thumbnail (320px) for fast loading in gallery
        let thumbnailImage = resizeImage(image, maxDimension: 320)
        guard let thumbnailData = thumbnailImage.jpegData(compressionQuality: 0.5) else {
            print("PhotoService: ERROR - Failed to create thumbnail")
            throw NSError(domain: "PhotoService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to create thumbnail"])
        }
        print("PhotoService: Thumbnail created successfully (\(thumbnailData.count) bytes)")
        
        let photoId = UUID().uuidString
        print("PhotoService: Generated photo ID: \(photoId)")
        
        // Extract location and captured date from image metadata
        var photoLocation: PhotoLocation? = nil
        var isLocationVerified = false
        var imageCapturedAt: Date? = nil // Variable to store captured date from metadata
        
        // Use original image data if available, otherwise try to get from UIImage
        let metadataSource = originalImageData ?? image.jpegData(compressionQuality: 1.0)
        
        if let imageData = metadataSource,
           let imageSource = CGImageSourceCreateWithData(imageData as CFData, nil),
           let metadata = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, nil) as? [String: Any] {
            
            print("PhotoService: Successfully extracted image metadata")
            print("PhotoService: Metadata keys: \(metadata.keys)")
            
            // GPS data extraction
            if let gpsData = metadata[kCGImagePropertyGPSDictionary as String] as? [String: Any] {
                print("PhotoService: GPS dictionary found: \(gpsData.keys)")
                if let latitude = gpsData[kCGImagePropertyGPSLatitude as String] as? Double,
                   let longitude = gpsData[kCGImagePropertyGPSLongitude as String] as? Double,
                   let latitudeRef = gpsData[kCGImagePropertyGPSLatitudeRef as String] as? String,
                   let longitudeRef = gpsData[kCGImagePropertyGPSLongitudeRef as String] as? String {
                    
                    let finalLatitude = (latitudeRef == "S") ? -latitude : latitude
                    let finalLongitude = (longitudeRef == "W") ? -longitude : longitude
                    
                    photoLocation = PhotoLocation(latitude: finalLatitude, longitude: finalLongitude)
                    print("PhotoService: Photo GPS location: \(finalLatitude), \(finalLongitude)")
                    
                    // Validate location against event location
                    isLocationVerified = try await validateLocation(
                        photoLocation: CLLocationCoordinate2D(latitude: finalLatitude, longitude: finalLongitude),
                        eventLocation: eventLocation
                    )
                    
                    print("PhotoService: Location verification: \(isLocationVerified ? "VERIFIED" : "NOT VERIFIED")")
                    
                    // Reject upload if location doesn't match
                    if !isLocationVerified {
                        print("PhotoService: ERROR - Photo location does not match event location")
                        throw NSError(
                            domain: "PhotoService",
                            code: -2,
                            userInfo: [NSLocalizedDescriptionKey: "This photo was not taken in the event location (different city). Please upload photos taken at the event."]
                        )
                    }
                } else {
                    print("PhotoService: ERROR - No GPS coordinates found in image")
                    throw NSError(
                        domain: "PhotoService",
                        code: -3,
                        userInfo: [NSLocalizedDescriptionKey: "This photo doesn't have location data. Please enable location services when taking photos."]
                    )
                }
            } else {
                print("PhotoService: ERROR - No GPS data found in image")
                throw NSError(
                    domain: "PhotoService",
                    code: -3,
                    userInfo: [NSLocalizedDescriptionKey: "This photo doesn't have location data. Please enable location services when taking photos."]
                )
            }
            
            // Captured date extraction (TIFF DateTime)
            if let tiffData = metadata[kCGImagePropertyTIFFDictionary as String] as? [String: Any],
               let datetime = tiffData[kCGImagePropertyTIFFDateTime as String] as? String {
                let formatter = DateFormatter()
                formatter.dateFormat = "yyyy:MM:dd HH:mm:ss" // Format like "2023:10:27 10:30:00"
                if let date = formatter.date(from: datetime) {
                    imageCapturedAt = date
                    print("PhotoService: Image captured at: \(date)")
                } else {
                    print("PhotoService: Failed to parse TIFF DateTime: \(datetime)")
                }
            } else {
                print("PhotoService: No TIFF DateTime found in image metadata")
            }
        } else {
            print("PhotoService: Could not extract image metadata (or original image data failed to create)")
        }
        
        // Upload full image
        let imageRef = storage.reference().child("events/\(eventId)/photos/\(photoId).jpg")
        let imageMetadata = StorageMetadata()
        imageMetadata.contentType = "image/jpeg"
        
        do {
            print("PhotoService: Uploading full image to Storage...")
            let _ = try await imageRef.putData(imageData, metadata: imageMetadata)
            print("PhotoService: Full image uploaded successfully")
            
            print("PhotoService: Getting download URL for full image...")
            let imageUrl = try await getDownloadURLWithRetry(for: imageRef)
            print("PhotoService: Full image URL obtained: \(imageUrl)")
            
            // Upload thumbnail
            let thumbnailRef = storage.reference().child("events/\(eventId)/thumbnails/\(photoId)_thumb.jpg")
            print("PhotoService: Uploading thumbnail to Storage...")
            let _ = try await thumbnailRef.putData(thumbnailData, metadata: imageMetadata)
            print("PhotoService: Thumbnail uploaded successfully")
            
            print("PhotoService: Getting download URL for thumbnail...")
            let thumbnailUrl = try await getDownloadURLWithRetry(for: thumbnailRef)
            print("PhotoService: Thumbnail URL obtained: \(thumbnailUrl)")
        
            // Create photo document in Firestore
            let photo = Photo(
                id: photoId,
                eventId: eventId,
                uploaderId: uploaderId,
                imageUrl: imageUrl.absoluteString,
                thumbnailUrl: thumbnailUrl.absoluteString,
                uploadedAt: Date(), // This is the upload time to the service
                capturedAt: imageCapturedAt ?? Date(), // Use extracted date or current date as fallback
                location: photoLocation,
                isVerified: isLocationVerified
            )
            
            let photoRef = db.collection("photos").document(photo.id)
            
            var photoData: [String: Any] = [
                "id": photo.id,
                "eventId": photo.eventId,
                "uploaderId": photo.uploaderId,
                "imageUrl": photo.imageUrl,
                "thumbnailUrl": photo.thumbnailUrl,
                "uploadedAt": Timestamp(date: photo.uploadedAt),
                "capturedAt": Timestamp(date: photo.capturedAt),
                "isVerified": photo.isVerified
            ]
            
            if let location = photo.location {
                let locationData: [String: Any] = [
                    "latitude": location.latitude,
                    "longitude": location.longitude
                ]
                photoData["location"] = locationData
            }
            
            print("PhotoService: Saving photo metadata to Firestore...")
            print("PhotoService: Photo ID: \(photo.id), Event ID: \(photo.eventId)")
            
            do {
                try await photoRef.setData(photoData)
                print("PhotoService: Photo metadata saved successfully to Firestore")
            } catch {
                print("PhotoService: ERROR saving to Firestore: \(error)")
                print("PhotoService: Error details: \(error.localizedDescription)")
                // Consider adding logic here to clean up partially uploaded Storage files if Firestore write fails.
                throw error
            }
            
            print("PhotoService: Photo upload completed successfully")
            return photo
        } catch {
            print("PhotoService: ERROR during Storage upload: \(error)")
            print("PhotoService: Error details: \(error.localizedDescription)")
            throw error
        }
    }
    
    // MARK: - Fetch Photos
    
    func fetchPhotosForEvent(eventId: String) async throws -> [Photo] {
        print("PhotoService: Fetching photos for event: \(eventId)")
        
        do {
            let snapshot = try await db.collection("photos")
                .whereField("eventId", isEqualTo: eventId)
                .order(by: "uploadedAt", descending: true)
                .getDocuments()
            
            print("PhotoService: Found \(snapshot.documents.count) documents")
            
            let photos = try snapshot.documents.compactMap { document -> Photo? in
                print("PhotoService: Parsing document \(document.documentID)")
                return try parsePhoto(from: document)
            }
            
            print("PhotoService: Successfully fetched \(photos.count) photos")
            return photos
        } catch {
            print("PhotoService: Error fetching photos: \(error.localizedDescription)")
            throw error
        }
    }
    
    // MARK: - Delete Photo
    
    func deletePhoto(photoId: String) async throws {
        print("PhotoService: Deleting photo: \(photoId)")
        
        // Get photo data first to delete storage files
        let photoDoc = try await db.collection("photos").document(photoId).getDocument()
        
        guard let photo = try? parsePhoto(from: photoDoc) else {
            throw NSError(domain: "PhotoService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Photo not found"])
        }
        
        // Delete from storage
        let imageRef = storage.reference(forURL: photo.imageUrl)
        try await imageRef.delete()
        
        let thumbnailRef = storage.reference(forURL: photo.thumbnailUrl)
        try await thumbnailRef.delete()
        
        // Delete from Firestore
        try await db.collection("photos").document(photoId).delete()
        
        print("PhotoService: Photo deleted successfully")
    }
    
    // MARK: - Helper Methods
    
    private func validateLocation(photoLocation: CLLocationCoordinate2D, eventLocation: EventLocation) async throws -> Bool {
        print("PhotoService: Validating photo location against event location")
        
        // Get city from photo location
        let photoCity = try await getCityFromCoordinates(latitude: photoLocation.latitude, longitude: photoLocation.longitude)
        
        // Get city from event location
        let eventCity = try await getCityFromCoordinates(latitude: eventLocation.latitude, longitude: eventLocation.longitude)
        
        print("PhotoService: Photo city: \(photoCity ?? "unknown")")
        print("PhotoService: Event city: \(eventCity ?? "unknown")")
        
        // Compare cities (case insensitive)
        guard let photoCity = photoCity?.lowercased(),
              let eventCity = eventCity?.lowercased() else {
            print("PhotoService: Cannot determine cities for comparison")
            return false
        }
        
        let citiesMatch = photoCity == eventCity
        print("PhotoService: Cities match: \(citiesMatch)")
        return citiesMatch
    }
    
    private func getCityFromCoordinates(latitude: Double, longitude: Double) async throws -> String? {
        let geocoder = CLGeocoder()
        let location = CLLocation(latitude: latitude, longitude: longitude)
        
        do {
            let placemarks = try await geocoder.reverseGeocodeLocation(location)
            let city = placemarks.first?.locality ?? placemarks.first?.administrativeArea
            return city
        } catch {
            print("PhotoService: Geocoding error: \(error.localizedDescription)")
            throw error
        }
    }
    
    private func resizeImage(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let aspectRatio = size.width / size.height
        
        var newSize: CGSize
        if size.width > size.height {
            newSize = CGSize(width: maxDimension, height: maxDimension / aspectRatio)
        } else {
            newSize = CGSize(width: maxDimension * aspectRatio, height: maxDimension)
        }
        
        UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
        image.draw(in: CGRect(origin: .zero, size: newSize))
        let resizedImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        return resizedImage ?? image
    }
    
    private func getDownloadURLWithRetry(for reference: StorageReference, maxRetries: Int = 5) async throws -> URL {
        var lastError: Error?
        
        for attempt in 1...maxRetries {
            do {
                let url = try await reference.downloadURL()
                if attempt > 1 {
                    print("PhotoService: Successfully got download URL on attempt \(attempt)")
                }
                return url
            } catch {
                lastError = error
                print("PhotoService: Attempt \(attempt) failed to get download URL: \(error.localizedDescription)")
                
                if attempt < maxRetries {
                    // Shorter delays: 0.3s, 0.6s, 1.2s, 2.4s
                    let delay = 0.3 * pow(2.0, Double(attempt - 1))
                    print("PhotoService: Waiting \(String(format: "%.1f", delay))s before retry...")
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                }
            }
        }
        
        print("PhotoService: All \(maxRetries) attempts failed")
        throw lastError ?? NSError(domain: "PhotoService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to get download URL after \(maxRetries) attempts"])
    }
    
    private func parsePhoto(from document: DocumentSnapshot) throws -> Photo {
        guard let data = document.data(),
              let id = data["id"] as? String,
              let eventId = data["eventId"] as? String,
              let uploaderId = data["uploaderId"] as? String,
              let imageUrl = data["imageUrl"] as? String,
              let thumbnailUrl = data["thumbnailUrl"] as? String,
              let uploadedAt = data["uploadedAt"] as? Timestamp,
              let capturedAt = data["capturedAt"] as? Timestamp else {
            throw NSError(domain: "PhotoService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to parse photo data"])
        }
        
        let isVerified = data["isVerified"] as? Bool ?? false
        
        var location: PhotoLocation? = nil
        if let locationData = data["location"] as? [String: Any],
           let latitude = locationData["latitude"] as? Double,
           let longitude = locationData["longitude"] as? Double {
            location = PhotoLocation(latitude: latitude, longitude: longitude)
        }
        
        return Photo(
            id: id,
            eventId: eventId,
            uploaderId: uploaderId,
            imageUrl: imageUrl,
            thumbnailUrl: thumbnailUrl,
            uploadedAt: uploadedAt.dateValue(),
            capturedAt: capturedAt.dateValue(),
            location: location,
            isVerified: isVerified
        )
    }
}
