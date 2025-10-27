//
//  MoodSurveyView.swift
//  MindUnplugged-DigitalDetox
//
//  Created by Amish Gupta on 09/26/25.

import SwiftUI

private extension SurveyKind {
    var fullName: String {
        switch self {
        case .gad7: return "GAD-7 • Generalized Anxiety Disorder (7-item)"
        case .phq9: return "PHQ-9 • Patient Health Questionnaire (9-item)"
        case .pss10:return "PSS-10 • Perceived Stress Scale (10-item)"
        }
    }
    var blurb: String {
        switch self {
        case .gad7:
            return "Screens anxiety symptoms over the last two weeks. Each item is rated 0–3 from “Not at all” to “Nearly every day.”"
        case .phq9:
            return "Screens depressive symptoms over the last two weeks. Each item is rated 0–3 from “Not at all” to “Nearly every day.”"
        case .pss10:
            return "Measures perceived stress over the last month. Each item is rated 0–4 from “Never” to “Very often.” Some items are reverse-scored."
        }
    }
    var scoringText: String {
        switch self {
        case .gad7:
            return "Total score 0–21 (sum of 7 items). Severity: 0–4 “Minimal”, 5–9 “Mild”, 10–14 “Moderate”, 15–21 “Severe”."
        case .phq9:
            return "Total score 0–27 (sum of 9 items). Severity: 0–4 “Minimal”, 5–9 “Mild”, 10–14 “Moderate”, 15–19 “Moderately severe”, 20–27 “Severe”."
        case .pss10:
            return "Reverse-score items 4, 5, 7, 8; then sum for a total 0–40. Severity: 0–13 “Low stress”, 14–26 “Moderate stress”, 27–40 “High stress”."
        }
    }
    var tint: Color {
        switch self {
        case .gad7: return .teal
        case .phq9: return .purple
        case .pss10: return .indigo
        }
    }
    var softBackground: Color {
        tint.opacity(0.08)
    }
}

struct MoodSurveyView: View {
    @StateObject private var vm = MoodSurveyViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {

                VStack(spacing: 8) {
                    Image(systemName: "leaf.circle.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 64, height: 64)
                        .foregroundStyle(.teal)   // theme color
                        .padding(.top, 6)

                    Text("Mood Survey")
                        .font(.title).bold()
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 10)

                VStack(spacing: 12) {

                    Picker("Survey", selection: $vm.kind) {
                        ForEach(SurveyKind.allCases) { k in
                            Text(k.rawValue).tag(k)
                        }
                    }
                    .pickerStyle(.segmented)
                    .tint(vm.kind.tint) // theme color
                    .padding(.horizontal)

                    ProgressView(value: vm.progress)
                        .tint(vm.kind.tint)
                        .padding(.horizontal)

                    if let last = vm.lastSavedForKind {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Last submitted: \(last.kind) score \(last.score)")
                                .font(.subheadline).bold()
                            Text("\(last.severity) • \(last.createdAt.formatted(date: .abbreviated, time: .shortened))")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal)
                    }


                    if vm.submitSucceeded {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Score submitted successfully.")
                        }
                        .foregroundStyle(.green)
                        .font(.subheadline)
                        .padding(.horizontal)
                    }

                    // Question card
                    if !vm.questions.isEmpty {
                        let q = vm.questions[vm.index]
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Question \(vm.index + 1) of \(vm.questions.count)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)

                            Text(q.text)
                                .font(.title3).bold()
                                .fixedSize(horizontal: false, vertical: true)

                            // Options
                            if vm.kind == .pss10 {
                                ForEach([0, 1, 2, 3, 4], id: \.self) { v in
                                    optionRow(title: LikertOption(rawValue: v)!.titlePSS,
                                              selected: vm.answers[vm.index] == v) {
                                        vm.select(v)
                                    }
                                }
                            } else {
                                ForEach([0, 1, 2, 3], id: \.self) { v in
                                    optionRow(title: LikertOption(rawValue: v)!.titleGAD_PHQ,
                                              selected: vm.answers[vm.index] == v) {
                                        vm.select(v)
                                    }
                                }
                            }
                        }
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color(.secondarySystemBackground))
                        )
                        .padding(.horizontal)
                    }


                    if let err = vm.errorMessage {
                        Text(err)
                            .foregroundColor(.red)
                            .font(.footnote)
                            .padding(.horizontal)
                    }

                    if let result = vm.lastResult {
                        VStack(spacing: 4) {
                            Text("\(result.kind) score: \(result.score)")
                                .font(.headline)
                            Text(result.severity)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.top, 4)
                    }

                    HStack {
                        Button("Back") { vm.back() }
                            .buttonStyle(.bordered)
                            .disabled(vm.index == 0)

                        Spacer()

                        if vm.isLast {
                            Button {
                                Task { await vm.submit() }
                            } label: {
                                if vm.isSaving { ProgressView() } else { Text("Submit") }
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(vm.kind.tint) // theme color
                            .disabled(!vm.canGoNext || vm.isSaving || vm.submitSucceeded)
                        } else {
                            Button("Next") {
                                vm.next()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(vm.kind.tint) // theme color
                            .disabled(!vm.canGoNext)
                        }
                    }
                    .padding(.horizontal)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(vm.kind.fullName)
                            .font(.headline)

                        Text(vm.kind.blurb)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Divider().overlay(vm.kind.softBackground)

                        Text("How scoring works")
                            .font(.subheadline).bold()

                        Text(vm.kind.scoringText)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(vm.kind.softBackground) // soft, per-tab color
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(vm.kind.tint.opacity(0.15), lineWidth: 1)
                    )
                    .padding(.horizontal)
                    .padding(.bottom, 6)
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private func optionRow(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(selected ? vm.kind.tint : .primary)
                Text(title)
                Spacer()
            }
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
        .contentShape(Rectangle())
    }
}
