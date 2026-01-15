//
//  CreateEventView.swift
//  Piccy
//

import SwiftUI
import MapKit // Required for MKMapItem and MKLocalSearchCompletion
import Contacts // For CNPostalAddressFormatter

struct CreateEventView: View {
    @EnvironmentObject var authManager: AuthManager
    @StateObject private var eventViewModel = EventViewModel()
    // Integrate the new location search manager
    @StateObject private var locationSearchManager = LocationSearchManager()
    @Environment(\.dismiss) var dismiss
    
    // Add a binding to control this view's presentation state
    // This binding should be passed from the parent view that presents CreateEventView modally (e.g., via .sheet)
    @Binding var isPresented: Bool
    
    @State private var eventName = ""
    @State private var eventDescription = ""
    @State private var startDate = Date()
    @State private var endDate = Date().addingTimeInterval(86400 * 7) // 7 days later
    
    // Renamed 'location' to 'selectedLocationAddress' to be more explicit
    @State private var selectedLocationAddress: String = ""
    // Holds the detailed MapKit item for the selected location to extract coordinates
    @State private var selectedMapItem: MKMapItem?
    
    @State private var navigateToEventDetails = false
    
    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 8) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 50))
                            .foregroundColor(Color(red: 0.5, green: 0.5, blue: 1.0))
                        
                        Text("Create Your Event")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(.primary)
                        
                        Text("Set up details for your special moment")
                            .font(.system(size: 16))
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 20)
                    
                    // Form
                    VStack(spacing: 16) {
                        FormSection(title: "Event Details") {
                            VStack(spacing: 12) {
                                FormField(icon: "calendar", placeholder: "Event Name", text: $eventName)
                                FormField(
                                    icon: "text.alignleft",
                                    placeholder: "Description",
                                    text: $eventDescription,
                                    isMultiline: true
                                )
                            }
                        }
                        
                        FormSection(title: "Location") {
                            VStack(alignment: .leading, spacing: 8) {
                                // TextField for location search, bound to searchQuery
                                HStack(alignment: .center, spacing: 12) {
                                    Image(systemName: "location.fill")
                                        .foregroundColor(.gray)
                                        .frame(width: 20)
                                    
                                    TextField("Event Location", text: $locationSearchManager.searchQuery)
                                        .onChange(of: locationSearchManager.searchQuery) { _, newValue in
                                            // When the user types or modifies the search, clear the selection
                                            // This ensures they must pick from suggestions
                                            if newValue != selectedLocationAddress {
                                                selectedLocationAddress = ""
                                                selectedMapItem = nil
                                            }
                                            // If the user clears the search query, also clear the selected location
                                            if newValue.isEmpty {
                                                selectedLocationAddress = ""
                                                selectedMapItem = nil
                                            }
                                        }
                                        .disabled(selectedMapItem != nil) // Disable editing once a location is selected
                                    
                                    // Add a clear button when location is selected
                                    if selectedMapItem != nil {
                                        Button(action: {
                                            selectedLocationAddress = ""
                                            selectedMapItem = nil
                                            locationSearchManager.searchQuery = ""
                                        }) {
                                            Image(systemName: "xmark.circle.fill")
                                                .foregroundColor(.gray)
                                        }
                                    }
                                }
                                .padding(16)
                                .background(Color(.secondarySystemGroupedBackground))
                                .cornerRadius(12)
                                .shadow(color: Color(.separator).opacity(0.3), radius: 5, x: 0, y: 2)
                                
                                // Display search results
                                if !locationSearchManager.searchResults.isEmpty && locationSearchManager.searchQuery != selectedLocationAddress {
                                    // Use a List for better scrolling and selection behavior
                                    List {
                                        ForEach(locationSearchManager.searchResults, id: \.self) { completion in
                                            Button(action: {
                                                Task {
                                                    await selectLocationCompletion(completion)
                                                }
                                            }) {
                                                VStack(alignment: .leading) {
                                                    Text(completion.title)
                                                        .font(.headline)
                                                    Text(completion.subtitle)
                                                        .font(.subheadline)
                                                        .foregroundColor(.gray)
                                                }
                                            }
                                        }
                                    }
                                    // Limit the height of the results list
                                    .frame(height: min(CGFloat(locationSearchManager.searchResults.count) * 60, 200)) // Max 200pt or 60pt per result
                                    .listStyle(.plain) // Use plain list style
                                    .cornerRadius(12)
                                    .shadow(color: Color(.separator).opacity(0.2), radius: 4, x: 0, y: 2)
                                }
                                
                                // Display loading or error messages if applicable
                                if locationSearchManager.isLoading && !locationSearchManager.searchQuery.isEmpty {
                                    ProgressView("Searching...")
                                        .padding(.vertical, 4)
                                }
                                
                                if let error = locationSearchManager.errorMessage {
                                    Text(error)
                                        .foregroundColor(.red)
                                        .font(.caption)
                                        .padding(.vertical, 4)
                                }
                                
                                Text("Location will be used to verify photos")
                                    .font(.system(size: 12))
                                    .foregroundColor(.secondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 4)
                                
                                // Show helper text when no location is selected
                                if selectedMapItem == nil && locationSearchManager.searchQuery.isEmpty {
                                    Text("Search and select a city from the suggestions")
                                        .font(.system(size: 12))
                                        .foregroundColor(Color(red: 0.5, green: 0.5, blue: 1.0))
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(.horizontal, 4)
                                }
                            }
                        }
                        
                        FormSection(title: "Date & Time") {
                            VStack(spacing: 12) {
                                DatePickerField(title: "Start", date: $startDate)
                                DatePickerField(title: "End", date: $endDate)
                            }
                        }
                        
                        // Create Button
                        Button(action: handleCreateEvent) {
                            HStack {
                                if eventViewModel.isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                } else {
                                    Text("Create Event")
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
                        .disabled(eventViewModel.isLoading || !isFormValid)
                        .opacity(isFormValid ? 1.0 : 0.5)
                        .padding(.top, 8)
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 32)
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $navigateToEventDetails) {
            if let event = eventViewModel.currentEvent {
                EventDetailView(event: event, shouldNavigateToRoot: true, dismissParentBinding: $isPresented)
                    .environmentObject(eventViewModel)
            }
        }
    }
    
    private var isFormValid: Bool {
        // Form is valid if event name is not empty, a location has been selected (meaning selectedMapItem is not nil), and dates are valid.
        !eventName.isEmpty && selectedMapItem != nil && endDate > startDate
    }
    
    private func selectLocationCompletion(_ completion: MKLocalSearchCompletion) async {
        do {
            if let mapItem = try await locationSearchManager.search(forCompletion: completion) {
                self.selectedMapItem = mapItem
                // Use the modern postalAddress API with CNPostalAddressFormatter
                self.selectedLocationAddress = mapItem.formattedAddress ?? "\(completion.title), \(completion.subtitle)"
                self.locationSearchManager.searchQuery = self.selectedLocationAddress // Update search bar to show selected address
            }
        } catch {
            // Error handled by locationSearchManager, might display a custom alert here
            print("Error selecting location: \(error.localizedDescription)")
        }
    }
    
    private func handleCreateEvent() {
        guard let userId = authManager.currentUser?.id else {
            eventViewModel.errorMessage = "Error: No user ID found."
            return
        }
        
        // Ensure a location has been selected and detailed information is available
        guard let selectedMapItem = selectedMapItem else {
            eventViewModel.errorMessage = "Please select a valid event location from the suggestions."
            return
        }
        
        let itemLocation = selectedMapItem.location
        let latitude = itemLocation.coordinate.latitude
        let longitude = itemLocation.coordinate.longitude
        
        // Validate coordinates are not 0.0
        guard latitude != 0.0, longitude != 0.0,
              let address = selectedMapItem.formattedAddress else {
            eventViewModel.errorMessage = "Please select a valid event location from the suggestions."
            return
        }
        
        print("Creating event with name: \(eventName)")
        
        Task {
            let eventLocation = EventLocation(
                latitude: latitude,
                longitude: longitude,
                address: address
            )
            
            await eventViewModel.createEvent(
                name: eventName,
                description: eventDescription,
                ownerId: userId,
                startDate: startDate,
                endDate: endDate,
                location: eventLocation
            )
            
            print("Event creation complete. Current event: \(eventViewModel.currentEvent?.name ?? "nil")")
            print("Error message: \(eventViewModel.errorMessage ?? "none")")
            
            if eventViewModel.currentEvent != nil {
                navigateToEventDetails = true
            }
        }
    }
}

// MARK: - Helper Extension for MKMapItem to get formatted address
extension MKMapItem {
    /// Returns a formatted address string using the modern CNPostalAddressFormatter API
    var formattedAddress: String? {
        // Use placemark.postalAddress which is available on both iOS 26+ and earlier
        if let postalAddress = placemark.postalAddress {
            let formatter = CNPostalAddressFormatter()
            return formatter.string(from: postalAddress)
        }
        
        // Fallback to manual formatting using placemark properties
        var addressComponents: [String] = []
        
        let pm = placemark
        if let locality = pm.locality {
            addressComponents.append(locality)
        }
        if let administrativeArea = pm.administrativeArea {
            addressComponents.append(administrativeArea)
        }
        if let country = pm.country {
            addressComponents.append(country)
        }
        
        return addressComponents.isEmpty ? nil : addressComponents.joined(separator: ", ")
    }
}

// MARK: - Helper Extension for CLLocationCoordinate2D check
extension Double {
    /// Returns self if not approximately 0.0, otherwise nil. Useful for validating coordinates.
    func takeIf(_ predicate: (Double) -> Bool) -> Double? {
        if predicate(self) {
            return self
        }
        return nil
    }
}


struct FormSection<Content: View>: View {
    let title: String
    let content: Content
    
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.primary)
            
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct FormField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var isMultiline: Bool = false
    
    var body: some View {
        HStack(alignment: isMultiline ? .top : .center, spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.gray)
                .frame(width: 20)
                .padding(.top, isMultiline ? 12 : 0)
            
            if isMultiline {
                TextField(placeholder, text: $text, axis: .vertical)
                    .lineLimit(3...6)
            } else {
                TextField(placeholder, text: $text)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
        .shadow(color: Color(.separator).opacity(0.3), radius: 5, x: 0, y: 2)
    }
}

struct DatePickerField: View {
    let title: String
    @Binding var date: Date
    
    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 16))
                .foregroundColor(.primary)
            
            Spacer()
            
            DatePicker("", selection: $date, displayedComponents: [.date, .hourAndMinute])
                .labelsHidden()
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
        .shadow(color: Color(.separator).opacity(0.3), radius: 5, x: 0, y: 2)
    }
}

#Preview {
    NavigationStack {
        CreateEventView(isPresented: .constant(true))
            .environmentObject(AuthManager())
    }
}
