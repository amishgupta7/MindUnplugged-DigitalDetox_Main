//
//  DetoxChallengeView.swift
//  MindUnplugged-DigitalDetox



import SwiftUI

struct DetoxChallengeView: View {
    @StateObject private var vm = DetoxChallengeViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {


                VStack(spacing: 8) {
                    Image(systemName: "leaf.circle.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 64, height: 64)
                        .foregroundStyle(.teal)
                        .padding(.top, 6)

                    Text("Digital Detox Challenge")
                        .font(.title).bold()
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 10)


                VStack(alignment: .leading, spacing: 16) {
                    if vm.isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    }

                    if let c = vm.challenge {
                        challengeCard(c)
                        actionsForActive(c)
                    } else {
                        emptyState
                    }

                    if let ok = vm.successMessage {
                        banner(text: ok, systemImage: "checkmark.circle.fill", color: .green)
                    }
                    if let err = vm.errorMessage {
                        banner(text: err, systemImage: "exclamationmark.triangle.fill", color: .orange)
                    }
                }
            }
            .padding()
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { Task { await vm.load() } }
    }


    @ViewBuilder
    private func challengeCard(_ c: DetoxChallenge) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(c.status == .completed ? "Challenge completed 🎉" :
                     c.status == .ended ? "Challenge ended" :
                     "Challenge in progress")
                    .font(.headline)
                Spacer()
                Text("Start: \(c.startDate.formatted(date: .abbreviated, time: .omitted))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            ProgressView(value: vm.progress)

            HStack {
                Text(vm.dayLabel)
                Spacer()
                Text("\(c.daysCompleted) done")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .font(.subheadline)

            HStack(spacing: 6) {
                ForEach(0..<c.daysTotal, id: \.self) { idx in
                    let done = idx < c.daysCompleted
                    Circle()
                        .fill(done ? Color.teal : Color.gray.opacity(0.25))
                        .frame(width: 10, height: 10)
                }
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemBackground)))
    }

    @ViewBuilder
    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("No active challenge")
                .font(.headline)
            Text("Pick a length to get started. Check in once per day to build momentum.")
                .foregroundStyle(.secondary)

            HStack(spacing: 12) {
                Button("Start 7-day") {
                    Task { await vm.start(days: 7) }
                }
                .buttonStyle(.bordered)

                Button("Start 14-day") {
                    Task { await vm.start(days: 14) }
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemBackground)))
    }

    @ViewBuilder
    private func actionsForActive(_ c: DetoxChallenge) -> some View {
        VStack(spacing: 12) {
            if c.status == .active {
                Button {
                    Task { await vm.dailyCheckIn() }
                } label: {
                    HStack {
                        Image(systemName: "checkmark.seal.fill")
                        Text(vm.hasCheckedInToday ? "Checked in today" : "Daily check-in")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(vm.hasCheckedInToday)

                Button(role: .destructive) {
                    Task { await vm.endChallenge() }
                } label: {
                    Label("End challenge", systemImage: "xmark.circle")
                }
                .buttonStyle(.bordered)
            } else {
                HStack(spacing: 12) {
                    Button("Start 7-day") {
                        Task { await vm.start(days: 7) }
                    }
                    .buttonStyle(.bordered)

                    Button("Start 14-day") {
                        Task { await vm.start(days: 14) }
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
    }

    private func banner(text: String, systemImage: String, color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
            Text(text)
        }
        .font(.subheadline)
        .foregroundStyle(color)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
