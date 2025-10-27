//
//  MindUnpluggedApp.swift
//  MindUnplugged-DigitalDetox
//

import SwiftUI
import FirebaseCore

@main
struct MindUnpluggedApp: App {
    // connects Firebase setup from AppDelegate
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    // holds app state data
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            // first screen of the app
            RootView()
                .environmentObject(appState)
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    // runs when app launches
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        // start Firebase
        FirebaseApp.configure()
        return true
    }
}
