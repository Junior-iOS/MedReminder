//
//  OnboardingViewModel.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import Foundation

@MainActor
@Observable
final class OnboardingViewModel {
    // MARK: - Properties

    private(set) var isRequesting = false

    private let reminders: any DoseReminderScheduling
    private let analytics: any AnalyticsTracking
    private let defaults: UserDefaults

    // MARK: - Init

    init(
        reminders: any DoseReminderScheduling,
        analytics: any AnalyticsTracking,
        defaults: UserDefaults = .standard
    ) {
        self.reminders = reminders
        self.analytics = analytics
        self.defaults = defaults
    }

    // MARK: - Actions

    func enableReminders() async {
        isRequesting = true
        _ = await reminders.requestAuthorization()
        defaults.set(true, forKey: UserDefaultsKey.hasRequestedNotificationPermission)
        isRequesting = false
        finish()
    }

    /// Leaves the permission for the first saved medication.
    func skip() {
        finish()
    }

    // MARK: - Helpers

    private func finish() {
        analytics.track(.onboardingCompleted)
        // `AppStartingView` observes this key and swaps to the tabs.
        defaults.set(true, forKey: UserDefaultsKey.hasSeenOnboarding)
    }
}
