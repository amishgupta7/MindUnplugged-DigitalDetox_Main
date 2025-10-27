//
//  NotificationsViewModel.swift
//  MindUnplugged-DigitalDetox

import Foundation
import UserNotifications
import Combine

@MainActor
final class NotificationsViewModel: ObservableObject {
    // persisted settings
    @Published var journalEnabled: Bool = UserDefaults.standard.bool(forKey: "notif.journal.enabled")
    @Published var detoxEnabled:   Bool = UserDefaults.standard.bool(forKey: "notif.detox.enabled")

    // times (Date only used for time-of-day)
    @Published var journalTime: Date = Date()
    @Published var detoxTime:   Date = Date()

    // state
    @Published var permissionGranted: Bool = false
    @Published var statusText: String = "—"
    @Published var isWorking: Bool = false
    @Published var successMessage: String?
    @Published var errorMessage: String?

    // MARK: - Lifecycle
    init() {
        // load times here (avoid 'Self' in stored property initializer)
        journalTime = NotificationsViewModel.loadTime(key: "notif.journal.time",
                                                      fallbackHour: AppNotification.journalDaily.defaultHour)
        detoxTime   = NotificationsViewModel.loadTime(key: "notif.detox.time",
                                                      fallbackHour: AppNotification.detoxDaily.defaultHour)

        Task { await refreshAuthStatus() }
        Task { await syncFromPending() } // best-effort
    }

    // MARK: - Permission
    func requestPermission() async {
        isWorking = true
        defer { isWorking = false }
        do {
            let ok = try await NotificationService.requestAuthorization()
            permissionGranted = ok
            statusText = ok ? "Allowed" : "Not allowed"
            if !ok { self.setError("Notifications not granted. You can enable them in Settings.") }
        } catch {
            self.setError("Failed to request permission.")
        }
    }

    func refreshAuthStatus() async {
        let st = await NotificationService.authStatus()
        permissionGranted = (st == .authorized || st == .provisional || st == .ephemeral)
        switch st {
        case .authorized:      statusText = "Allowed"
        case .provisional:     statusText = "Provisional"
        case .denied:          statusText = "Denied"
        case .notDetermined:   statusText = "Not determined"
        case .ephemeral:       statusText = "Ephemeral"
        @unknown default:      statusText = "Unknown"
        }
    }

    func openSystemSettings() {
        NotificationService.openSystemSettings()
    }

    // MARK: - Scheduling
    func toggleJournal(_ on: Bool) async {
        journalEnabled = on
        UserDefaults.standard.set(on, forKey: "notif.journal.enabled")
        if on { await schedule(.journalDaily, at: journalTime) }
        else  { NotificationService.cancel(id: .journalDaily) }
    }

    func toggleDetox(_ on: Bool) async {
        detoxEnabled = on
        UserDefaults.standard.set(on, forKey: "notif.detox.enabled")
        if on { await schedule(.detoxDaily, at: detoxTime) }
        else  { NotificationService.cancel(id: .detoxDaily) }
    }

    func updateJournalTime(_ date: Date) async {
        journalTime = date
        Self.saveTime(date, key: "notif.journal.time")
        if journalEnabled { await schedule(.journalDaily, at: date) }
    }

    func updateDetoxTime(_ date: Date) async {
        detoxTime = date
        Self.saveTime(date, key: "notif.detox.time")
        if detoxEnabled { await schedule(.detoxDaily, at: date) }
    }

    private func schedule(_ id: AppNotification, at date: Date) async {
        guard permissionGranted else {
            self.setError("Notifications are not allowed. Enable in Settings.")
            return
        }
        let comps = Calendar.current.dateComponents([.hour, .minute], from: date)
        let hour = comps.hour ?? id.defaultHour
        let minute = comps.minute ?? 0
        do {
            try await NotificationService.scheduleDaily(id: id, hour: hour, minute: minute)
            self.setSuccess("Scheduled: \(id == .journalDaily ? "Journal" : "Detox") at \(fmtTime(date)).")
        } catch {
            self.setError("Failed to schedule notification.")
        }
    }

    private func syncFromPending() async {
        let pending = await NotificationService.pending()
        let ids = Set(pending.map { $0.identifier })
        journalEnabled = ids.contains(AppNotification.journalDaily.rawValue)
        detoxEnabled   = ids.contains(AppNotification.detoxDaily.rawValue)
        UserDefaults.standard.set(journalEnabled, forKey: "notif.journal.enabled")
        UserDefaults.standard.set(detoxEnabled,   forKey: "notif.detox.enabled")
    }

    // MARK: - UI helpers (renamed to avoid clash with `catch error`)
    private func setSuccess(_ msg: String) {
        successMessage = msg
        Task { try? await Task.sleep(nanoseconds: 2_000_000_000); if self.successMessage == msg { self.successMessage = nil } }
    }
    private func setError(_ msg: String) {
        errorMessage = msg
        Task { try? await Task.sleep(nanoseconds: 3_000_000_000); if self.errorMessage == msg { self.errorMessage = nil } }
    }

    private func fmtTime(_ date: Date) -> String {
        let f = DateFormatter(); f.timeStyle = .short; return f.string(from: date)
    }

    // MARK: - Persisted time helpers
    private static func loadTime(key: String, fallbackHour: Int) -> Date {
        let ud = UserDefaults.standard
        if let raw = ud.object(forKey: key) as? TimeInterval { return Date(timeIntervalSince1970: raw) }
        var comps = DateComponents(); comps.hour = fallbackHour; comps.minute = 0
        return Calendar.current.date(from: comps) ?? Date()
    }
    private static func saveTime(_ date: Date, key: String) {
        UserDefaults.standard.set(date.timeIntervalSince1970, forKey: key)
    }
}
