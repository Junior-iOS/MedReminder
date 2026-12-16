//
//  WidgetDependencies.swift
//  MedReminderWidgets
//
//  Created by NJ Development on 15/12/26.
//

import AppIntents
import Core
import Persistence
import SwiftData

/// Composition root of the widget extension.
///
/// One instance per process: WidgetKit builds widgets and providers through
/// `init()`, and `@AppDependency` only resolves inside intents and entity
/// queries, so the provider has no other way to receive its dependencies.
final class WidgetDependencies: Sendable {
    static let live = WidgetDependencies()

    let doseActions: any DoseActing
    let patients: any PatientRepository

    /// Same store and reminders as the app, so a dose taken here drops its
    /// notifications too.
    private init() {
        let container = Self.makeContainer()
        let medications = SwiftDataMedicationRepository(modelContainer: container)
        let patients = SwiftDataPatientRepository(modelContainer: container)
        let doseLogs = SwiftDataDoseLogRepository(modelContainer: container)
        let reminders = DoseReminderScheduler(
            medications: medications,
            patients: patients,
            doseLogs: doseLogs,
            center: UserNotificationCenterClient()
        )
        self.patients = patients
        doseActions = DoseActionService(
            medications: medications,
            patients: patients,
            doseLogs: doseLogs,
            reminders: reminders,
            widgets: WidgetCenterReloader()
        )
    }

    /// Hands the same instances to the intents and queries, through `@Dependency`.
    func registerForIntents() {
        let doseActions = doseActions
        let patients = patients
        AppDependencyManager.shared.add(dependency: doseActions)
        AppDependencyManager.shared.add(dependency: patients)
    }

    // MARK: - Helpers

    private static func makeContainer() -> ModelContainer {
        do {
            return try ModelContainerFactory.makeShared(migratingLegacyStore: false)
        } catch {
            Log.persistence.fault("Widget store unavailable, using an in-memory one")
        }

        do {
            return try ModelContainerFactory.make(inMemory: true)
        } catch {
            // Without even an in-memory store there is nothing the widget can show.
            fatalError("ModelContainer unavailable: \(error)")
        }
    }
}
