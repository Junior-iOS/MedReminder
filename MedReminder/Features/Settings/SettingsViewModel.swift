//
//  SettingsViewModel.swift
//  MedReminder
//
//  Created by NJ Development on 14/12/26.
//

import Core
import Foundation

@MainActor
@Observable
final class SettingsViewModel {
    // MARK: - Properties

    private(set) var notificationStatus: NotificationAuthorizationStatus = .notDetermined
    private(set) var biometry: BiometryKind = .none
    private(set) var canUseAppLock = false
    private(set) var isAppLockEnabled: Bool
    var errorMessage: String?

    private let biometrics: any BiometricAuthenticating
    private let reminders: any DoseReminderScheduling
    private let analytics: any AnalyticsTracking
    private let defaults: UserDefaults

    // MARK: - Init

    init(dependencies: FeatureDependencies, defaults: UserDefaults = .standard) {
        biometrics = dependencies.biometrics
        reminders = dependencies.reminders
        analytics = dependencies.analytics
        self.defaults = defaults
        isAppLockEnabled = defaults.bool(forKey: UserDefaultsKey.isAppLockEnabled)
    }

    // MARK: - Loading

    func load() async {
        await refreshStatus()
    }

    /// Permissions can change in the Settings app while this screen is open.
    func refreshStatus() async {
        notificationStatus = await reminders.authorizationStatus()
        biometry = await biometrics.availableBiometry()
        canUseAppLock = await biometrics.canAuthenticate()
    }

    // MARK: - App lock

    /// Asks for the owner's authentication both to turn the lock on and off.
    func setAppLock(_ enabled: Bool) async {
        guard enabled != isAppLockEnabled else { return }

        do {
            try await biometrics.authenticate(reason: Localizable.string("lockToggleReason"))
        } catch {
            if error != .cancelled { errorMessage = error.localizedDescription }
            return
        }

        defaults.set(enabled, forKey: UserDefaultsKey.isAppLockEnabled)
        isAppLockEnabled = enabled
        analytics.track(.appLockToggled(enabled: enabled))
    }

    // MARK: - Notifications

    func enableNotifications() async {
        _ = await reminders.requestAuthorization()
        defaults.set(true, forKey: UserDefaultsKey.hasRequestedNotificationPermission)
        await reminders.refresh()
        await refreshStatus()
    }
}
