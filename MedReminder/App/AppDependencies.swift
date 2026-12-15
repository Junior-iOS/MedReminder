//
//  AppDependencies.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import FirebaseServices
import Foundation
import Persistence
import SwiftData

/// Composition root: builds the live implementations once, at launch.
@MainActor
final class AppDependencies {
    let modelContainer: ModelContainer
    let medicationRepository: any MedicationRepository
    let patientRepository: any PatientRepository
    let doseLogRepository: any DoseLogRepository
    let notificationClient: UserNotificationCenterClient
    let reminderScheduler: any DoseReminderScheduling
    let notificationDelegate: NotificationDelegate
    let router = AppRouter()
    let analytics: any AnalyticsTracking = FirebaseAnalyticsService()
    let biometrics: any BiometricAuthenticating = LocalBiometricAuthenticator()

    init() {
        modelContainer = Self.makeContainer()
        medicationRepository = SwiftDataMedicationRepository(modelContainer: modelContainer)
        patientRepository = SwiftDataPatientRepository(modelContainer: modelContainer)
        doseLogRepository = SwiftDataDoseLogRepository(modelContainer: modelContainer)
        notificationClient = UserNotificationCenterClient()
        reminderScheduler = DoseReminderScheduler(
            medications: medicationRepository,
            patients: patientRepository,
            doseLogs: doseLogRepository,
            center: notificationClient,
            analytics: analytics
        )
        notificationDelegate = NotificationDelegate(scheduler: reminderScheduler, router: router)
    }

    var features: FeatureDependencies {
        FeatureDependencies(
            medications: medicationRepository,
            patients: patientRepository,
            doseLogs: doseLogRepository,
            reminders: reminderScheduler,
            analytics: analytics,
            biometrics: biometrics
        )
    }

    /// Reschedules reminders; failures are logged and retried on the next call.
    func refreshReminders() async {
        do {
            try await reminderScheduler.reconcile()
        } catch {
            Log.notifications.error("Refresh reminders failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    // MARK: - Helpers

    private static func makeContainer() -> ModelContainer {
        do {
            return try ModelContainerFactory.make()
        } catch {
            // Keeps the app usable for this session instead of crashing on launch.
            Log.persistence.fault("Disk store unavailable, using an in-memory one")
        }

        do {
            return try ModelContainerFactory.make(inMemory: true)
        } catch {
            // Without even an in-memory store there is nothing the app can do.
            fatalError("ModelContainer unavailable: \(error)")
        }
    }
}
