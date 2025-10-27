//
//  MoodStatsView.swift
//  MindUnplugged-DigitalDetox
//
//  Created by Amish Gupta on 09/29/25.
//

import SwiftUI
import Charts

struct MoodStatsView: View {
    @StateObject private var vm = MoodStatsViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                header

                // Scope + Refresh
                HStack {
                    Picker("Scope", selection: $vm.scope) {
                        ForEach(StatsScope.allCases) { s in
                            Text(s.rawValue).tag(s)
                        }
                    }
                    .pickerStyle(.segmented)

                    Spacer()

                    Button {
                        Task { await vm.refresh() }
                    } label: { Image(systemName: "arrow.clockwise") }
                    .buttonStyle(.bordered)
                }
                .padding(.horizontal)

                if vm.isLoading { ProgressView().frame(maxWidth: .infinity) }

                if let err = vm.errorMessage {
                    Text(err)
                        .foregroundStyle(.red)
                        .font(.footnote)
                        .padding(.horizontal)
                }

                // Surveys chart
                GroupBox("Survey scores") {
                    if vm.surveySeries.isEmpty {
                        emptyHint("No survey data yet.")
                    } else {
                        Chart(vm.surveySeries) {
                            LineMark(
                                x: .value("Date", $0.date),
                                y: .value("Score", $0.score)
                            )
                            .foregroundStyle(by: .value("Kind", $0.kind))
                            .symbol(by: .value("Kind", $0.kind))
                        }
                        .chartYAxisLabel("Score")
                        .frame(height: 220)
                    }
                }

                // Predictions chart
                GroupBox("Predicted stress (0–100)") {
                    if vm.predictionSeries.isEmpty {
                        emptyHint("No predictions exported yet.")
                    } else {
                        Chart(vm.predictionSeries) {
                            AreaMark(
                                x: .value("Date", $0.date),
                                y: .value("Score", $0.score)
                            )
                            LineMark(
                                x: .value("Date", $0.date),
                                y: .value("Score", $0.score)
                            )
                        }
                        .chartYScale(domain: 0...100)
                        .frame(height: 200)
                    }
                }

                // Sentiment chart
                GroupBox("Journal sentiment (avg per day)") {
                    if vm.sentimentSeries.isEmpty {
                        emptyHint("No journal entries with sentiment yet.")
                    } else {
                        Chart(vm.sentimentSeries) {
                            BarMark(
                                x: .value("Date", $0.date),
                                y: .value("Avg Sentiment", $0.value)
                            )
                        }
                        .chartYScale(domain: -1...1)
                        .frame(height: 200)
                    }
                }

                // Challenge status
                GroupBox("Detox challenge") {
                    if vm.challenge.status == "none" || vm.challenge.daysTotal == 0 {
                        emptyHint("No active challenge.")
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            ProgressView(value: Double(vm.challenge.daysDone),
                                         total: Double(vm.challenge.daysTotal))
                            HStack {
                                Text("\(vm.challenge.daysDone) of \(vm.challenge.daysTotal) days done")
                                Spacer()
                                Text(vm.challenge.status.capitalized)
                                    .foregroundStyle(.secondary)
                            }
                            .font(.subheadline)
                        }
                    }
                }
            }
            .padding(.vertical)
        }
        .navigationTitle("Mood Stats")
        .onAppear { Task { await vm.refresh() } }
        .onChange(of: vm.scope) { _, _ in Task { await vm.refresh() } }
    }

    // MARK: small components

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("“Trends & insights from your journey.”")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("Progress Dashboard")
                .font(.title).bold()
        }
        .padding(.horizontal)
    }

    @ViewBuilder
    private func emptyHint(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "info.circle")
            Text(text)
        }
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 6)
    }
}
