//
//  Router.swift
//  MindUnplugged-DigitalDetox
//

import SwiftUI

// all main screens in the app
enum AppRoute { case splash, onboarding, auth, home }

struct RootView: View {
    @EnvironmentObject var app: AppState
    var body: some View {
        // shows screen based on current route
        switch app.route {
        case .splash: SplashView()
        case .onboarding: OnboardingView()
        case .auth: AuthView()
        case .home: HomeView()
        }
    }
}
