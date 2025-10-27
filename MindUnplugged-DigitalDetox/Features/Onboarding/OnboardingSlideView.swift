//
//  OnboardingSlideView.swift
//  MindUnplugged-DigitalDetox

import SwiftUI

struct OnboardingSlideView: View {
    let slide: OnboardingSlide

    var body: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 0)

            ZStack {
                Circle()
                    .fill(slide.tint.opacity(0.15))
                    .frame(width: 180, height: 180)
                Image(systemName: slide.systemImage)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 120, height: 120)
                    .foregroundStyle(slide.tint)
                    .shadow(radius: 6, x: 0, y: 2)
            }
            .padding(.bottom, 8)

            Text(slide.title)
                .font(.system(size: 28, weight: .bold))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            Text(slide.subtitle)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)

            Spacer(minLength: 0)
        }
        .padding(.vertical, 24)
    }
}

