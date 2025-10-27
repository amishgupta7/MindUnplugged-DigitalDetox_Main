//
//  MoodPredictionModels.swift
//  MindUnplugged-DigitalDetox
//
//  Created by Amish Gupta on 10/4/25.
//

import Foundation

struct MoodPredictionRecord: Codable {
    var screenTimeHours: Double
    var sleepHours: Double
    var score: Double
    var label: String
    var suggestion: String
    var createdAt: Date
}
