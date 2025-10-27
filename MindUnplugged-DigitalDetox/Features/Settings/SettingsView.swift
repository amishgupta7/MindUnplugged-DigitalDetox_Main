//
//  SettingsView.swift
//  MindUnplugged-DigitalDetox

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var app: AppState
    @StateObject private var vm = SettingsViewModel()
    @State private var showShare = false

    var body: some View {
        List {
            // MARK: Account
            Section("Manage Account") {
                Button {
                    vm.signOut()
                    app.route = .auth
                } label: {
                    Label("Sign out", systemImage: "rectangle.portrait.and.arrow.right")
                }

                Button(role: .destructive) {
                    Task { await vm.deleteAccountAndData() }
                } label: {
                    Label("Delete account & data", systemImage: "trash")
                }
            }

            // MARK: Privacy
            Section("Privacy & Data") {
                Toggle(isOn: $vm.consentAnonymousAnalytics) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Allow anonymous analytics")
                        Text("Helps improve the app; no identifying data.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .onChange(of: vm.consentAnonymousAnalytics) { _, newVal in
                    Task { await vm.setConsent(newVal) }
                }

                Button {
                    vm.clearLocalData()
                } label: {
                    Label("Clear local data", systemImage: "eraser")
                }

                Button {
                    Task { await vm.exportAllData() }
                } label: {
                    if vm.isWorking && vm.exportURL == nil {
                        HStack { ProgressView(); Text("Preparing export…") }
                    } else {
                        Label("Export my data (JSON)", systemImage: "square.and.arrow.up")
                    }
                }
                .disabled(vm.isWorking && vm.exportURL == nil)

                if let url = vm.exportURL {
                    // Share once ready
                    ShareLink(item: url) {
                        Label("Share export", systemImage: "square.and.arrow.up.on.square")
                    }
                }
            }

            // MARK: Notifications (optional)
            Section("Notifications") {
                Button {
                    Task { await vm.requestNotificationPermission() }
                } label: {
                    Label("Enable reminders", systemImage: "bell.badge")
                }
                Text("You can schedule daily reminders for journaling or detox check-ins later.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            // MARK: About
            Section("About") {
                LabeledContent("App") { Text("MindUnplugged") }
                LabeledContent("Version") { Text(Bundle.main.appVersionString) }
                LabeledContent("Contact") { Text("support@mindunplugged.app") }
                Text("Disclaimer: This app offers general wellbeing tips and is not a medical device.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Settings")
        .overlay(alignedMessages)
    }

    @ViewBuilder
    private var alignedMessages: some View {
        VStack {
            if let ok = vm.successMessage {
                banner(text: ok, color: .green, symbol: "checkmark.circle.fill")
            }
            if let err = vm.errorMessage {
                banner(text: err, color: .orange, symbol: "exclamationmark.triangle.fill")
            }
            Spacer()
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

private extension Bundle {
    var appVersionString: String {
        let v = infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let b = infoDictionary?["CFBundleVersion"] as? String ?? "—"
        return "v\(v) (\(b))"
    }
}
