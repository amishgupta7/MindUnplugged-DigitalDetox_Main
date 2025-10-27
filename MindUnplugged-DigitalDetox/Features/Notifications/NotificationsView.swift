//
//  NotificationsView.swift
//  MindUnplugged-DigitalDetox

import SwiftUI

struct NotificationsView: View {
    @StateObject private var vm = NotificationsViewModel()

    var body: some View {
        List {
            Section("Permission") {
                HStack {
                    Label("Status", systemImage: "bell")
                    Spacer()
                    Text(vm.statusText).foregroundStyle(.secondary)
                }
                HStack(spacing: 12) {
                    Button("Request Permission") { Task { await vm.requestPermission() } }
                        .buttonStyle(.borderedProminent)
                    Button("Open Settings") { vm.openSystemSettings() }
                        .buttonStyle(.bordered)
                }
            }

            Section("Daily Journal Reminder") {
                Toggle("Enable", isOn: Binding(
                    get: { vm.journalEnabled },
                    set: { newVal in Task { await vm.toggleJournal(newVal) } }
                ))
                DatePicker("Time", selection: $vm.journalTime, displayedComponents: .hourAndMinute)
                    .onChange(of: vm.journalTime) { _, newVal in Task { await vm.updateJournalTime(newVal) } }
                    .disabled(!vm.journalEnabled)
            }

            Section("Digital Detox Check-in") {
                Toggle("Enable", isOn: Binding(
                    get: { vm.detoxEnabled },
                    set: { newVal in Task { await vm.toggleDetox(newVal) } }
                ))
                DatePicker("Time", selection: $vm.detoxTime, displayedComponents: .hourAndMinute)
                    .onChange(of: vm.detoxTime) { _, newVal in Task { await vm.updateDetoxTime(newVal) } }
                    .disabled(!vm.detoxEnabled)
            }

            Section {
                Text("Reminders repeat daily at the chosen times. You can change or disable them anytime.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Notifications")
        .overlay(banners, alignment: .top)
    }

    @ViewBuilder
    private var banners: some View {
        VStack(spacing: 6) {
            if let s = vm.successMessage {
                banner(text: s, color: .green, symbol: "checkmark.circle.fill")
            }
            if let e = vm.errorMessage {
                banner(text: e, color: .orange, symbol: "exclamationmark.triangle.fill")
            }
        }
        .padding(.top, 8)
        .animation(.easeInOut, value: vm.successMessage)
        .animation(.easeInOut, value: vm.errorMessage)
    }

    private func banner(text: String, color: Color, symbol: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
            Text(text)
        }
        .font(.subheadline)
        .foregroundStyle(color)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12).fill(.thinMaterial))
    }
}
