//
//  PiccyApp.swift
//  Piccy
//
//  Created by Jeremy Utomo on 22/12/2025.
//

import SwiftUI
import FirebaseCore

class AppDelegate: NSObject, UIApplicationDelegate {
  func application(_ application: UIApplication,
                   didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
    FirebaseApp.configure()
    return true
  }
}

@main
struct PiccyApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    @StateObject var authManager = AuthManager()

    var body: some Scene {
        WindowGroup {
            StartView().environmentObject(authManager)
        }
    }
}
