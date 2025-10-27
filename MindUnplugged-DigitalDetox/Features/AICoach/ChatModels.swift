//
//  ChatModels.swift
//  MindUnplugged-DigitalDetox
//

import Foundation

// who sent the message
enum ChatRole: String, Codable { case user, assistant, system }

// one chat message
struct ChatMessage: Identifiable, Codable, Equatable {
    var id: String = UUID().uuidString  // unique message id
    var role: ChatRole                  // sender type
    var text: String                    // message text
    var createdAt: Date = Date()        // time sent
}
