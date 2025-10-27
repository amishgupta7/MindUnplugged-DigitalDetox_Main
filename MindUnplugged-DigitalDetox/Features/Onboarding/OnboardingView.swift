//
//  OnboardingView.swift
//  MindUnplugged-DigitalDetox

import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var app: AppState
    @StateObject private var vm = OnboardingViewModel()
    @State private var selection = 0

    // ✅ Simple compile-time flag (property on the view)
    #if DEBUG
    private let forceShowOnboardingInDebug: Bool = true
    #else
    private let forceShowOnboardingInDebug: Bool = false
    #endif

    // ✅ Removed Consent Slide
    private let slides: [OnboardingSlide] = [
        OnboardingSlide(
            title: "Welcome to MindUnplugged: Digital Detox",
            subtitle: "Purpose-built to help you build healthier phone habits with tiny, consistent steps.",
            systemImage: "leaf.circle.fill",
            tint: .teal
        ),
        OnboardingSlide(
            title: "Feel better, one day at a time",
            subtitle: "Take on short daily detox challenges, track how you feel, reflect with an AI-powered journal and chatbot, and unwind with adaptive soundscapes.",
            systemImage: "heart.text.square.fill",
            tint: .indigo
        ),
        OnboardingSlide(
            title: "Target Audience",
            subtitle: "MindUnplugged is designed for teens and young adults who want to reduce distraction, feel calmer, and focus better.",
            systemImage: "person.2.wave.2",
            tint: .purple
        )
    ]

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(.systemBackground), Color(.secondarySystemBackground)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                TabView(selection: $selection) {
                    ForEach(Array(slides.enumerated()), id: \.offset) { index, slide in
                        OnboardingSlideView(slide: slide)
                            .tag(index)
                    }
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .always))
                .indexViewStyle(.page(backgroundDisplayMode: .interactive))
                .animation(.easeInOut(duration: 0.25), value: selection)

                if selection < slides.count - 1 {
                    Text("Swipe to continue →")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 4)
                }

                // ✅ Moved Get Started button to last slide (Target Audience)
                if selection == slides.count - 1 {
                    Button("Get Started") {
                        vm.didCompleteOnboarding = true
                        app.route = .auth
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.horizontal)
                    .padding(.bottom)
                } else {
                    Spacer(minLength: 12)
                }
            }
        }
        // ✅ Keep only ONE onAppear; put debug reset here
        .onAppear {
            if forceShowOnboardingInDebug {
                vm.didCompleteOnboarding = false
                UserDefaults.standard.set(false, forKey: "didCompleteOnboarding")
            } else if vm.didCompleteOnboarding {
                app.route = .auth
            }
        }
        .navigationBarBackButtonHidden(true)
    }
}

