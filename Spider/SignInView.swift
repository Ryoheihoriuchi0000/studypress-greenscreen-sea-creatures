import AuthenticationServices
import SwiftUI

struct SignInView: View {
    @EnvironmentObject private var auth: AuthService
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var email = ""
    @State private var password = ""
    @State private var isSignUp = false
    @State private var busy = false

    private var canSubmit: Bool { !busy && !email.isEmpty && password.count >= 6 }

    private var syncSymbol: String {
        if #available(iOS 18, *) { return "arrow.trianglehead.2.clockwise.rotate.90.icloud" }
        return "arrow.triangle.2.circlepath.icloud"
    }

    var body: some View {
        Form {
            Section {
                TextField("Email", text: $email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                SecureField("Password", text: $password)
                    .textContentType(isSignUp ? .newPassword : .password)
            } footer: {
                if isSignUp { Text("Use a password with at least 6 characters.") }
            }
            Section {
                Button {
                    Task {
                        busy = true
                        if isSignUp { await auth.signUp(email: email, password: password) }
                        else { await auth.signIn(email: email, password: password) }
                        busy = false
                        if auth.isSignedIn { dismiss() }
                    }
                } label: {
                    HStack {
                        Spacer()
                        if busy { ProgressView() } else { Text(isSignUp ? "Create Account" : "Log In").bold() }
                        Spacer()
                    }
                }
                .disabled(!canSubmit)
                .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
                Button(isSignUp ? "Already have an account? Log In" : "Create an Account") {
                    isSignUp.toggle()
                    auth.errorMessage = nil
                }
                .frame(maxWidth: .infinity)
                .foregroundStyle(.secondary)
            }
            Section {

                VStack(spacing: 12) {
                    SignInWithAppleButton(.continue) { request in
                        auth.configureAppleRequest(request)
                    } onCompletion: { result in
                        Task {
                            await auth.handleAppleCompletion(result)
                            if auth.isSignedIn { dismiss() }
                        }
                    }
                    .signInWithAppleButtonStyle(scheme == .dark ? .white : .black)

                    .id(scheme)
                    .frame(height: 50)

                    .clipShape(GoogleSignInButton.shape)
                    GoogleSignInButton {
                        Task {
                            await auth.signInWithGoogle()
                            if auth.isSignedIn { dismiss() }
                        }
                    }
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            } footer: {
                if let err = auth.errorMessage {
                    Text(err).foregroundStyle(WheelPainter.red)
                } else {
                    Text("Log in from Sync in Settings to sync events and tags across your devices.")
                }
            }

            Section {
                HStack(alignment: .top, spacing: 12) {
                    deviceSample("iPhone")
                    deviceSample("iPad")
                }

                .overlay(alignment: .top) {
                    Image(systemName: syncSymbol)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(WheelPainter.red)
                        .frame(height: 130 + 12 * 2)
                        .accessibilityHidden(true)
                }
                .padding(.vertical, 8)
            }
        }
        .navigationTitle(isSignUp ? "Create Account" : "Log In")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { auth.errorMessage = nil }
    }

    private func deviceSample(_ name: String) -> some View {
        let now = Date()
        let spec = WheelSpec.build(scale: .month, anchor: now, events: AllDayOnlyHelpView.sampleEvents(now: now).filter(\.allDay), now: now)
        return VStack(spacing: 6) {
            SampleWheelCard(text: nil, spec: spec, side: 130)
            Label { Text(verbatim: name) } icon: { Image(systemName: name == "iPad" ? "ipad" : "iphone") }
                .font(.subheadline)
        }
        .frame(maxWidth: .infinity)
    }
}

struct GoogleSignInButton: View {
    @Environment(\.colorScheme) private var scheme
    let action: () -> Void

    var body: some View {
        let dark = scheme == .dark
        let background = dark ? Color(red: 0x13 / 255, green: 0x13 / 255, blue: 0x14 / 255) : .white
        let line = dark ? Color(red: 0x8E / 255, green: 0x91 / 255, blue: 0x8F / 255) : Color(red: 0x74 / 255, green: 0x77 / 255, blue: 0x75 / 255)
        let text = dark ? Color(red: 0xE3 / 255, green: 0xE3 / 255, blue: 0xE3 / 255) : Color(red: 0x1F / 255, green: 0x1F / 255, blue: 0x1F / 255)
        Button(action: action) {
            HStack(spacing: 8) {
                Image("google_g").resizable().frame(width: 20, height: 20).accessibilityHidden(true)
                Text("Continue with Google").font(.system(size: 19, weight: .medium)).lineLimit(1).minimumScaleFactor(0.7)
            }
            .foregroundStyle(text)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(background, in: Self.shape)

            .overlay(Self.shape.stroke(line, lineWidth: 2))
            .clipShape(Self.shape)
            .contentShape(Self.shape)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("google.signin")
    }

    static var shape: AnyShape {
        if #available(iOS 26, *) { return AnyShape(Capsule()) }
        return AnyShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}

struct ReauthView: View {
    @EnvironmentObject private var auth: AuthService
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    let done: (Bool) -> Void
    @State private var password = ""
    @State private var busy = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if auth.signedInWithPassword {
                        if let mail = auth.email { LabeledContent("Email", value: mail) }
                        SecureField("Password", text: $password)
                            .textContentType(.password)
                        Button {
                            Task {
                                busy = true
                                let ok = await auth.reauthenticateWithEmail(password: password)
                                busy = false
                                if ok { dismiss(); done(true) }
                            }
                        } label: {
                            HStack { Spacer(); if busy { ProgressView() } else { Text("Confirm and Delete") }; Spacer() }
                        }
                        .disabled(busy || password.isEmpty)
                    } else if auth.signedInWithGoogle && !auth.signedInWithApple {
                        GoogleSignInButton {
                            Task {
                                if await auth.reauthenticateGoogle() { dismiss(); done(true) }
                            }
                        }
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                    } else {
                        SignInWithAppleButton(.continue) { request in
                            auth.configureAppleRequest(request)
                        } onCompletion: { result in
                            Task {
                                if await auth.reauthenticateApple(result) { dismiss(); done(true) }
                            }
                        }
                        .signInWithAppleButtonStyle(scheme == .dark ? .white : .black)

                        .id(scheme)
                        .frame(height: 50)
                        .clipShape(GoogleSignInButton.shape)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                    }
                } header: {
                    Text("Confirm it’s you before deleting the account.")
                } footer: {
                    if let err = auth.errorMessage { Text(err).foregroundStyle(WheelPainter.red) }
                }
            }
            .navigationTitle("Delete Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark") { dismiss(); done(false) }
                }
            }
        }
    }
}
