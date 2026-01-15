//
//  LocationManager.swift
//  Piccy
//

import Foundation
import MapKit // Required for MKLocalSearchCompleter
import Combine

@MainActor
class LocationSearchManager: NSObject, ObservableObject, MKLocalSearchCompleterDelegate {
    private let completer = MKLocalSearchCompleter()
    
    // Published property to bind to a search text field in the UI.
    @Published var searchQuery: String = "" {
        didSet {
            // Only update the completer's queryFragment if the search query has changed
            // and is not the same as the current fragment to prevent redundant searches.
            if completer.queryFragment != searchQuery {
                completer.queryFragment = searchQuery
                isLoading = !searchQuery.isEmpty // Set isLoading true if there's a query
                if searchQuery.isEmpty {
                    searchResults = [] // Clear results immediately when query is emptied
                }
            }
        }
    }
    
    // Published property to hold the list of suggested locations.
    @Published var searchResults: [MKLocalSearchCompletion] = []
    
    // Indicates if a search is currently in progress.
    @Published var isLoading = false
    
    // Stores any error messages encountered during the search process.
    @Published var errorMessage: String?
    
    override init() {
        super.init()
        completer.delegate = self
        // Configure to only suggest cities (not specific addresses or POIs)
        completer.resultTypes = [.address]
        completer.pointOfInterestFilter = .excludingAll // Exclude POIs to focus on locations
    }
    
    // MARK: - MKLocalSearchCompleterDelegate
    
    // Called when the completer has new search suggestions.
    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        // Filter results to only include city-level locations
        let filteredResults = completer.results.filter { completion in
            let title = completion.title.lowercased()
            _ = completion.subtitle
            
            // Exclude results with street numbers at the start
            let hasStreetNumber = completion.title.range(of: "^\\d+\\s", options: .regularExpression) != nil
            
            // Exclude results that contain street-like keywords
            let streetKeywords = ["weg", "straat", "laan", "plein", "strasse", "street", "road", "avenue", "boulevard", "drive", "lane"]
            let hasStreetKeyword = streetKeywords.contains { keyword in
                title.contains(keyword)
            }
            
            // Exclude results with "airport" or other specific place types
            let excludedPlaceTypes = ["airport", "luchthaven", "station", "hotel", "museum"]
            let hasExcludedPlaceType = excludedPlaceTypes.contains { placeType in
                title.contains(placeType)
            }
            
            // Only include results that have a simple subtitle (city, country) without detailed address info
            // Cities typically have subtitles like "Netherlands" or "South Holland, Netherlands"
            let hasDetailedSubtitle = completion.subtitle.components(separatedBy: ",").count > 3
            
            // Include only clean city names
            return !hasStreetNumber && !hasStreetKeyword && !hasExcludedPlaceType && !hasDetailedSubtitle
        }
        
        self.searchResults = filteredResults
        self.isLoading = false
        self.errorMessage = nil // Clear any previous error on successful update
    }
    
    // Called when the completer encounters an error during the search.
    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        // Clear results and display the error.
        self.searchResults = []
        self.isLoading = false
        self.errorMessage = "Location search failed: \(error.localizedDescription)"
        print("MKLocalSearchCompleter failed with error: \(error.localizedDescription)")
    }
    
    // MARK: - Detailed Search from Completion (Optional)
    
    /// Performs a detailed search for a specific location using an `MKLocalSearchCompletion`.
    /// This is useful when a user selects a suggestion and you need more details like coordinates.
    /// - Parameter completion: The selected `MKLocalSearchCompletion` object.
    /// - Returns: The first `MKMapItem` found, or `nil` if no detailed information is available.
    func search(forCompletion completion: MKLocalSearchCompletion) async throws -> MKMapItem? {
        isLoading = true
        errorMessage = nil
        
        let request = MKLocalSearch.Request(completion: completion)
        let search = MKLocalSearch(request: request)
        
        do {
            let response = try await search.start()
            isLoading = false
            return response.mapItems.first
        } catch {
            isLoading = false
            errorMessage = "Failed to get details for selected location: \(error.localizedDescription)"
            throw error // Re-throw the error for the caller to handle
        }
    }
}
