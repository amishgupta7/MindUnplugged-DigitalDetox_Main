//
//  NotificationService.swift
//  MindUnplugged-DigitalDetox

import Foundation
import UserNotifications
import UIKit

enum AppNotification: String, CaseIterable {
    case journalDaily = "journal.daily"
    case detoxDaily   = "detox.daily"

    var defaultHour: Int {
        switch self {
        case .journalDaily: return 20  // 8pm
        case .detoxDaily:   return 10  // 10am
        }
    }

    var defaultMinute: Int { 0 }

    var title: String {
        switch self {
        case .journalDaily: return "Time for your journal entry"
        case .detoxDaily:   return "Digital detox check-in"
        }
    }

    var body: String {
        switch self {
        case .journalDaily: return "Take two minutes to reflect on today. How do you feel?"
        case .detoxDaily:   return "Mark today’s check-in and keep the streak going!"
        }
    }
}

enum NotificationService {

    static func requestAuthorization() async throws -> Bool {
        try await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge])
    }

    static func authStatus() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    static func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    static func scheduleDaily(id: AppNotification, hour: Int, minute: Int) async throws {
        // Cancel existing with same identifier
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id.rawValue])

        let content = UNMutableNotificationContent()
        content.title = id.title
        content.body  = id.body
        content.sound = .default

        var date = DateComponents()
        date.hour = hour
        date.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
        let request = UNNotificationRequest(identifier: id.rawValue, content: content, trigger: trigger)
        try await UNUserNotificationCenter.current().add(request)
    }

    static func cancel(id: AppNotification) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id.rawValue])
    }

    static func pending() async -> [UNNotificationRequest] {
        await UNUserNotificationCenter.current().pendingNotificationRequests()
    }
}
