//
//  SentimentService.swift
//  MindUnplugged-DigitalDetox


import Foundation
import NaturalLanguage

enum SentimentLabel: String {
    case positive = "Positive"
    case neutral  = "Neutral"
    case negative = "Negative"
}

struct SentimentResult {
    let label: SentimentLabel
    let score: Double
}

final class SentimentService {

    static let shared = SentimentService()

    private init() {}

    func analyze(_ text: String) -> SentimentResult {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return SentimentResult(label: .neutral, score: 0.0)
        }

        // Prefer the on-device Apple sentiment if available (iOS 17+)
        if #available(iOS 17.0, *) {
            let tagger = NLTagger(tagSchemes: [.sentimentScore])
            tagger.string = trimmed
            let (tag, _) = tagger.tag(at: trimmed.startIndex,
                                      unit: .paragraph,
                                      scheme: .sentimentScore)
            if let raw = tag?.rawValue, let value = Double(raw) {
                // Apple's sentimentScore is -1.0...1.0, map to label
                let label: SentimentLabel
                switch value {
                case let x where x >= 0.25: label = .positive
                case let x where x <= -0.25: label = .negative
                default: label = .neutral
                }
                return SentimentResult(label: label, score: value)
            }
        }

        let posWords = Set(["good","great","happy","calm","relaxed","awesome","love","proud","excited","ok","fine","better","improved","joy"])
        let negWords = Set(["bad","sad","angry","anxious","stressed","worried","hate","awful","terrible","upset","tired","depressed","worse","panic"])

        let tokens = trimmed
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }

        let positives = tokens.filter { posWords.contains($0) }.count
        let negatives = tokens.filter { negWords.contains($0) }.count
        let score = Double(positives - negatives)
        let norm = max(-1.0, min(1.0, score / 5.0))

        let label: SentimentLabel = norm >= 0.25 ? .positive : (norm <= -0.25 ? .negative : .neutral)
        return SentimentResult(label: label, score: norm)
    }
}
