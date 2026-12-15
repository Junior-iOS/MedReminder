//
//  MedicationFormViewModel.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import Foundation

@MainActor
@Observable
final class MedicationFormViewModel {
    // MARK: - Properties

    var draft: MedicationDraft
    var errorMessage: String?
    private(set) var isSaving = false
    private(set) var patients: [Patient] = []

    private let original: Medication?
    private let medications: any MedicationRepository
    private let patientRepository: any PatientRepository
    private let reminders: any DoseReminderScheduling
    private let analytics: any AnalyticsTracking
    private let calendar: Calendar

    var isEditing: Bool {
        original != nil
    }

    // MARK: - Init

    init(medication: Medication?, dependencies: FeatureDependencies, calendar: Calendar = .current) {
        original = medication
        draft = medication.map { MedicationDraft(medication: $0, calendar: calendar) } ?? MedicationDraft()
        medications = dependencies.medications
        patientRepository = dependencies.patients
        reminders = dependencies.reminders
        analytics = dependencies.analytics
        self.calendar = calendar
    }

    // MARK: - Patients

    func loadPatients() async {
        do {
            patients = try await patientRepository.fetchAll()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// A patient created inline from the form becomes the selected one.
    func didCreate(_ patient: Patient) {
        patients.append(patient)
        patients.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        draft.patientID = patient.id
    }

    // MARK: - Times

    func time(at index: Int) -> Date {
        guard draft.times.indices.contains(index) else { return .now }
        return draft.times[index].date(calendar: calendar)
    }

    func setTime(_ date: Date, at index: Int) {
        guard draft.times.indices.contains(index) else { return }
        draft.times[index] = TimeOfDay(date: date, calendar: calendar)
    }

    /// Suggests four hours after the latest time, as a common spacing between doses.
    func addTime() {
        let latest = draft.times.max()?.hour ?? 4
        draft.times.append(TimeOfDay(hour: min(latest + 4, 23)))
    }

    func removeTimes(at offsets: IndexSet) {
        draft.times.remove(atOffsets: offsets)
    }

    func toggle(_ weekday: Weekday) {
        if draft.weekdays.contains(weekday) {
            draft.weekdays.remove(weekday)
        } else {
            draft.weekdays.insert(weekday)
        }
    }

    // MARK: - Saving

    /// `true` when saved, so the View can dismiss.
    func save() async -> Bool {
        let medication: Medication
        do {
            medication = try draft.makeMedication(
                id: original?.id ?? UUID(),
                createdAt: original?.createdAt ?? .now,
                calendar: calendar
            )
        } catch {
            errorMessage = error.localizedDescription
            return false
        }

        isSaving = true
        defer { isSaving = false }

        do {
            try await medications.save(medication)
        } catch {
            errorMessage = error.localizedDescription
            return false
        }

        analytics.track(.medicationSaved(isNew: original == nil))
        // First medication is the moment reminders start to matter.
        if await reminders.authorizationStatus() == .notDetermined {
            _ = await reminders.requestAuthorization()
        }
        await reminders.refresh()
        return true
    }
}
