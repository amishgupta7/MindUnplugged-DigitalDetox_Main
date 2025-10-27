//
//  AppState.swift
//  MindUnplugged-DigitalDetox
//

import Foundation
import Combine

// tracks app's current state
final class AppState: ObservableObject {
    // current screen user is on
    @Published var route: AppRoute = .splash
    
    // true when firebase is ready
    @Published var isFirebaseReady: Bool = false
    
    // checks if onboarding shown already
    @Published var didShowOnboardingThisSession: Bool = false
}
