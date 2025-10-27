//
//  SettingsViewModel.swift
//  MindUnplugged-DigitalDetox

import Foundation
import FirebaseAuth
import FirebaseFirestore
import UserNotifications
import Combine

@MainActor
final class SettingsViewModel: ObservableObject {
    // UI state
    @Published var consentAnonymousAnalytics: Bool = UserDefaults.standard.bool(forKey: "trackingConsent")
    @Published var isWorking: Bool = false
    @Published var errorMessage: String?
    @Published var successMessage: String?
    @Published var exportURL: URL?

    // Services
    private let auth = FirebaseManager.shared.auth
    private let db   = FirebaseManager.shared.db

    // MARK: - Lifecycle
    init() {
        // hydrate from Firestore if available (best-effort)
        Task { await loadConsentFromCloud() }
    }

    // MARK: - Account
    func signOut() {
        do {
            try auth.signOut()
            success("Signed out.")
        } catch {
            fail(error)
        }
    }

    func deleteAccountAndData() async {
        guard let user = auth.currentUser else {
            errorMessage = "No signed-in user."
            return
        }
        isWorking = true; defer { isWorking = false }
        errorMessage = nil; successMessage = nil

        do {
            // 1) Delete Firestore user doc + known subcollections (best-effort)
            try await deleteAllUserData(uid: user.uid)

            // 2) Delete Auth user (may require recent login)
            try await user.delete()

            // 3) Local purge
            clearLocalData()

            success("Account and data deleted.")
        } catch {
            // Common case: requires recent login
            fail(error, fallback: "Deletion requires recent login. Please sign out, log in again, then retry.")
        }
    }

    // MARK: - Privacy / Consent
    func setConsent(_ allowed: Bool) async {
        consentAnonymousAnalytics = allowed
        UserDefaults.standard.set(allowed, forKey: "trackingConsent")
        await saveConsentToCloud()
        success(allowed ? "Anonymous analytics enabled." : "Anonymous analytics disabled.")
    }

    // MARK: - Local data
    func clearLocalData() {
        let ud = UserDefaults.standard
        ["trackingConsent",
         "didCompleteOnboarding",
         "challengeActive",
         "challengeDaysTotal",
         "challengeDayIndex"
        ].forEach { ud.removeObject(forKey: $0) }
        ud.synchronize()
        success("Local data cleared.")
    }

    // MARK: - Export
    func exportAllData() async {
        isWorking = true; errorMessage = nil; successMessage = nil; exportURL = nil
        defer { isWorking = false }

        // Determine a uid without using `await` inside `??`
        var uid: String?
        if let current = auth.currentUser?.uid {
            uid = current
        } else {
            do {
                let result = try await auth.signInAnonymously()
                uid = result.user.uid
            } catch {
                errorMessage = "Could not determine user."
                return
            }
        }

        guard let uid else {
            errorMessage = "Could not determine user."
            return
        }

        do {
            let url = try await DataExportService.exportAll(for: uid, db: db)
            exportURL = url
            success("Export ready.")
        } catch {
            fail(error)
        }
    }


    // MARK: - Notifications (optional quick helpers)
    func requestNotificationPermission() async {
        do {
            let granted = try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
            success(granted ? "Notifications enabled." : "Notifications not granted.")
        } catch {
            fail(error)
        }
    }

    // MARK: - Helpers
    private func loadConsentFromCloud() async {
        guard let uid = auth.currentUser?.uid else { return }
        do {
            let snap = try await db.collection("users").document(uid).getDocument()
            if let val = snap.data()?["trackingConsent"] as? Bool {
                consentAnonymousAnalytics = val
                UserDefaults.standard.set(val, forKey: "trackingConsent")
            }
        } catch { /* best-effort */ }
    }

    private func saveConsentToCloud() async {
        guard let uid = auth.currentUser?.uid else { return }
        do {
            try await db.collection("users").document(uid)
                .setData(["trackingConsent": consentAnonymousAnalytics,
                          "updatedAt": FieldValue.serverTimestamp()], merge: true)
        } catch { /* non-fatal */ }
    }

    private func deleteAllUserData(uid: String) async throws {
        let userDoc = db.collection("users").document(uid)

        // delete subcollections we created
        try await deleteCollection(userDoc.collection("surveys"))
        try await deleteCollection(userDoc.collection("journal"))
        try await deleteCollection(userDoc.collection("predictions"))
        try await deleteCollection(userDoc.collection("chats"))
        try await userDoc.collection("challenges").document("current").delete()

        // finally delete the root user doc (best-effort)
        try await userDoc.delete()
    }

    private func deleteCollection(_ ref: CollectionReference, batchSize: Int = 100) async throws {
        while true {
            let snapshot = try await ref.limit(to: batchSize).getDocuments()
            if snapshot.documents.isEmpty { break }
            let batch = db.batch()
            for d in snapshot.documents { batch.deleteDocument(d.reference) }
            try await batch.commit()
        }
    }

    private func success(_ msg: String) {
        successMessage = msg
        Task { try? await Task.sleep(nanoseconds: 2_000_000_000); if self.successMessage == msg { self.successMessage = nil } }
    }

    private func fail(_ error: Error, fallback: String? = nil) {
        errorMessage = fallback ?? (error as NSError).localizedDescription
        Task { try? await Task.sleep(nanoseconds: 3_000_000_000); if self.errorMessage == (fallback ?? (error as NSError).localizedDescription) { self.errorMessage = nil } }
    }
}
