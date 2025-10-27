//
//  MoodStatsViewModel.swift
//  MindUnplugged-DigitalDetox
//
//  Created by Amish Gupta on 10/4/25.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore
import Combine

@MainActor
final class MoodStatsViewModel: ObservableObject {
    @Published var scope: StatsScope = .week
    @Published var isLoading = false
    @Published var errorMessage: String?

    @Published var surveySeries: [SurveyPoint] = []
    @Published var predictionSeries: [PredictionPoint] = []
    @Published var sentimentSeries: [SentimentPoint] = []
    @Published var challenge: ChallengeSnapshot = .init(daysTotal: 0, daysDone: 0, status: "none")

    private let auth = FirebaseManager.shared.auth
    private let db   = FirebaseManager.shared.db

    func refresh() async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }

        // Ensure user (anonymous ok)
        if auth.currentUser == nil {
            _ = try? await auth.signInAnonymously()
        }
        guard let uid = auth.currentUser?.uid else { return }

        let since = Calendar.current.date(byAdding: .day, value: -scope.dayWindow+1, to: Date()) ?? Date()

        do {
            async let surveys = fetchSurveys(uid: uid, since: since)
            async let preds   = fetchPredictions(uid: uid, since: since)
            async let senti   = fetchJournalSentiments(uid: uid, since: since)
            async let chall   = fetchChallenge(uid: uid)

            let (s, p, j, c) = try await (surveys, preds, senti, chall)
            self.surveySeries = s.sorted { $0.date < $1.date }
            self.predictionSeries = p.sorted { $0.date < $1.date }
            self.sentimentSeries = j.sorted { $0.date < $1.date }
            self.challenge = c
        } catch {
            self.errorMessage = (error as NSError).localizedDescription
        }
    }

    // MARK: - Firestore fetchers

    private func fetchSurveys(uid: String, since: Date) async throws -> [SurveyPoint] {
        let qs = try await db.collection("users").document(uid)
            .collection("surveys")
            .whereField("createdAt", isGreaterThan: Timestamp(date: since))
            .order(by: "createdAt", descending: false)
            .getDocuments()

        var points: [SurveyPoint] = []
        for doc in qs.documents {
            let d = doc.data()
            let kind = d["kind"] as? String ?? ""
            let score = d["score"] as? Int ?? 0
            let ts = (d["createdAt"] as? Timestamp)?.dateValue() ?? Date()
            points.append(.init(date: ts, kind: kind, score: score))
        }
        return points
    }

    private func fetchPredictions(uid: String, since: Date) async throws -> [PredictionPoint] {
        let qs = try await db.collection("users").document(uid)
            .collection("predictions")
            .whereField("createdAt", isGreaterThan: Timestamp(date: since))
            .order(by: "createdAt", descending: false)
            .getDocuments()

        return qs.documents.map { doc in
            let d = doc.data()
            let score = d["score"] as? Double ?? 0
            let ts = (d["createdAt"] as? Timestamp)?.dateValue() ?? Date()
            return .init(date: ts, score: score)
        }
    }

    private func fetchJournalSentiments(uid: String, since: Date) async throws -> [SentimentPoint] {
        // Fetch all entries in range, then average per day
        let qs = try await db.collection("users").document(uid)
            .collection("journal")
            .whereField("createdAt", isGreaterThan: Timestamp(date: since))
            .order(by: "createdAt", descending: false)
            .getDocuments()

        // Group by yyyy-MM-dd
        var buckets: [String: [Double]] = [:]
        for doc in qs.documents {
            let d = doc.data()
            let score = d["sentimentScore"] as? Double ?? 0
            let ts = (d["createdAt"] as? Timestamp)?.dateValue() ?? Date()
            let key = ts.dayKey
            buckets[key, default: []].append(score)
        }

        let fmt = DateFormatter()
        fmt.calendar = .current
        fmt.timeZone = .current
        fmt.dateFormat = "yyyy-MM-dd"

        return buckets.compactMap { key, arr in
            guard let date = fmt.date(from: key) else { return nil }
            let avg = arr.reduce(0,+) / Double(arr.count)
            return SentimentPoint(date: date, value: avg)
        }
    }

    private func fetchChallenge(uid: String) async throws -> ChallengeSnapshot {
        let doc = try await db.collection("users").document(uid)
            .collection("challenges").document("current")
            .getDocument()

        guard let data = doc.data() else { return .init(daysTotal: 0, daysDone: 0, status: "none") }
        let total = data["daysTotal"] as? Int ?? 0
        let checkins = data["checkins"] as? [String] ?? []
        let status = (data["status"] as? String) ?? "active"
        return .init(daysTotal: total, daysDone: checkins.count, status: status)
    }
}
