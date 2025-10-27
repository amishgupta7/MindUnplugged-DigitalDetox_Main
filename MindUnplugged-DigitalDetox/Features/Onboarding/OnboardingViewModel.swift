//
//  OnboardingViewModel.swift
//  MindUnplugged-DigitalDetox

import Foundation
import Combine
import FirebaseAuth
import FirebaseFirestore

final class OnboardingViewModel: ObservableObject {
    // Persisted across launches
    @Published var consentAnonymousTracking: Bool {
        didSet { UserDefaults.standard.set(consentAnonymousTracking, forKey: "trackingConsent") }
    }

    @Published var didCompleteOnboarding: Bool {
        didSet { UserDefaults.standard.set(didCompleteOnboarding, forKey: "didCompleteOnboarding") }
    }

    init() {
        self.consentAnonymousTracking = UserDefaults.standard.bool(forKey: "trackingConsent")
        self.didCompleteOnboarding = UserDefaults.standard.bool(forKey: "didCompleteOnboarding")
    }

    func saveConsentIfPossible() {
        // Optional: If user is already authenticated later, you can store consent in Firestore.
        // For onboarding, local storage is enough. This call is safe no-op if not signed in.
        guard let uid = FirebaseManager.shared.auth.currentUser?.uid else { return }
        let doc = FirebaseManager.shared.db.collection("users").document(uid)
        doc.setData(["trackingConsent": consentAnonymousTracking], merge: true)
    }
}
