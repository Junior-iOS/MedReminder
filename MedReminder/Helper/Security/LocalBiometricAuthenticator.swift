//
//  LocalBiometricAuthenticator.swift
//  MedReminder
//
//  Created by NJ Development on 14/12/26.
//

import Core
import LocalAuthentication

/// Uses `.deviceOwnerAuthentication`, so the passcode works when biometry fails or is off.
struct LocalBiometricAuthenticator: BiometricAuthenticating {
    func availableBiometry() async -> BiometryKind {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch context.biometryType {
        case .faceID: return .faceID
        case .touchID: return .touchID
        case .opticID: return .opticID
        default: return .none
        }
    }

    func canAuthenticate() async -> Bool {
        LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil)
    }

    func authenticate(reason: String) async throws(BiometricError) {
        let context = LAContext()
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) else {
            throw .unavailable
        }

        do {
            try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
        } catch let error as LAError where [.userCancel, .appCancel, .systemCancel].contains(error.code) {
            throw .cancelled
        } catch {
            Log.security.error("Authentication failed: \(error.localizedDescription, privacy: .public)")
            throw .failed
        }
    }
}
