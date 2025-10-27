//
//  AuthView.swift
//  MindUnplugged-DigitalDetox


import SwiftUI
import FirebaseAuth

struct AuthView: View {
    @EnvironmentObject var app: AppState
    @StateObject private var vm = AuthViewModel()

    var body: some View {
        VStack(spacing: 20) {
            // Branding
            VStack(spacing: 8) {
                Image(systemName: "leaf.circle.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 72, height: 72)
                    .foregroundStyle(.teal)
                Text("MindUnplugged")
                    .font(.title).bold()
                Text("Log in or continue as guest")
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 24)

            // Mode picker
            Picker("Mode", selection: $vm.mode) {
                Text("Log in").tag(AuthViewModel.Mode.login)
                Text("Sign up").tag(AuthViewModel.Mode.signup)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            // Forms
            Group {
                TextField("Email", text: $vm.email)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.emailAddress)
                    .autocorrectionDisabled(true)
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemBackground)))

                SecureField("Password", text: $vm.password)
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemBackground)))

                if vm.mode == .signup {
                    SecureField("Confirm Password", text: $vm.confirmPassword)
                        .padding()
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemBackground)))
                }
            }
            .padding(.horizontal)

            if let error = vm.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }

            // Primary actions
            VStack(spacing: 12) {
                if vm.mode == .login {
                    Button {
                        Task { await vm.logIn(); routeIfSignedIn() }
                    } label: {
                        label("Log in", vm.isLoading)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(vm.isLoading)

                    Button("Forgot password?") {
                        Task { await vm.sendPasswordReset() }
                    }
                    .font(.footnote)
                } else {
                    Button {
                        Task { await vm.signUp(); routeIfSignedIn() }
                    } label: {
                        label("Create account", vm.isLoading)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(vm.isLoading)
                }

                // Continue as Guest
                Button {
                    Task { await vm.continueAsGuest(); routeIfSignedIn() }
                } label: {
                    HStack {
                        Image(systemName: "person.crop.circle.badge.questionmark")
                        Text("Continue as Guest")
                    }
                }
                .buttonStyle(.bordered)
                .disabled(vm.isLoading)
            }
            .padding(.horizontal)

            Spacer()
        }
        .animation(.default, value: vm.mode)
        .navigationBarBackButtonHidden(true)
    }

    @ViewBuilder
    private func label(_ text: String, _ loading: Bool) -> some View {
        HStack {
            if loading { ProgressView().padding(.trailing, 6) }
            Text(text)
        }
        .frame(maxWidth: .infinity)
    }

    private func routeIfSignedIn() {
        if FirebaseManager.shared.auth.currentUser != nil {
            app.route = .home
        }
    }
}
