//
//  EventQRCodeView.swift
//  Piccy
//

import SwiftUI
import CoreImage.CIFilterBuiltins

struct EventQRCodeView: View {
    let event: Event
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ZStack {
            // Changed to an adaptive system background color
            Color(.systemBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 32) {
                // Header
                VStack(spacing: 12) {
                    Text(event.name)
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.primary)
                }
                .padding(.top, 40)
                
                Spacer()
                
                // QR Code Section
                VStack(spacing: 20) {
                    Text("Share this QR Code")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(.primary)
                    
                    Text("Guests can scan this code to join your event")
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                    
                    // QR Code
                    if let qrImage = generateQRCode(from: event.qrCode) {
                        Image(uiImage: qrImage)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 250, height: 250)
                            .padding(24)
                            // Changed to adaptive grouped background color
                            .background(Color(.secondarySystemGroupedBackground))
                            .cornerRadius(20)
                            // Changed to adaptive shadow color
                            .shadow(color: Color(.separator).opacity(0.3), radius: 10, x: 0, y: 5)
                    }
                    
                    // Event Code
                    VStack(spacing: 8) {
                        Text("Event Code")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                        
                        HStack(spacing: 12) {
                            Text(event.qrCode)
                                .font(.system(size: 18, weight: .semibold, design: .monospaced))
                                .foregroundColor(.primary)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                                // Changed to adaptive grouped background color
                                .background(Color(.secondarySystemGroupedBackground))
                                .cornerRadius(10)
                            
                            Button(action: {
                                UIPasteboard.general.string = event.qrCode
                            }) {
                                Image(systemName: "doc.on.doc.fill")
                                    .font(.system(size: 16))
                                    .foregroundColor(.white)
                                    .padding(12)
                                    .background(
                                        // Keeping custom gradient as it's likely an accent color
                                        LinearGradient(
                                            colors: [Color(red: 0.4, green: 0.6, blue: 1.0), Color(red: 0.6, green: 0.4, blue: 1.0)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .cornerRadius(10)
                            }
                        }
                    }
                    .padding(.top, 8)
                }
                .padding(.horizontal, 24)
                
                Spacer()
                
                // Action Buttons
                VStack(spacing: 12) {
                    Button(action: {
                        shareQRCode()
                    }) {
                        HStack {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 16))
                            Text("Share QR Code")
                                .font(.system(size: 18, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            // Keeping custom gradient as it's likely an accent color
                            LinearGradient(
                                colors: [Color(red: 0.4, green: 0.6, blue: 1.0), Color(red: 0.6, green: 0.4, blue: 1.0)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                    
                    Button(action: {
                        dismiss()
                    }) {
                        Text("Done")
                            .font(.system(size: 18, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            // Changed to an adaptive system fill color
                            .background(Color(.tertiarySystemFill))
                            .foregroundColor(.primary)
                            .cornerRadius(12)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
            }
        }
        .navigationBarBackButtonHidden(true)
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(false)
    }
    
    private func generateQRCode(from string: String) -> UIImage? {
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"
        
        guard let outputImage = filter.outputImage else { return nil }
        
        let transform = CGAffineTransform(scaleX: 10, y: 10)
        let scaledImage = outputImage.transformed(by: transform)
        
        guard let cgImage = context.createCGImage(scaledImage, from: scaledImage.extent) else { return nil }
        
        return UIImage(cgImage: cgImage)
    }
    
    private func shareQRCode() {
        guard let qrImage = generateQRCode(from: event.qrCode) else { return }
        
        let activityVC = UIActivityViewController(
            activityItems: [
                "Join my event: \(event.name)\nEvent Code: \(event.qrCode)",
                qrImage
            ],
            applicationActivities: nil
        )
        
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootViewController = windowScene.windows.first?.rootViewController {
            rootViewController.present(activityVC, animated: true)
        }
    }
}

#Preview {
    NavigationStack {
        EventQRCodeView(event: Event(
            name: "Sample Event",
            description: "A test event",
            ownerId: "123",
            startDate: Date(),
            endDate: Date().addingTimeInterval(86400),
            location: EventLocation(latitude: 0, longitude: 0, address: "Test Location")
        ))
    }
}

