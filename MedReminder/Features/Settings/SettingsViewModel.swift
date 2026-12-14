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

    var name = ""
    private(set) var photoData: Data?
    private(set) var notificationStatus: NotificationAuthorizationStatus = .notDetermined
    private(set) var biometry: BiometryKind = .none
    private(set) var canUseAppLock = false
    private(set) var isAppLockEnabled: Bool
    var errorMessage: String?

    private var profile = Profile()
    private let profileRepository: any ProfileRepository
    private let biometrics: any BiometricAuthenticating
    private let reminders: any DoseReminderScheduling
    private let analytics: any AnalyticsTracking
    private let defaults: UserDefaults

    // MARK: - Init

    init(dependencies: FeatureDependencies, defaults: UserDefaults = .standard) {
        profileRepository = dependencies.profile
        biometrics = dependencies.biometrics
        reminders = dependencies.reminders
        analytics = dependencies.analytics
        self.defaults = defaults
        isAppLockEnabled = defaults.bool(forKey: UserDefaultsKey.isAppLockEnabled)
    }

    // MARK: - Loading

    func load() async {
        do {
            profile = try await profileRepository.fetch()
            name = profile.name
            photoData = profile.photoData
        } catch {
            errorMessage = error.localizedDescription
        }
        await refreshStatus()
    }

    /// Permissions can change in the Settings app while this screen is open.
    func refreshStatus() async {
        notificationStatus = await reminders.authorizationStatus()
        biometry = await biometrics.availableBiometry()
        canUseAppLock = await biometrics.canAuthenticate()
    }

    // MARK: - Profile

    func saveName() async {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed != profile.name else { return }
        var updated = profile
        updated.name = trimmed
        await save(updated)
    }

    func setPhoto(_ data: Data) async {
        guard let avatar = PhotoProcessor.avatarJPEG(from: data) else {
            errorMessage = Localizable.string("photoInvalid")
            return
        }
        var updated = profile
        updated.photoData = avatar
        await save(updated)
    }

    func removePhoto() async {
        var updated = profile
        updated.photoData = nil
        await save(updated)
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

    // MARK: - Helpers

    private func save(_ updated: Profile) async {
        do {
            try await profileRepository.save(updated)
            profile = updated
            name = updated.name
            photoData = updated.photoData
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
