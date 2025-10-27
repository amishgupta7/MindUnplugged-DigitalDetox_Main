//
//  MoodPredictionView.swift
//  MindUnplugged-DigitalDetox
//
//  Created by Amish Gupta on 10/4/25.
//

import SwiftUI

struct MoodPredictionView: View {
    @StateObject private var vm = MoodPredictionViewModel()

    private var theme: Color {
        switch vm.label {
        case "Low": return .green
        case "Moderate": return .orange
        default: return .red
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                VStack(spacing: 8) {
                    Image(systemName: "leaf.circle.fill")
                        .resizable().scaledToFit()
                        .frame(width: 64, height: 64)
                        .foregroundStyle(.teal)
                    Text("Mood Prediction")
                        .font(.title).bold()
                    Text("“Estimate today’s stress risk — auto-pull from iPhone or try what-ifs.”")
                        .font(.subheadline).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 6)

                HStack(spacing: 10) {
                    Button {
                        vm.randomizeDemoData()
                    } label: {
                        if vm.pullingSources { ProgressView() } else { Label("Refresh from Phone", systemImage: "arrow.triangle.2.circlepath") }
                    }
                    .buttonStyle(.borderedProminent)

                }

                GroupBox("Inputs") {
                    VStack(spacing: 16) {
                        HStack {
                            Image(systemName: "iphone")
                            Text("Screen time (hrs)")
                            Spacer()
                            Text("\(vm.screenTimeHours, specifier: "%.1f")h").foregroundStyle(.secondary)
                        }
                        Slider(value: $vm.screenTimeHours, in: 0...16, step: 0.25)
                            .tint(.teal)
                            .onChange(of: vm.screenTimeHours) { _, _ in vm.runPrediction() }

                        HStack {
                            Image(systemName: "bed.double.fill")
                            Text("Sleep (hrs)")
                            Spacer()
                            Text("\(vm.sleepHours, specifier: "%.1f")h").foregroundStyle(.secondary)
                        }
                        Slider(value: $vm.sleepHours, in: 0...14, step: 0.25)
                            .tint(.indigo)
                            .onChange(of: vm.sleepHours) { _, _ in vm.runPrediction() }
                    }
                }

                GroupBox("Prediction") {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Predicted stress/anxiety").font(.headline)
                            Spacer()
                            labelPill(vm.label)
                        }

                        // Score gauge
                        VStack(alignment: .leading, spacing: 6) {
                            ProgressView(value: vm.score, total: 100).tint(theme)
                            HStack {
                                Text("Score: \(Int(vm.score)) / 100")
                                Spacer()
                                Text(hintForScore(vm.score))
                                    .foregroundStyle(.secondary).font(.footnote)
                            }
                        }

                        if !vm.suggestion.isEmpty {
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "lightbulb.max.fill")
                                Text(vm.suggestion)
                            }
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color(.tertiarySystemFill)))
                        }
                    }
                }

                GroupBox("What’s driving the risk") {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(vm.drivers) { d in
                            HStack {
                                Text(d.title)
                                Spacer()
                                Text(d.value).foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }

                GroupBox("Try one tiny action") {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(vm.microActions, id: \.self) { step in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "smallcircle.filled.circle")
                                Text(step)
                            }
                        }
                    }
                }

                VStack(spacing: 8) {
                    Button {
                        Task { await vm.exportToDashboard() }
                    } label: {
                        if vm.exporting { ProgressView() } else { Label("Export to Dashboard", systemImage: "square.and.arrow.down") }
                    }
                    .buttonStyle(.borderedProminent)

                    if vm.exportSucceeded {
                        Label("Exported successfully.", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green).font(.subheadline)
                    }
                    if let err = vm.errorMessage {
                        Text(err).foregroundStyle(.red).font(.footnote)
                    }
                }

                GroupBox("Tip") {
                    Text("Sleep can be read from HealthKit (allow in prompt). Screen Time access is limited on iOS; if not available, we’ll simulate realistic values so you can still explore ‘what-if’ scenarios.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .padding()
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func labelPill(_ label: String) -> some View {
        let color: Color = (label == "Low") ? .green : (label == "Moderate") ? .orange : .red
        Text(label)
            .font(.subheadline).bold()
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(Capsule().fill(color.opacity(0.15)))
            .foregroundStyle(color)
    }

    private func hintForScore(_ score: Double) -> String {
        switch score { case 0..<35: return "Low"; case 35..<65: return "Moderate"; default: return "High" }
    }
}
