//
//  AuthViewModel.swift
//  MindUnplugged-DigitalDetox


import Foundation
import Combine
import FirebaseAuth
import FirebaseFirestore

@MainActor
final class AuthViewModel: ObservableObject {
    @Published var mode: Mode = .login
    @Published var email: String = ""
    @Published var password: String = ""
    @Published var confirmPassword: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    enum Mode { case login, signup }

    private var db: Firestore { FirebaseManager.shared.db }
    private var auth: Auth { FirebaseManager.shared.auth }


    func continueAsGuest() async {
        resetError()
        isLoading = true
        do {
            let result = try await auth.signInAnonymously()
            try await upsertProfile(for: result.user)
        } catch {
            errorMessage = friendly(error)
        }
        isLoading = false
    }

    func signUp() async {
        resetError()
        guard validateSignup() else { return }
        isLoading = true
        do {
            let result = try await auth.createUser(withEmail: email.trimmed(), password: password)
            try await upsertProfile(for: result.user)
        } catch {
            errorMessage = friendly(error)
        }
        isLoading = false
    }

    func logIn() async {
        resetError()
        guard validateLogin() else { return }
        isLoading = true
        do {
            let result = try await auth.signIn(withEmail: email.trimmed(), password: password)
            try await upsertProfile(for: result.user)
        } catch {
            errorMessage = friendly(error)
        }
        isLoading = false
    }

    func sendPasswordReset() async {
        resetError()
        guard email.trimmed().isValidEmail else {
            errorMessage = "Please enter a valid email to reset your password."
            return
        }
        isLoading = true
        do {
            try await auth.sendPasswordReset(withEmail: email.trimmed())
        } catch {
            errorMessage = friendly(error)
        }
        isLoading = false
    }

    // MARK: - Profile

    private func upsertProfile(for user: User) async throws {
        let consent = UserDefaults.standard.bool(forKey: "trackingConsent")
        let doc = db.collection("users").document(user.uid)
        let data: [String: Any] = [
            "uid": user.uid,
            "email": user.email as Any,
            "isAnonymous": user.isAnonymous,
            "trackingConsent": consent,
            "createdAt": FieldValue.serverTimestamp(),
            "lastLoginAt": FieldValue.serverTimestamp()
        ]
        // Merge so repeat logins only refresh timestamps
        try await doc.setData(data, merge: true)
    }

    // MARK: - Validation & Helpers

    private func validateSignup() -> Bool {
        guard email.trimmed().isValidEmail else {
            errorMessage = "Enter a valid email address."
            return false
        }
        guard password.count >= 6 else {
            errorMessage = "Password must be at least 6 characters."
            return false
        }
        guard password == confirmPassword else {
            errorMessage = "Passwords do not match."
            return false
        }
        return true
    }

    private func validateLogin() -> Bool {
        guard email.trimmed().isValidEmail else {
            errorMessage = "Enter a valid email address."
            return false
        }
        guard !password.isEmpty else {
            errorMessage = "Enter your password."
            return false
        }
        return true
    }

    private func friendly(_ error: Error) -> String {
        let ns = error as NSError

        // Try to map to a Firebase auth error code; if it fails, fall back to the system message
        guard let code = AuthErrorCode(_bridgedNSError: ns)?.code else {
            return ns.localizedDescription
        }

        switch code {
        case .emailAlreadyInUse:   return "This email is already in use."
        case .invalidEmail:        return "That email address looks invalid."
        case .wrongPassword:       return "Incorrect password."
        case .userNotFound:        return "No account found with that email."
        case .weakPassword:        return "Password is too weak."
        case .networkError:        return "Network error — please try again."
        default:
            return ns.localizedDescription
        }
    }




    private func resetError() { errorMessage = nil }
}

// MARK: - Utilities

fileprivate extension String {
    func trimmed() -> String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var isValidEmail: Bool {
        // lightweight email check
        range(of: #"^\S+@\S+\.\S+$"#, options: .regularExpression) != nil
    }
}
