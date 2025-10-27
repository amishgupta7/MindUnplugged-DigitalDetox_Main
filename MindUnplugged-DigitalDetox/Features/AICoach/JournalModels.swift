//
//  JournalModels.swift
//  MindUnplugged-DigitalDetox


import Foundation

struct JournalEntry: Codable, Identifiable {
    var id: String = UUID().uuidString
    var text: String
    var sentimentLabel: String
    var sentimentScore: Double
    var createdAt: Date
}
