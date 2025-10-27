//
//  DataExportService.swift
//  MindUnplugged-DigitalDetox

import Foundation
import FirebaseFirestore

enum DataExportService {
    struct ExportBlob: Codable {
        let userId: String
        let exportedAt: Date
        let surveys: [[String: AnyCodable]]
        let journal: [[String: AnyCodable]]
        let predictions: [[String: AnyCodable]]
        let challenge: [String: AnyCodable]?
    }

    static func exportAll(for uid: String, db: Firestore) async throws -> URL {
        // Fetch everything (best-effort)
        async let surveysSnap = db.collection("users").document(uid).collection("surveys").order(by: "createdAt").getDocuments()
        async let journalSnap = db.collection("users").document(uid).collection("journal").order(by: "createdAt").getDocuments()
        async let predsSnap   = db.collection("users").document(uid).collection("predictions").order(by: "createdAt").getDocuments()
        async let challenge   = db.collection("users").document(uid).collection("challenges").document("current").getDocument()

        let (s, j, p, c) = try await (surveysSnap, journalSnap, predsSnap, challenge)

        let surveys = s.documents.map { AnyCodable.dict($0.data()) }
        let journal = j.documents.map { AnyCodable.dict($0.data()) }
        let preds   = p.documents.map { AnyCodable.dict($0.data()) }
        let chall   = c.data().map { AnyCodable.dict($0) }

        let blob = ExportBlob(userId: uid, exportedAt: Date(),
                              surveys: surveys, journal: journal, predictions: preds, challenge: chall)

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(blob)

        // Write to temp file
        let df = DateFormatter(); df.dateFormat = "yyyyMMdd_HHmmss"
        let filename = "MindUnplugged_Export_\(df.string(from: Date())).json"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        try data.write(to: url, options: .atomic)
        return url
    }
}

/// Codable wrapper for heterogenous Firestore dictionaries
struct AnyCodable: Codable {
    let value: Any

    static func dict(_ d: [String: Any]) -> [String: AnyCodable] {
        d.mapValues { AnyCodable(value: $0) }
    }

    init(value: Any) { self.value = value }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch value {
        case let v as String: try container.encode(v)
        case let v as Int: try container.encode(v)
        case let v as Double: try container.encode(v)
        case let v as Bool: try container.encode(v)
        case let v as [String: Any]: try container.encode(AnyCodable.dict(v))
        case let v as [Any]: try container.encode(v.map { AnyCodable(value: $0) })
        case let v as Timestamp: try container.encode(v.dateValue().iso8601String)
        case let v as Date: try container.encode(v.iso8601String)
        default:
            try container.encodeNil()
        }
    }

    init(from decoder: Decoder) throws { self.value = "" } // not needed for export
}

private extension Date {
    var iso8601String: String {
        let f = ISO8601DateFormatter(); return f.string(from: self)
    }
}
