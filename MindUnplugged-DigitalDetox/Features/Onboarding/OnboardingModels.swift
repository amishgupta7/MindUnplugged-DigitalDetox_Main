//
//  OnboardingModels.swift
//  MindUnplugged-DigitalDetox

import Foundation
import SwiftUI

struct OnboardingSlide: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let subtitle: String
    let systemImage: String   // using SF Symbols for now; you can replace with asset names
    let tint: Color
}
