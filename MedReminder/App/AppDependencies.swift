//
//  AppDependencies.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import AppIntents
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
    /// The widgets and the Watch, redrawn together.
    let widgets: any WidgetReloading
    let watchSession: PhoneWatchSession
    /// What Siri and Shortcuts use, through `@Dependency`.
    let doseActions: any DoseActing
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
        let widgetCenter = WidgetCenterReloader()
        // The Watch's answers reload the widgets only: the session pushes to the Watch itself.
        watchSession = PhoneWatchSession(handler: WatchRequestHandler(doseActions: DoseActionService(
            medications: medicationRepository,
            patients: patientRepository,
            doseLogs: doseLogRepository,
            reminders: reminderScheduler,
            widgets: widgetCenter,
            analytics: analytics
        )))
        widgets = CompositeWidgetReloader([widgetCenter, watchSession])
        notificationDelegate = NotificationDelegate(scheduler: reminderScheduler, router: router, widgets: widgets)
        let doseActions: any DoseActing = DoseActionService(
            medications: medicationRepository,
            patients: patientRepository,
            doseLogs: doseLogRepository,
            reminders: reminderScheduler,
            widgets: widgets,
            analytics: analytics
        )
        self.doseActions = doseActions
        AppDependencyManager.shared.add(dependency: doseActions)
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

    /// Redraws the widgets. On leaving the app, so they show what changed in it.
    func reloadWidgets() async {
        await widgets.reloadAll()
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
            // Moves the store into the App Group once, so the widget and Siri see it.
            return try ModelContainerFactory.makeShared(migratingLegacyStore: true)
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
