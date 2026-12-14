//
//  AnalyticsEvent.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

import Foundation

/// Screen dimension for `screenViewed`.
public enum AnalyticsScreen: String, Sendable, CaseIterable {
    case today
    case medications
    case settings
}

/// Closed set of parameter values: `[String: Any]` isn't `Sendable` and would
/// allow types the SDK silently drops.
public enum AnalyticsValue: Sendable, Equatable {
    case string(String)
    case bool(Bool)
}

/// Closed catalog of events.
///
/// The list of cases is the list of what the privacy label declares. No case
/// carries medication names or any health data.
public enum AnalyticsEvent: Sendable, Equatable {
    case screenViewed(AnalyticsScreen)
    case notificationPermission(granted: Bool)
    case onboardingCompleted
    case medicationSaved(isNew: Bool)
    case medicationDeleted
    case doseLogged(DoseStatus)
    case appLockToggled(enabled: Bool)

    public var name: String {
        switch self {
        case .screenViewed:
            "screen_viewed"
        case .notificationPermission:
            "notification_permission"
        case .onboardingCompleted:
            "onboarding_completed"
        case .medicationSaved:
            "medication_saved"
        case .medicationDeleted:
            "medication_deleted"
        case .doseLogged:
            "dose_logged"
        case .appLockToggled:
            "app_lock_toggled"
        }
    }

    public var parameters: [String: AnalyticsValue] {
        switch self {
        case let .screenViewed(screen):
            ["screen": .string(screen.rawValue)]
        case let .notificationPermission(granted):
            ["granted": .bool(granted)]
        case .onboardingCompleted, .medicationDeleted:
            [:]
        case let .medicationSaved(isNew):
            ["is_new": .bool(isNew)]
        case let .doseLogged(status):
            ["status": .string(status.rawValue)]
        case let .appLockToggled(enabled):
            ["enabled": .bool(enabled)]
        }
    }
}
