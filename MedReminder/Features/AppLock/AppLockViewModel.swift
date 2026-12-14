//
//  AppLockViewModel.swift
//  MedReminder
//
//  Created by NJ Development on 14/12/26.
//

import Core
import Foundation

@MainActor
@Observable
final class AppLockViewModel {
    // MARK: - Properties

    private(set) var isLocked: Bool
    private(set) var isAuthenticating = false

    private let biometrics: any BiometricAuthenticating
    private let defaults: UserDefaults

    private var isEnabled: Bool {
        defaults.bool(forKey: UserDefaultsKey.isAppLockEnabled)
    }

    // MARK: - Init

    init(biometrics: any BiometricAuthenticating, defaults: UserDefaults = .standard) {
        self.biometrics = biometrics
        self.defaults = defaults
        isLocked = defaults.bool(forKey: UserDefaultsKey.isAppLockEnabled)
    }

    // MARK: - Actions

    /// Called when the app goes to background; a no-op while the lock is off.
    func lock() {
        if isEnabled { isLocked = true }
    }

    func unlock() async {
        guard isLocked, !isAuthenticating else { return }
        isAuthenticating = true
        defer { isAuthenticating = false }

        do {
            try await biometrics.authenticate(reason: Localizable.string("lockReason"))
            isLocked = false
        } catch {
            // Stays locked; the button lets the person try again.
            Log.security.info("Unlock not completed: \(error.localizedDescription, privacy: .public)")
        }
    }
}
