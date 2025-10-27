//
//  HomeViewModel.swift
//  MindUnplugged-DigitalDetox
//
//  Created by Amish Gupta on 10/4/25.

import Foundation
import FirebaseAuth
import FirebaseFirestore
import Combine

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var displayName: String = "Guest"
    @Published var isAnonymous: Bool = true
    @Published var challengeActive: Bool = false
    @Published var challengeDaysTotal: Int = 14
    @Published var challengeDayIndex: Int = 0  // 0-based

    private let auth = FirebaseManager.shared.auth
    private let db   = FirebaseManager.shared.db

    init() {
        loadUserState()
        loadChallengeState()
    }

    func signOut() {
        try? auth.signOut()
    }

    func startChallenge(days: Int = 14) {
        challengeActive = true
        challengeDaysTotal = days
        challengeDayIndex = 0
        saveChallengeState()
    }

    func markTodayComplete() {
        guard challengeActive else { return }
        if challengeDayIndex + 1 < challengeDaysTotal {
            challengeDayIndex += 1
        } else {
            // finished
            challengeActive = false
        }
        saveChallengeState()
    }

    private func saveChallengeState() {
        let ud = UserDefaults.standard
        ud.set(challengeActive, forKey: "challengeActive")
        ud.set(challengeDaysTotal, forKey: "challengeDaysTotal")
        ud.set(challengeDayIndex, forKey: "challengeDayIndex")
    }

    private func loadChallengeState() {
        let ud = UserDefaults.standard
        challengeActive     = ud.bool(forKey: "challengeActive")
        let total           = ud.integer(forKey: "challengeDaysTotal")
        let idx             = ud.integer(forKey: "challengeDayIndex")
        if total > 0 { challengeDaysTotal = total }
        challengeDayIndex   = idx
    }

    private func loadUserState() {
        if let user = auth.currentUser {
            isAnonymous = user.isAnonymous
            displayName = user.email ?? "Guest"
        }
    }
}
