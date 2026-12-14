//
//  FeatureDependencies.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core

/// What the feature screens need, handed down to build their ViewModels.
struct FeatureDependencies: Sendable {
    let medications: any MedicationRepository
    let doseLogs: any DoseLogRepository
    let reminders: any DoseReminderScheduling
    let analytics: any AnalyticsTracking
    let profile: any ProfileRepository
    let biometrics: any BiometricAuthenticating
}

extension DoseReminderScheduling {
    /// Reschedules after a change; a failure only delays reminders until the next refresh.
    func refresh() async {
        do {
            try await reconcile()
        } catch {
            Log.notifications.error("Reconcile failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}

#if DEBUG
    extension FeatureDependencies {
        static var mock: FeatureDependencies {
            FeatureDependencies(
                medications: MedicationRepositoryMock(),
                doseLogs: DoseLogRepositoryMock(),
                reminders: DoseReminderSchedulerMock(),
                analytics: NoOpAnalyticsService(),
                profile: ProfileRepositoryMock(),
                biometrics: BiometricAuthenticatorMock()
            )
        }
    }
#endif
