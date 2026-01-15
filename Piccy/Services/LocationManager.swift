//
//  LocationManager.swift
//  Piccy
//

import Foundation
import CoreLocation
import Combine

@MainActor
class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let locationManager = CLLocationManager()
    private let geocoder = CLGeocoder()
    
    @Published var authorizationStatus: CLAuthorizationStatus
    @Published var currentLocation: CLLocation?
    @Published var currentAddress: String?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    override init() {
        self.authorizationStatus = locationManager.authorizationStatus
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyReduced // Balance accuracy with battery
    }
    
    func requestLocationAuthorization() {
        locationManager.requestWhenInUseAuthorization()
    }
    
    func requestLocation() {
        isLoading = true
        errorMessage = nil
        locationManager.requestLocation() // Request a single, up-to-date location value
    }
    
    // MARK: - CLLocationManagerDelegate
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        if manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways {
            // Optional: If you want to automatically get location after auth, call requestLocation() here
            // For now, we'll let the user trigger it explicitly in the UI.
        } else if manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted {
            isLoading = false
            errorMessage = "Location access denied. Please enable in Settings."
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.first else {
            isLoading = false
            errorMessage = "Could not get current location."
            return
        }
        
        currentLocation = location
        reverseGeocode(location: location)
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        isLoading = false
        currentLocation = nil
        currentAddress = nil
        errorMessage = "Failed to get location: \(error.localizedDescription)"
        print("Location manager failed with error: \(error.localizedDescription)")
    }
    
    // MARK: - Reverse Geocoding
    
    private func reverseGeocode(location: CLLocation) {
        geocoder.reverseGeocodeLocation(location) { [weak self] (placemarks, error) in
            DispatchQueue.main.async { // Ensure UI updates are on main thread
                guard let self = self else { return }
                self.isLoading = false
                
                if let error = error {
                    self.currentAddress = nil
                    self.errorMessage = "Failed to get address: \(error.localizedDescription)"
                    print("Reverse geocoding failed with error: \(error.localizedDescription)")
                    return
                }
                
                if let placemark = placemarks?.first {
                    // Concatenate relevant address components
                    let addressComponents: [String?] = [
                        placemark.name,
                        placemark.thoroughfare,
                        placemark.locality,
                        placemark.administrativeArea,
                        placemark.postalCode
                    ]
                    self.currentAddress = addressComponents.compactMap { $0 }.joined(separator: ", ")
                } else {
                    self.currentAddress = "Unknown Address"
                }
            }
        }
    }
}
