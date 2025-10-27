//
//  AuthModels.swift
//  MindUnplugged-DigitalDetox


import Foundation

struct UserProfile: Codable {
    var uid: String
    var email: String?
    var isAnonymous: Bool
    var trackingConsent: Bool
    var createdAt: Date
    var lastLoginAt: Date
}
