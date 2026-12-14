//
//  BiometricAuthenticating.swift
//  Core
//
//  Created by NJ Development on 14/12/26.
//

import Foundation

public enum BiometryKind: Sendable {
    case none
    case faceID
    case touchID
    case opticID
}

public enum BiometricError: LocalizedError, Equatable {
    case unavailable
    case cancelled
    case failed

    public var errorDescription: String? {
        switch self {
        case .unavailable: Localizable.string("biometricUnavailable")
        case .cancelled: Localizable.string("biometricCancelled")
        case .failed: Localizable.string("biometricFailed")
        }
    }
}

/// Face ID / Touch ID with the passcode as fallback, behind a protocol so
/// ViewModels never import LocalAuthentication.
public protocol BiometricAuthenticating: Sendable {
    func availableBiometry() async -> BiometryKind
    /// `true` when the device can authenticate the owner at all (biometry or passcode).
    func canAuthenticate() async -> Bool
    func authenticate(reason: String) async throws(BiometricError)
}
