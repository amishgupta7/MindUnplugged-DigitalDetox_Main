//
//  ChatbotViewModel.swift
//  MindUnplugged-DigitalDetox
//

import Foundation
import FirebaseAuth
import FirebaseFirestore
import Combine

@MainActor
final class ChatbotViewModel: ObservableObject {
    // user input text
    @Published var input: String = ""
    // chat history
    @Published var messages: [ChatMessage] = []
    // show typing dots
    @Published var isTyping: Bool = false
    // error from API/Firebase
    @Published var errorMessage: String?
    // groups messages into one chat
    @Published var sessionId: String = UUID().uuidString

    // firebase handles
    private let auth = Auth.auth()
    private let db   = Firestore.firestore()

    // quick preset prompts
    let presets = [
        "Give me a 2-minute calming exercise",
        "I feel anxious about school",
        "Help me plan a tiny digital detox today",
        "I want a better bedtime routine"
    ]

    init() {
        // system prompt for the AI
        messages.append(.init(role: .system, text:
        """
        You are a supportive, non-clinical wellbeing assistant for teens. Be kind, short, practical.
        Avoid diagnoses. If crisis/self-harm is mentioned, advise contacting local emergency services
        or a trusted adult.
        """))
    }

    // send a message (or preset)
    func send(text: String? = nil) async {
        let content = (text ?? input).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !content.isEmpty else { return }
        input = ""; errorMessage = nil

        // make sure user is signed in (anon ok)
        if auth.currentUser == nil { _ = try? await auth.signInAnonymously() }

        // add user message
        let userMsg = ChatMessage(role: .user, text: content)
        messages.append(userMsg)
        await log(userMsg)

        // get AI reply
        isTyping = true
        do {
            let reply = try await ChatService.shared.send(messages: messages)
            messages.append(reply)
            await log(reply)
        } catch {
            errorMessage = (error as NSError).localizedDescription
        }
        isTyping = false
    }

    // ask the AI again for the last user message
    func regenerate() async {
        guard let lastUser = messages.last(where: { $0.role == .user }) else { return }
        if let last = messages.last, last.role == .assistant { messages.removeLast() }
        await send(text: lastUser.text)
    }

    // start a fresh chat
    func newSession() {
        sessionId = UUID().uuidString
        input = ""; errorMessage = nil
        messages = [
            .init(role: .system, text:
            """
            You are a supportive, non-clinical wellbeing assistant for teens. Be kind, short, practical.
            Avoid diagnoses. If crisis/self-harm is mentioned, advise contacting local emergency services
            or a trusted adult.
            """)
        ]
    }

    // save one message to Firestore
    private func log(_ msg: ChatMessage) async {
        guard let uid = auth.currentUser?.uid else { return }
        do {
            try await db.collection("users").document(uid)
                .collection("chats").document(sessionId)
                .collection("messages").document(msg.id)
                .setData([
                    "role": msg.role.rawValue,
                    "text": msg.text,
                    "createdAt": FieldValue.serverTimestamp()
                ])
        } catch { /* ignore log errors */ }
    }
}

