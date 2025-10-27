//
//  MoodPredictionViewModel.swift
//  MindUnplugged-DigitalDetox
//
//  Created by Amish Gupta on 10/4/25.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore
import Combine

@MainActor
final class MoodPredictionViewModel: ObservableObject {
    // Inputs (seeded with reasonable defaults)
    @Published var screenTimeHours: Double = 3.0
    @Published var sleepHours: Double = 7.0

    // Outputs
    @Published var score: Double = 0
    @Published var label: String = "—"
    @Published var suggestion: String = ""
    @Published var drivers: [Driver] = []
    @Published var microActions: [String] = []

    // UI state
    @Published var exporting: Bool = false
    @Published var exportSucceeded: Bool = false
    @Published var errorMessage: String?
    @Published var pullingSources: Bool = false

    // Services
    private let auth = FirebaseManager.shared.auth
    private let db   = FirebaseManager.shared.db

    struct Driver: Identifiable { let id = UUID(); let title: String; let value: String }

    init() {
        runPrediction()
    }

    // MARK: - Prediction
    func runPrediction() {
        errorMessage = nil
        let out = PredictionService.predict(.init(screenTimeHours: screenTimeHours, sleepHours: sleepHours))
        score = out.score
        label = out.label
        suggestion = out.suggestion
        drivers = PredictionService.drivers(screenTime: screenTimeHours, sleep: sleepHours)
        microActions = PredictionService.microActions(for: out, screenTime: screenTimeHours, sleep: sleepHours)
    }

    // MARK: - Demo: randomize inputs (NO HealthKit / Screen Time APIs)
    func randomizeDemoData() {
        pullingSources = true
        defer { pullingSources = false }

        // Realistic ranges + a little jitter so each tap feels new.
        let stBase = [1.5, 2.0, 3.0, 3.5, 4.5, 5.5, 6.5].randomElement()!
        screenTimeHours = (stBase + Double.random(in: -0.4...0.6)).clamped(0, 16).rounded(to: 0.25)

        let slBase = [5.5, 6.0, 6.5, 7.0, 7.5, 8.0, 8.5].randomElement()!
        sleepHours = (slBase + Double.random(in: -0.3...0.4)).clamped(0, 14).rounded(to: 0.25)

        runPrediction()
    }

    // MARK: - What-if helpers
    func applyWhatIf(deltaScreen: Double = 0, deltaSleep: Double = 0) {
        screenTimeHours = (screenTimeHours + deltaScreen).clamped(0, 16).rounded(to: 0.25)
        sleepHours = (sleepHours + deltaSleep).clamped(0, 14).rounded(to: 0.25)
        runPrediction()
    }

    // MARK: - Export
    func exportToDashboard() async {
        exporting = true; exportSucceeded = false; errorMessage = nil
        if auth.currentUser == nil { _ = try? await auth.signInAnonymously() }
        guard let uid = auth.currentUser?.uid else { exporting = false; return }

        do {
            try await db.collection("users").document(uid)
                .collection("predictions")
                .addDocument(data: [
                    "screenTimeHours": screenTimeHours,
                    "sleepHours": sleepHours,
                    "score": score,
                    "label": label,
                    "suggestion": suggestion,
                    "createdAt": FieldValue.serverTimestamp()
                ])
            exportSucceeded = true
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            exportSucceeded = false
        } catch {
            errorMessage = (error as NSError).localizedDescription
        }
        exporting = false
    }
}

// MARK: - Small numeric helpers
fileprivate extension Double {
    func clamped(_ lo: Double, _ hi: Double) -> Double { min(max(self, lo), hi) }
    func rounded(to step: Double) -> Double { (self / step).rounded() * step }
}
