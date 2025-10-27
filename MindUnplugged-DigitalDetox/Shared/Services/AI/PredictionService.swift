//
//  PredictionService.swift
//  MindUnplugged-DigitalDetox

import Foundation

struct PredictionInput {
    var screenTimeHours: Double   // 0...16
    var sleepHours: Double        // 0...14
}

struct PredictionOutput {
    let score: Double        // 0...100
    let label: String        // "Low / Moderate / High"
    let suggestion: String
}

enum PredictionService {
    static func predict(_ input: PredictionInput) -> PredictionOutput {
        let st = max(0, min(16, input.screenTimeHours))
        let sl = max(0, min(14, input.sleepHours))

        let scoreRaw =
            4.0 * st
          - 3.0 * sl
          + 0.35 * pow(st, 1.35)
          + 28.0

        let score = max(0, min(100, scoreRaw))

        let label: String
        let suggestion: String
        switch score {
        case 0..<35:
            label = "Low"
            suggestion = "You’re in a good zone. Keep your routine; consider a short walk and hydration."
        case 35..<65:
            label = "Moderate"
            suggestion = "Plan a 20–30 min offline block. Try box-breathing 4×4×4×4 and avoid doomscrolling."
        default:
            label = "High"
            suggestion = "Take a longer break (45–60 min). Disable non-urgent notifications and do a calming activity."
        }
        return PredictionOutput(score: score, label: label, suggestion: suggestion)
    }

    // NEW: explain contributions in friendly terms
    static func drivers(screenTime: Double, sleep: Double) -> [MoodPredictionViewModel.Driver] {
        let stImpact = 4.0 * screenTime + 0.35 * pow(max(0, screenTime), 1.35)
        let slImpact = -3.0 * sleep
        return [
            .init(title: "Screen time", value: "+\(Int(stImpact.rounded())) pts"),
            .init(title: "Sleep", value: "\(Int(slImpact.rounded())) pts"),
            .init(title: "Baseline", value: "+28 pts")
        ]
    }

    // NEW: micro-actions tailored to label + inputs
    static func microActions(for out: PredictionOutput, screenTime: Double, sleep: Double) -> [String] {
        var steps: [String] = []
        switch out.label {
        case "Low":
            steps.append("Keep one 20-min focus block phone-free; repeat tomorrow.")
            steps.append("Hydrate and take a 5-min nature break.")
            steps.append("Write one ‘tiny win’ you can repeat.")
        case "Moderate":
            steps.append("Silence non-urgent notifications for 2 hours.")
            steps.append("Do 3 minutes of box-breathing (4-4-4-4).")
            steps.append("Plan an off-screen activity for this evening.")
        default:
            steps.append("Move your phone to another room for 45 minutes.")
            steps.append("Text someone supportive; ask for a quick check-in.")
            steps.append("Try a 10-minute walk before next screen session.")
        }
        // smart nudge if inputs are extreme
        if screenTime >= 6 { steps[0] = "Reduce today’s screen time by ~1 hour (batch notifications)." }
        if sleep <= 6 { steps[1] = "Aim for +1 hour sleep tonight (lights out 30 mins earlier)." }
        return steps
    }
}
