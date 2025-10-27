//
//  JournalViewModel.swift
//  MindUnplugged-DigitalDetox
//

import Foundation
import FirebaseAuth
import FirebaseFirestore
import FirebaseAI
import Combine

@MainActor
final class JournalViewModel: ObservableObject {

    // journal text
    @Published var text: String = ""
    var charCount: Int { text.count }
    let maxChars = 4000

    // AI outputs
    @Published var detectedLabel: String = ""   // Positive / Neutral / Negative
    @Published var detectedScore: Double = 0.0  // -1.0...1.0
    @Published var aiSummary: String = ""
    @Published var aiKeywords: [String] = []
    @Published var aiReframe: String = ""
    @Published var aiSteps: [String] = []

    // UI state
    @Published var isAnalyzing: Bool = false
    @Published var isSaving: Bool = false
    @Published var saveSucceeded: Bool = false
    @Published var errorMessage: String?

    // quick starter prompts
    let promptChips = [
        "One small win today…",
        "I’m grateful for…",
        "What’s on my mind is…",
        "Something that stressed me…",
        "If I could be kind to myself…"
    ]

    // Firebase
    private let auth = Auth.auth()
    private let db   = Firestore.firestore()

    // try models in this order
    private let modelCandidates = [
        "gemini-2.5-flash-lite",
        "gemini-2.5-flash",
        "gemini-1.5-flash"
    ]

    // Gemini via Firebase AI
    private lazy var ai = FirebaseAI.firebaseAI(backend: .googleAI())

    // insert chip text into editor
    func insertPrompt(_ chip: String) {
        if text.isEmpty { text = chip + " " }
        else { text += (text.last?.isWhitespace == true ? "" : " ") + chip + " " }
    }

    // ask AI to analyze journal
    func runAI() async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            clearAI()
            return
        }

        errorMessage = nil
        isAnalyzing = true
        defer { isAnalyzing = false }

        let prompt = buildPrompt(userText: trimmed)

        var lastError: Error?
        for name in modelCandidates {
            do {
                let cfg  = GenerationConfig(temperature: 0.6, maxOutputTokens: 600)
                let mdl  = ai.generativeModel(modelName: name, generationConfig: cfg)
                let resp = try await mdl.generateContent(prompt)
                let out  = parseAIJSON(resp.text ?? "")

                // fill results
                detectedLabel = out.sentiment.capitalized
                detectedScore = out.sentiment_score
                aiSummary     = out.summary
                aiKeywords    = Array(Set(out.keywords)).sorted()
                aiReframe     = out.reframe
                aiSteps       = Array(out.steps.prefix(3))

                // got something useful → stop
                if !aiSummary.isEmpty || !aiReframe.isEmpty || !aiSteps.isEmpty { return }
            } catch {
                lastError = error
                // try next model
            }
        }

        // all failed
        errorMessage = (lastError as NSError?)?.localizedDescription
            ?? "AI is unavailable right now. Please try again in a moment."
    }

    // clear AI fields
    func clearAI() {
        detectedLabel = ""
        detectedScore = 0
        aiSummary = ""
        aiKeywords = []
        aiReframe = ""
        aiSteps = []
    }

    // save entry to Firestore
    func save() async {
        errorMessage = nil
        saveSucceeded = false

        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorMessage = "Please write something before saving."
            return
        }
        if auth.currentUser == nil { _ = try? await auth.signInAnonymously() }

        isSaving = true
        defer { isSaving = false }

        do {
            guard let uid = auth.currentUser?.uid else { return }
            try await db.collection("users").document(uid)
                .collection("journal").addDocument(data: [
                    "text": trimmed,
                    "sentimentLabel": detectedLabel.isEmpty ? "Neutral" : detectedLabel,
                    "sentimentScore": detectedScore,
                    "aiSummary": aiSummary,
                    "aiKeywords": aiKeywords,
                    "aiReframe": aiReframe,
                    "aiSteps": aiSteps,
                    "createdAt": FieldValue.serverTimestamp()
                ])
            saveSucceeded = true
            text = ""
            clearAI()
            try? await Task.sleep(nanoseconds: 1_500_000_000) // brief success flash
            saveSucceeded = false
        } catch {
            errorMessage = (error as NSError).localizedDescription
        }
    }

    // build the exact JSON-only prompt
    private func buildPrompt(userText: String) -> String {
        """
        You are a supportive, non-clinical mental wellbeing coach for teens. Analyze the journal entry
        and reply ONLY with JSON (no extra text). Keep it short and practical.

        Return JSON with this exact schema (keys must match, no comments):
        {
          "sentiment": "positive|neutral|negative",
          "sentiment_score": -1.0..1.0,
          "summary": "1-2 sentence reflective summary",
          "keywords": ["lowercase", "themes", "3-8 items"],
          "reframe": "compassionate cognitive reframe in 1-2 sentences",
          "steps": ["three micro-steps, imperative, short"]
        }

        Journal entry:
        \"\"\"\(userText)\"\"\"

        Respond with JSON only.
        """
    }

    // matches the prompt schema
    private struct AIOut: Decodable {
        let sentiment: String
        let sentiment_score: Double
        let summary: String
        let keywords: [String]
        let reframe: String
        let steps: [String]
    }

    // parse JSON from model text
    private func parseAIJSON(_ raw: String) -> AIOut {
        // remove ```json fences if present
        let cleaned = raw
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
        guard let start = cleaned.firstIndex(of: "{"),
              let end   = cleaned.lastIndex(of: "}") else {
            return AIOut(sentiment: "neutral", sentiment_score: 0, summary: "", keywords: [], reframe: "", steps: [])
        }
        let json = String(cleaned[start...end])
        if let data = json.data(using: .utf8),
           let out  = try? JSONDecoder().decode(AIOut.self, from: data) {
            return out
        }
        return AIOut(sentiment: "neutral", sentiment_score: 0, summary: "", keywords: [], reframe: "", steps: [])
    }
}

