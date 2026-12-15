import Foundation
import GoogleSignIn
import Observation
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

@MainActor @Observable
final class GoogleSession {
    enum State { case restoring, signedOut, signedIn }
    private(set) var state = State.restoring
    private(set) var accountEmail: String?
    private(set) var working = false
    private(set) var message: String?

    private var configured: Bool {
        guard let id = Bundle.main.object(forInfoDictionaryKey: "GIDClientID") as? String,
              let prefix = id.components(separatedBy: ".").first,
              !prefix.isEmpty, prefix.first?.isNumber == true else { return false }
        return id == prefix + ".apps.googleusercontent.com"
    }

    func restore() async {
        guard state == .restoring, !working else { return }
        guard configured, GIDSignIn.sharedInstance.hasPreviousSignIn() else {
            state = .signedOut
            return
        }
        await authenticate { try await GIDSignIn.sharedInstance.restorePreviousSignIn() }
    }

    func signIn() async {
        guard state == .signedOut, !working else { return }
        guard configured else {
            message = "Google sign-in needs a Blittz OAuth client ID in the app configuration."
            return
        }
        await authenticate {
            let presenter = try Self.presentingWindow()
            return try await GIDSignIn.sharedInstance.signIn(
                withPresenting: presenter,
                hint: nil,
                additionalScopes: GoogleFormsScript.requiredScopes + [IntakePhotoLink.driveReadScope]
            ).user
        }
    }

    #if canImport(UIKit)
    private typealias Presenter = UIViewController
    #else
    private typealias Presenter = NSWindow
    #endif

    private static func presentingWindow() throws -> Presenter {
        #if canImport(UIKit)
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive && $0.keyWindow != nil }
        guard var presenter = scene?.keyWindow?.rootViewController else { throw SignInError.noWindow }
        while let presented = presenter.presentedViewController { presenter = presented }
        #else
        guard let presenter = NSApp.keyWindow else { throw SignInError.noWindow }
        #endif
        return presenter
    }

    static func accessToken(for scopes: [String]) async throws -> String {
        guard var user = GIDSignIn.sharedInstance.currentUser else { throw SignInError.verification }
        let missing = scopes.filter { !(user.grantedScopes ?? []).contains($0) }
        if !missing.isEmpty {
            user = try await user.addScopes(missing, presenting: presentingWindow()).user
        }
        guard Set(scopes).isSubset(of: Set(user.grantedScopes ?? [])) else {
            throw SignInError.missingPermissions
        }
        return try await user.refreshTokensIfNeeded().accessToken.tokenString
    }

    private func authenticate(_ obtainUser: () async throws -> GIDGoogleUser) async {
        working = true
        message = nil
        defer { working = false }
        do {
            let user = try await obtainUser()
            // Ask Google for the verified identity associated with this access token.
            var request = URLRequest(url: URL(string: "https://openidconnect.googleapis.com/v1/userinfo")!)
            request.cachePolicy = .reloadIgnoringLocalCacheData
            request.setValue("Bearer " + user.accessToken.tokenString, forHTTPHeaderField: "Authorization")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw SignInError.verification }
            let identity = try JSONDecoder().decode(GoogleIdentity.self, from: data)
            guard identity.isEligible else {
                GIDSignIn.sharedInstance.signOut()
                throw SignInError.wrongAccount
            }
            // Older sessions need one sign-in to grant Drive access before portraits start loading.
            guard user.grantedScopes?.contains(IntakePhotoLink.driveReadScope) == true else {
                throw SignInError.missingPhotoPermission
            }
            accountEmail = identity.email
            state = .signedIn
        } catch {
            state = .signedOut
            let nsError = error as NSError
            if nsError.domain == kGIDSignInErrorDomain && nsError.code == GIDSignInError.canceled.rawValue { return }
            message = (error as? SignInError)?.errorDescription ?? "Couldn’t verify your Google account. Please try again."
        }
    }

    private enum SignInError: LocalizedError {
        case noWindow, verification, wrongAccount, missingPermissions, missingPhotoPermission
        var errorDescription: String? {
            switch self {
            case .missingPhotoPermission: "Sign in and allow read-only Google Drive access to load intake photos."
            case .missingPermissions: "Allow Google Forms and Sheets access to manage forms and their responses."
            case .noWindow: "Open Blittz and try signing in again."
            case .verification: "Google couldn’t verify your account. Please sign in again."
            case .wrongAccount: "Choose a Google account with a verified @wm.edu email address."
            }
        }
    }
}

struct GoogleIdentity: Decodable {
    let email: String?
    let emailVerified: Bool?
    enum CodingKeys: String, CodingKey {
        case email
        case emailVerified = "email_verified"
    }

    var isEligible: Bool {
        guard emailVerified == true, let email else { return false }
        let parts = email.split(separator: "@", omittingEmptySubsequences: false)
        return parts.count == 2 && !parts[0].isEmpty && parts[1].lowercased() == "wm.edu"
    }
}
