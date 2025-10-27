//
//  SplashView.swift
//  MindUnplugged-DigitalDetox

import SwiftUI

struct SplashView: View {
    @EnvironmentObject var app: AppState
    @State private var scale: CGFloat = 0.85
    @State private var opacity: Double = 0.0
    @State private var showProgress: Bool = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [
                Color(.systemIndigo),
                Color(.systemTeal)
            ], startPoint: .topLeading, endPoint: .bottomTrailing)
            .ignoresSafeArea()

            VStack(spacing: 16) {
                // App logo circle placeholder
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.15))
                        .frame(width: 160, height: 160)
                    Image(systemName: "leaf.circle.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 120, height: 120)
                        .foregroundStyle(.white)
                        .shadow(radius: 8, x: 0, y: 2)
                }
                .scaleEffect(scale)
                .opacity(opacity)
                .onAppear {
                    withAnimation(.easeOut(duration: 0.8)) {
                        scale = 1.0
                        opacity = 1.0
                    }
                }

                Text("MindUnplugged")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(.white)

                Text("“Digital Detox: The Ultimate Guide to Unplugging from the Screen”")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.white.opacity(0.9))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)

                if showProgress {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(.white)
                        .padding(.top, 12)
                }

                Spacer().frame(height: 8)
            }
            .padding(.top, 40)
            .padding(.horizontal, 24)
        }
        .onAppear {
            showProgress = true
            bootstrap()
        }
    }

    private func bootstrap() {
        FirebaseManager.shared.warmUp { ok in
            DispatchQueue.main.async {
                app.isFirebaseReady = ok
            }

            // Minimum 3-second splash, or until Firebase ready—whichever is later
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                if ok {
                    app.route = .onboarding
                } else {
                    // Add fallback delay if still initializing
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                        app.route = .onboarding
                    }
                }
            }
        }
    }

}
