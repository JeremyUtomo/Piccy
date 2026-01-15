//
//  JoinEventView.swift
//  Piccy
//

import SwiftUI
import AVFoundation

struct JoinEventView: View {
    @EnvironmentObject var authManager: AuthManager
    @StateObject private var eventViewModel = EventViewModel()
    @Environment(\.dismiss) var dismiss
    @State private var navigateToEventDetails = false
    @State private var scannedCode = ""
    @State private var isScanning = true
    @State private var showManualEntry = false
    @State private var cameraPermissionDenied = false
    @State private var navigationPath = NavigationPath()
    
    // Add a binding to control this view's presentation state
    // This binding should be passed from the parent view that presents JoinEventView modally (e.g., via .sheet)
    @Binding var isPresented: Bool

    var body: some View {
        ZStack {
            if isScanning && !cameraPermissionDenied {
                // QR Scanner
                QRCodeScannerView(scannedCode: $scannedCode) { code in
                    handleCodeScanned(code)
                }
                .ignoresSafeArea()
                
                // Overlay UI
                VStack {
                    // Header
                    VStack(spacing: 8) {
                        Text("Scan QR Code")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(.white)
                        
                        Text("Point your camera at the event QR code")
                            .font(.system(size: 16))
                            .foregroundColor(.white.opacity(0.9))
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 60)
                    
                    Spacer()
                    
                    // Scan frame
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(Color.white, lineWidth: 4)
                        .frame(width: 280, height: 280)
                        .overlay(
                            VStack {
                                HStack {
                                    scanCorner
                                    Spacer()
                                    scanCorner.rotation3DEffect(.degrees(90), axis: (x: 0, y: 0, z: 1))
                                }
                                Spacer()
                                HStack {
                                    scanCorner.rotation3DEffect(.degrees(-90), axis: (x: 0, y: 0, z: 1))
                                    Spacer()
                                    scanCorner.rotation3DEffect(.degrees(180), axis: (x: 0, y: 0, z: 1))
                                }
                            }
                            .padding(16)
                        )
                    
                    Spacer()
                    
                    // Manual entry button
                    Button(action: { showManualEntry = true }) {
                        Text("Enter Code Manually")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(Color.white.opacity(0.2))
                            .cornerRadius(12)
                    }
                    .padding(.bottom, 40)
                }
            } else if cameraPermissionDenied {
                // Permission denied view
                VStack(spacing: 24) {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                    
                    Text("Camera Access Required")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.primary)
                    
                    Text("Please enable camera access in Settings to scan QR codes")
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                    
                    Button(action: openSettings) {
                        Text("Open Settings")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 32)
                            .padding(.vertical, 16)
                            .background(
                                LinearGradient(
                                    colors: [Color(red: 0.4, green: 0.6, blue: 1.0), Color(red: 0.6, green: 0.4, blue: 1.0)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(12)
                    }
                    
                    Button(action: { showManualEntry = true }) {
                        Text("Enter Code Manually")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(Color(red: 0.5, green: 0.5, blue: 1.0))
                    }
                }
            }
            
            // Loading overlay
            if eventViewModel.isLoading {
                Color.black.opacity(0.7)
                    .ignoresSafeArea()
                
                VStack(spacing: 20) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(1.5)
                    
                    Text("Joining event...")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.white)
                }
            }
            
            // Error message
            if let error = eventViewModel.errorMessage {
                VStack {
                    Spacer()
                    Text(error)
                        .font(.system(size: 14))
                        .foregroundColor(.white)
                        .padding()
                        .background(Color.red.opacity(0.9))
                        .cornerRadius(12)
                        .padding(.horizontal, 32)
                        .padding(.bottom, 40)
                }
            }
        }
        .background(Color.black)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showManualEntry) {
            ManualCodeEntryView(onSubmit: { code in
                showManualEntry = false
                handleCodeScanned(code)
            })
        }
        .navigationDestination(isPresented: $navigateToEventDetails) {
            if let event = eventViewModel.currentEvent {
                // Pass the new binding to EventDetailView
                EventDetailView(event: event, shouldNavigateToRoot: true, dismissParentBinding: $isPresented)
                    .environmentObject(eventViewModel)
            }
        }
        .onAppear {
            checkCameraPermission()
        }
    }
    
    private var scanCorner: some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(Color.white)
            .frame(width: 24, height: 4)
    }
    
    private func checkCameraPermission() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            cameraPermissionDenied = false
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    cameraPermissionDenied = !granted
                }
            }
        case .denied, .restricted:
            cameraPermissionDenied = true
        @unknown default:
            cameraPermissionDenied = true
        }
    }
    
    private func openSettings() {
        if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(settingsURL)
        }
    }
    
    private func handleCodeScanned(_ code: String) {
        scannedCode = code
        isScanning = false
        handleJoinEvent()
    }
    
    private func handleJoinEvent() {
        guard let userId = authManager.currentUser?.id else { return }
        
        Task {
            await eventViewModel.joinEvent(qrCode: scannedCode, userId: userId)
            
            if eventViewModel.currentEvent != nil {
                navigateToEventDetails = true
            } else {
                // Reset scanner on error
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                    isScanning = true
                }
            }
        }
    }
}

// Manual code entry sheet
struct ManualCodeEntryView: View {
    @Environment(\.dismiss) var dismiss
    @State private var code = ""
    var onSubmit: (String) -> Void
    
    var body: some View {
        NavigationView {
            ZStack {
                Color(red: 0.98, green: 0.98, blue: 1.0)
                    .ignoresSafeArea()
                
                VStack(spacing: 24) {
                    VStack(spacing: 12) {
                        Image(systemName: "keyboard")
                            .font(.system(size: 50))
                            .foregroundColor(Color(red: 0.5, green: 0.5, blue: 1.0))
                        
                        Text("Enter Event Code")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(.primary)
                        
                        Text("Enter the code shared by the event host")
                            .font(.system(size: 16))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 40)
                    
                    TextField("Event Code", text: $code)
                        .font(.system(size: 18, design: .monospaced))
                        .textFieldStyle(.plain)
                        .autocapitalization(.allCharacters)
                        .disableAutocorrection(true)
                        .padding(16)
                        .background(Color.white)
                        .cornerRadius(12)
                        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
                        .padding(.horizontal, 32)
                    
                    Button(action: {
                        if !code.isEmpty {
                            onSubmit(code)
                        }
                    }) {
                        Text("Join Event")
                            .font(.system(size: 18, weight: .semibold))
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
                    .disabled(code.isEmpty)
                    .opacity(code.isEmpty ? 0.5 : 1.0)
                    .padding(.horizontal, 32)
                    
                    Spacer()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        // Updated preview to pass a dummy binding
        JoinEventView(isPresented: .constant(true))
            .environmentObject(AuthManager())
    }
}
