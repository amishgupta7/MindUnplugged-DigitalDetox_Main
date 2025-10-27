//
//  DetoxChallengeModels.swift
//  MindUnplugged-DigitalDetox

import Foundation

enum ChallengeStatus: String, Codable {
    case active
    case completed
    case ended
}

struct DetoxChallenge: Codable {
    var daysTotal: Int
    var checkins: [String]            // array of "yyyy-MM-dd" strings
    var startDate: Date
    var status: ChallengeStatus

    var daysCompleted: Int { checkins.count }
    var isDone: Bool { daysCompleted >= daysTotal || status == .completed }
}
