//
//  MoodSurveyModels.swift
//  MindUnplugged-DigitalDetox
//
//  Created by Amish Gupta on 09/18/25.

import Foundation
import SwiftUI

enum SurveyKind: String, CaseIterable, Identifiable {
    case gad7 = "GAD-7"
    case phq9 = "PHQ-9"
    case pss10 = "PSS-10"

    var id: String { rawValue }
}

struct SurveyQuestion: Identifiable, Hashable {
    let id = UUID()
    let text: String
}

enum LikertOption: Int, CaseIterable, Identifiable {
    case zero = 0, one, two, three, four // four is only shown for PSS-10
    var id: Int { rawValue }

    var titleGAD_PHQ: String {
        switch self {
        case .zero:  return "Not at all"
        case .one:   return "Several days"
        case .two:   return "More than half the days"
        case .three: return "Nearly every day"
        case .four:  return "" // not used
        }
    }

    var titlePSS: String {
        switch self {
        case .zero: return "Never"
        case .one:  return "Almost never"
        case .two:  return "Sometimes"
        case .three:return "Fairly often"
        case .four: return "Very often"
        }
    }
}

struct SurveyResult: Codable {
    let kind: String
    let score: Int
    let severity: String
    let answers: [Int]
    let createdAt: Date
}
