//
//  DetoxChallengeViewModel.swift
//  MindUnplugged-DigitalDetox
//
//  Created by Bhaskar Prasad on 09/24/25.

//  DetoxChallengeViewModel.swift
//  MindUnplugged-DigitalDetox

import Foundation
import FirebaseAuth
import FirebaseFirestore
import Combine

@MainActor
final class DetoxChallengeViewModel: ObservableObject {
    @Published var challenge: DetoxChallenge?
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var successMessage: String?

    private let auth = FirebaseManager.shared.auth
    private let db   = FirebaseManager.shared.db


    /// Fraction completed based on number of check-ins.
    var progress: Double {
        guard let c = challenge else { return 0 }
        return Double(c.daysCompleted) / Double(max(1, c.daysTotal))
    }

    var dayLabel: String {
        guard let c = challenge else { return "No active challenge" }
        let currentDayDisplay = max(min(c.daysCompleted, c.daysTotal), 1)
        return "Day \(currentDayDisplay) of \(c.daysTotal)"
    }

    /// Whether today's dayKey is already recorded.
    var hasCheckedInToday: Bool {
        guard let c = challenge else { return false }
        return c.checkins.contains(Date().dayKey)
    }


    func load() async {
        errorMessage = nil
        isLoading = true

        // Ensure we have a user (anonymous OK)
        if auth.currentUser == nil {
            _ = try? await auth.signInAnonymously()
        }

        guard let uid = auth.currentUser?.uid else {
            isLoading = false
            return
        }

        do {
            let doc = try await db.collection("users").document(uid)
                .collection("challenges").document("current").getDocument()
            if let data = doc.data() {
                self.challenge = try decodeChallenge(data: data)
            } else {
                self.challenge = nil
            }
        } catch {
            self.errorMessage = (error as NSError).localizedDescription
        }
        isLoading = false
    }

    func start(days: Int) async {
        errorMessage = nil; successMessage = nil
        isLoading = true

        if auth.currentUser == nil {
            _ = try? await auth.signInAnonymously()
        }
        guard let uid = auth.currentUser?.uid else { isLoading = false; return }

        let now = Date()
        let newChallenge = DetoxChallenge(daysTotal: days,
                                          checkins: [],
                                          startDate: now,
                                          status: .active)

        do {
            try await db.collection("users").document(uid)
                .collection("challenges").document("current")
                .setData(encodeChallenge(newChallenge, includeTimestamps: true), merge: false)
            self.challenge = newChallenge
            self.success("Started a \(days)-day challenge.")
        } catch {
            self.errorMessage = (error as NSError).localizedDescription
        }
        isLoading = false
    }

    func dailyCheckIn() async {
        guard var c = challenge, c.status == .active else { return }
        errorMessage = nil; successMessage = nil

        let today = Date().dayKey
        guard !c.checkins.contains(today) else {
            success("Already checked in today.")
            return
        }
        c.checkins.append(today)

        // Auto-complete if reached total
        if c.checkins.count >= c.daysTotal {
            c.status = .completed
            success("Challenge completed! 🎉")
        } else {
            success("Nice job — checked in for today.")
        }

        await saveChallenge(c)
    }

    func endChallenge() async {
        guard challenge != nil else { return }
        errorMessage = nil; successMessage = nil

        guard let uid = auth.currentUser?.uid else { return }
        isLoading = true
        defer { isLoading = false }

        do {
            try await db.collection("users").document(uid)
                .collection("challenges").document("current")
                .delete()
            self.challenge = nil              // clears local state so emptyState shows
            success("Challenge ended.")
        } catch {
            self.errorMessage = (error as NSError).localizedDescription
        }
    }


    private func saveChallenge(_ updated: DetoxChallenge) async {
        guard let uid = auth.currentUser?.uid else { return }
        isLoading = true
        defer { isLoading = false }

        do {
            try await db.collection("users").document(uid)
                .collection("challenges").document("current")
                .setData(encodeChallenge(updated, includeTimestamps: true), merge: true)
            self.challenge = updated
        } catch {
            self.errorMessage = (error as NSError).localizedDescription
        }
    }


    private func success(_ msg: String) {
        self.successMessage = msg
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if self.successMessage == msg { self.successMessage = nil }
        }
    }

    private func encodeChallenge(_ c: DetoxChallenge, includeTimestamps: Bool) -> [String: Any] {
        var data: [String: Any] = [
            "daysTotal": c.daysTotal,
            "checkins": c.checkins,
            "status": c.status.rawValue
        ]
        if includeTimestamps {
            data["updatedAt"] = FieldValue.serverTimestamp()
            data["startDate"] = Timestamp(date: c.startDate)
        }
        return data
    }

    private func decodeChallenge(data: [String: Any]) throws -> DetoxChallenge {
        let daysTotal = data["daysTotal"] as? Int ?? 14
        let checkins = data["checkins"] as? [String] ?? []
        let statusRaw = data["status"] as? String ?? ChallengeStatus.active.rawValue
        let status = ChallengeStatus(rawValue: statusRaw) ?? .active

        let start: Date
        if let ts = data["startDate"] as? Timestamp {
            start = ts.dateValue()
        } else {
            start = Date()
        }
        return DetoxChallenge(daysTotal: daysTotal, checkins: checkins, startDate: start, status: status)
    }
}

