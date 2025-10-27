//
//  MoodStatsModels.swift
//  MindUnplugged-DigitalDetox
//
//  Created by Amish Gupta on 10/4/25.
//

import Foundation

enum StatsScope: String, CaseIterable, Identifiable {
    case week = "Week"
    case month = "Month"
    var id: String { rawValue }

    var dayWindow: Int {
        switch self {
        case .week:  return 7
        case .month: return 30
        }
    }
}

struct SurveyPoint: Identifiable {
    let id = UUID()
    let date: Date
    let kind: String     // "GAD-7", "PHQ-9", "PSS-10"
    let score: Int
}

struct PredictionPoint: Identifiable {
    let id = UUID()
    let date: Date
    let score: Double    // 0..100
}

struct SentimentPoint: Identifiable {
    let id = UUID()
    let date: Date
    let value: Double    // -1..1 (avg per day)
}

struct ChallengeSnapshot {
    let daysTotal: Int
    let daysDone: Int
    let status: String   // active / completed / ended / none
}
