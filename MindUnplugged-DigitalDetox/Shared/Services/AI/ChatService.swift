//
//  ChatService.swift
//  MindUnplugged-DigitalDetox

import Foundation
import FirebaseAI

/// Default model tuned for low-cost dev (swap to "gemini-2.5-flash" if you prefer)
private let kModelName = "gemini-2.5-flash-lite"

/// Short safety/tone primer (kept brief to save tokens)
private let kSystemPrompt =
"""
You are a supportive, non-clinical wellbeing assistant for teens. Be kind, concise, and practical.
Offer small steps, breathing exercises, reframes, and gentle prompts. Avoid diagnoses. If crisis or
self-harm is mentioned, advise contacting local emergency services or a trusted adult.
"""

final class ChatService {
    static let shared = ChatService(); private init() {}

    // Firebase AI Logic handle + model
    private lazy var ai = FirebaseAI.firebaseAI(backend: .googleAI())

    private lazy var model: GenerativeModel = {
        // Cap tokens to control cost; tweak temperature for style
        let cfg = GenerationConfig(temperature: 0.7, maxOutputTokens: 600)
        return ai.generativeModel(modelName: kModelName, generationConfig: cfg)
    }()

    /// Sends the running transcript and returns ONE assistant message.
    /// Uses the string-based `generateContent(_:)` convenience to avoid `Content`/`Part` types.
    func send(messages: [ChatMessage]) async throws -> ChatMessage {
        let prompt = buildPrompt(from: messages)
        let resp = try await model.generateContent(prompt)
        let text = resp.text ?? "Sorry, I couldn’t think of a reply."
        return ChatMessage(role: .assistant, text: text)
    }

    /// Builds a compact prompt: system primer + last few turns to keep token use small.
    private func buildPrompt(from messages: [ChatMessage], keepLastUserTurns n: Int = 6) -> String {
        // Keep only last N user/assistant turns (drop very old history); include system once.
        var recent: [ChatMessage] = []
        var userCount = 0
        for m in messages.reversed() {
            if m.role == .system { continue }
            if m.role == .user { userCount += 1 }
            recent.append(m)
            if userCount >= n { break }
        }
        recent = recent.reversed()

        // Simple chat transcript format works well with Gemini:
        var lines: [String] = []
        lines.append("SYSTEM:\n\(kSystemPrompt)")
        for m in recent {
            switch m.role {
            case .user:      lines.append("USER:\n\(m.text)")
            case .assistant: lines.append("ASSISTANT:\n\(m.text)")
            case .system:    break
            }
        }
        // Ask model for the next assistant turn:
        lines.append("ASSISTANT:")

        return lines.joined(separator: "\n\n")
    }
}

