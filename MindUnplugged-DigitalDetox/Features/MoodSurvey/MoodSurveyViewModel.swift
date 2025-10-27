//
//  MoodSurveyViewModel.swift
//  MindUnplugged-DigitalDetox

//  Created by Amish Gupta on 09/29/2025

import Foundation
import FirebaseAuth
import FirebaseFirestore
import Combine

@MainActor
final class MoodSurveyViewModel: ObservableObject {
    @Published var kind: SurveyKind = .gad7 {
        didSet {
            lastResult = nil
            lastSavedForKind = nil
            submitSucceeded = false
            submitLocked = false          // ← unlock on survey change
            errorMessage = nil
            loadQuestions(for: kind)
            Task { await fetchLastSaved(for: kind) }
        }
    }


    @Published var questions: [SurveyQuestion] = []
    @Published var answers: [Int?] = []
    @Published var index: Int = 0
    @Published var isSaving: Bool = false
    @Published var errorMessage: String?
    @Published var lastResult: SurveyResult?
    @Published var submitSucceeded: Bool = false   // show success banner
    @Published var lastSavedForKind: SurveyResult? // previously saved result for current kind
    @Published var submitLocked: Bool = false


    private let auth = FirebaseManager.shared.auth
    private let db   = FirebaseManager.shared.db

    var progress: Double {
        guard !questions.isEmpty else { return 0 }
        let answered = answers.compactMap { $0 }.count
        return Double(answered) / Double(questions.count)
    }

    var canGoNext: Bool {
        index < questions.count && answers[index] != nil
    }
    var isLast: Bool { index == questions.count - 1 }

    init() {
        loadQuestions(for: .gad7)
        Task { await fetchLastSaved(for: .gad7) }
    }

    func select(_ value: Int) {
        answers[index] = value
    }

    func next() {
        guard canGoNext else { return }
        if !isLast { index += 1 }
    }

    func back() {
        if index > 0 { index -= 1 }
    }

    func reset() {
        lastResult = nil
        lastSavedForKind = nil
        submitSucceeded = false
        submitLocked = false              // ← unlock on reset
        errorMessage = nil
        loadQuestions(for: kind)
        Task { await fetchLastSaved(for: kind) }
    }



    func submit() async {
        errorMessage = nil
        guard answers.allSatisfy({ $0 != nil }) else {
            errorMessage = "Please answer every question."
            return
        }
        
        if FirebaseManager.shared.auth.currentUser == nil {
            do { _ = try await FirebaseManager.shared.auth.signInAnonymously() }
            catch { /* let write continue; we still show local result */ }
        }

        isSaving = true
        let flat = answers.map { $0 ?? 0 }

        let score = computeScore(kind: kind, answers: flat)
        let severity = severityLabel(kind: kind, score: score)
        let result = SurveyResult(kind: kind.rawValue, score: score, severity: severity, answers: flat, createdAt: Date())
        self.lastResult = result

        do {
            if let uid = FirebaseManager.shared.auth.currentUser?.uid {
                try await FirebaseManager.shared.db
                    .collection("users").document(uid)
                    .collection("surveys").addDocument(data: [
                        "kind": result.kind,
                        "score": result.score,
                        "severity": result.severity,
                        "answers": result.answers,
                        "createdAt": FieldValue.serverTimestamp()
                    ])
                submitSucceeded = true                    // ✅ success flag
                //Task { try? await Task.sleep(nanoseconds: 2_000_000_000); submitSucceeded = false }
                await fetchLastSaved(for: kind)           // ✅ refresh prior score banner
                submitLocked = true
            }
        } catch {
            errorMessage = (error as NSError).localizedDescription
            submitSucceeded = false
        }

        isSaving = false
    }

    // MARK: - Question banks
    private func loadQuestions(for kind: SurveyKind) {
        index = 0; errorMessage = nil
        switch kind {
        case .gad7:
            questions = [
                "Feeling nervous, anxious, or on edge",
                "Not being able to stop or control worrying",
                "Worrying too much about different things",
                "Trouble relaxing",
                "Being so restless that it is hard to sit still",
                "Becoming easily annoyed or irritable",
                "Feeling afraid as if something awful might happen"
            ].map { SurveyQuestion(text: $0) }
            answers = Array(repeating: nil, count: 7)

        case .phq9:
            questions = [
                "Little interest or pleasure in doing things",
                "Feeling down, depressed, or hopeless",
                "Trouble falling or staying asleep, or sleeping too much",
                "Feeling tired or having little energy",
                "Poor appetite or overeating",
                "Feeling bad about yourself — or that you are a failure or have let yourself or your family down",
                "Trouble concentrating on things, such as reading or watching television",
                "Moving or speaking so slowly that other people could have noticed; or the opposite — being so fidgety or restless",
                "Thoughts that you would be better off dead, or of hurting yourself"
            ].map { SurveyQuestion(text: $0) }
            answers = Array(repeating: nil, count: 9)

        case .pss10:
            // Perceived Stress Scale (10); reverse score items: 4,5,7,8 (0-based idx 3,4,6,7) are positive statements
            questions = [
                "In the last month, how often have you been upset because of something that happened unexpectedly?",
                "… felt that you were unable to control the important things in your life?",
                "… felt nervous and 'stressed'?",
                "… felt confident about your ability to handle your personal problems?",
                "… felt that things were going your way?",
                "… found that you could not cope with all the things you had to do?",
                "… been able to control irritations in your life?",
                "… felt that you were on top of things?",
                "… been angered because of things that happened that were outside of your control?",
                "… felt difficulties were piling up so high that you could not overcome them?"
            ].map { SurveyQuestion(text: $0) }
            answers = Array(repeating: nil, count: 10)
        }
    }

    // MARK: - Scoring
    private func computeScore(kind: SurveyKind, answers: [Int]) -> Int {
        switch kind {
        case .gad7, .phq9:
            // answers already 0..3
            return answers.reduce(0, +)
        case .pss10:
            // answers 0..4; reverse score items at indices [3,4,6,7]
            let reverse = Set([3,4,6,7])
            return answers.enumerated().map { idx, v in
                reverse.contains(idx) ? (4 - v) : v
            }.reduce(0, +)
        }
    }

    private func severityLabel(kind: SurveyKind, score: Int) -> String {
        switch kind {
        case .gad7:
            switch score {
            case 0...4:   return "Minimal anxiety"
            case 5...9:   return "Mild anxiety"
            case 10...14: return "Moderate anxiety"
            default:      return "Severe anxiety"
            }
        case .phq9:
            switch score {
            case 0...4:    return "Minimal depression"
            case 5...9:    return "Mild depression"
            case 10...14:  return "Moderate depression"
            case 15...19:  return "Moderately severe"
            default:       return "Severe depression"
            }
        case .pss10:
            switch score {
            case 0...13:   return "Low stress"
            case 14...26:  return "Moderate stress"
            default:       return "High stress"
            }
        }
    }
    
    func fetchLastSaved(for kind: SurveyKind) async {
        guard let uid = auth.currentUser?.uid else { return }
        do {
            let snap = try await db
                .collection("users").document(uid)
                .collection("surveys")
                .whereField("kind", isEqualTo: kind.rawValue)
                .order(by: "createdAt", descending: true)
                .limit(to: 1)
                .getDocuments()

            if let doc = snap.documents.first {
                let data = doc.data()
                let score = data["score"] as? Int ?? 0
                let sev = data["severity"] as? String ?? ""
                let ans = data["answers"] as? [Int] ?? []
                let ts = data["createdAt"] as? Timestamp
                let dt = ts?.dateValue() ?? Date()
                self.lastSavedForKind = SurveyResult(kind: kind.rawValue,
                                                     score: score,
                                                     severity: sev,
                                                     answers: ans,
                                                     createdAt: dt)
            } else {
                self.lastSavedForKind = nil
            }
        } catch {
            // Non-fatal: just skip showing last saved
            // You can optionally set errorMessage = ...
        }
    }

}
