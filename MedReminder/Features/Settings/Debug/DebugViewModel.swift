//
//  DebugViewModel.swift
//  MedReminder
//
//  Created by NJ Development on 14/12/26.
//

#if DEBUG
    import Core
    import Foundation

    @MainActor
    @Observable
    final class DebugViewModel {
        // MARK: - Properties

        private(set) var events: [RecordedAnalyticsEvent] = []
        private(set) var message: String?

        private let medications: any MedicationRepository
        private let reminders: any DoseReminderScheduling
        private let recorder: AnalyticsRecorder
        private let defaults: UserDefaults

        // MARK: - Init

        init(
            dependencies: FeatureDependencies,
            recorder: AnalyticsRecorder = .shared,
            defaults: UserDefaults = .standard
        ) {
            medications = dependencies.medications
            reminders = dependencies.reminders
            self.recorder = recorder
            self.defaults = defaults
        }

        // MARK: - Actions

        func loadEvents() {
            events = recorder.events.reversed()
        }

        func clearEvents() {
            recorder.clear()
            loadEvents()
        }

        /// Saves copies of the mocks with new ids, so it can run more than once.
        func addSampleMedications() async {
            do {
                for mock in Medication.mocks {
                    try await medications.save(Medication(
                        name: mock.name,
                        dosage: mock.dosage,
                        notes: mock.notes,
                        schedule: mock.schedule,
                        startDate: mock.startDate,
                        endDate: mock.endDate,
                        isActive: mock.isActive
                    ))
                }
                await reminders.refresh()
                message = Localizable.string("debugSamplesAdded")
            } catch {
                message = error.localizedDescription
            }
        }

        func rescheduleReminders() async {
            await reminders.refresh()
            message = Localizable.string("debugRemindersReconciled")
        }

        /// The root view observes this key and shows the onboarding again.
        /// Validates Crashlytics end to end; it records only without the debugger.
        func crash() {
            fatalError("Crashlytics test crash")
        }

        func resetOnboarding() {
            defaults.set(false, forKey: UserDefaultsKey.hasSeenOnboarding)
            defaults.set(false, forKey: UserDefaultsKey.hasRequestedNotificationPermission)
        }
    }
#endif
