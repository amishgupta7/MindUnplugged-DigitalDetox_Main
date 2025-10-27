//
//  HomeView.swift
//  MindUnplugged-DigitalDetox
//

import SwiftUI
import FirebaseAuth

struct HomeView: View {
    @EnvironmentObject var app: AppState
    @StateObject private var vm = HomeViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {

                    VStack(spacing: 8) {
                        Image(systemName: "leaf.circle.fill")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 72, height: 72)
                            .foregroundStyle(.teal)

                        Text("MindUnplugged")
                            .font(.title).bold()

                        VStack(spacing: 2) {
                            Text("“Welcome back”")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            Text(vm.displayName)
                                .font(.headline)
                        }
                        .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 16)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())],
                              spacing: 12) {

                        // Begin Digital Detox – Green
                        NavigationLink { DetoxChallengeView() } label: {
                            HomeCard(title: "Begin Digital Detox",
                                     subtitle: "Short daily steps",
                                     systemImage: "leaf.fill")
                        }
                        .tint(.green)

                        // Mood Survey – Indigo
                        NavigationLink { MoodSurveyView() } label: {
                            HomeCard(title: "Mood Survey",
                                     subtitle: "GAD-7, PHQ-9, PSS-10",
                                     systemImage: "checklist")
                        }
                        .tint(.indigo)

                        // AI Coach (Journal tab) – Orange
                        NavigationLink { AICoachView(initialTab: .journal) } label: {
                            HomeCard(title: "AI Coach",
                                     subtitle: "Reflect & analyze",
                                     systemImage: "square.and.pencil")
                        }
                        .tint(.orange)

                        // Mood Prediction – Purple
                        NavigationLink { MoodPredictionView() } label: {
                            HomeCard(title: "Mood Prediction",
                                     subtitle: "Sleep & screen time",
                                     systemImage: "brain.head.profile")
                        }
                        .tint(.purple)

                        // NEW: Soundscapes – Teal
                        NavigationLink { SoundscapeView() } label: {
                            HomeCard(title: "Soundscapes",
                                     subtitle: "Adaptive ambience",
                                     systemImage: "waveform")
                        }
                        .tint(.teal)

                        // Mood Stats – Blue
                        NavigationLink { MoodStatsView() } label: {
                            HomeCard(title: "Mood Stats",
                                     subtitle: "Trends & insights",
                                     systemImage: "waveform.path.ecg.rectangle")
                        }
                        .tint(.blue)

                        // Notifications – Brown
                        NavigationLink { NotificationsView() } label: {
                            HomeCard(title: "Notifications",
                                     subtitle: "Daily reminders",
                                     systemImage: "bell.badge.fill")
                        }
                        .tint(.brown)

                        // Settings – Mint/Gray
                        NavigationLink { SettingsView() } label: {
                            HomeCard(title: "Settings",
                                     subtitle: "Account & privacy",
                                     systemImage: "gearshape.fill")
                        }
                        .tint(.mint)
                    }
                    .padding(.top, 8)
                }
                .padding(.horizontal)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Sign out", role: .destructive) {
                            vm.signOut()
                            app.route = .auth
                        }
                    } label: {
                        Image(systemName: "person.crop.circle")
                    }
                }
            }
        }
    }
}
