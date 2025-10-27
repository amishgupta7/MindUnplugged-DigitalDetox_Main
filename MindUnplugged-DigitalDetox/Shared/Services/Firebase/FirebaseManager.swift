//
//  FirebaseManager.swift
//  MindUnplugged-DigitalDetox

import Foundation
import FirebaseAuth
import FirebaseFirestore
import FirebaseCore   

final class FirebaseManager {
    static let shared = FirebaseManager()
    private init() {}

    var auth: Auth { Auth.auth() }
    var db: Firestore { Firestore.firestore() }

    private var authListener: AuthStateDidChangeListenerHandle?

    func warmUp(completion: @escaping (Bool) -> Void) {
        // Ensure Firebase is configured
        guard FirebaseApp.app() != nil else {
            completion(false)
            return
        }

        DispatchQueue.global().asyncAfter(deadline: .now() + 0.25) {
            // Touch Firestore instance (no network/write)
            _ = self.db.app.name   // <-- remove ?.
            completion(true)
        }
    }

    func observeAuthState(_ handler: @escaping (User?) -> Void) {
        authListener = auth.addStateDidChangeListener { _, user in
            handler(user)
        }
    }

    deinit {
        if let handle = authListener {
            auth.removeStateDidChangeListener(handle)
        }
    }
}
