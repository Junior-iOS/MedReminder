//
//  PatientFormViewModel.swift
//  MedReminder
//
//  Created by NJ Development on 14/12/26.
//

import Core
import Foundation

@MainActor
@Observable
final class PatientFormViewModel {
    // MARK: - Properties

    var name: String
    var color: PatientColor
    var errorMessage: String?
    private(set) var isSaving = false

    private let original: Patient?
    private let patients: any PatientRepository
    private let reminders: any DoseReminderScheduling

    var isEditing: Bool {
        original != nil
    }

    // MARK: - Init

    /// `usedColors` picks a color no other patient has yet for a new patient.
    init(patient: Patient?, usedColors: [PatientColor], dependencies: FeatureDependencies) {
        original = patient
        name = patient?.name ?? ""
        color = patient?.color ?? PatientColor.next(after: usedColors)
        patients = dependencies.patients
        reminders = dependencies.reminders
    }

    // MARK: - Saving

    /// The saved patient, or `nil` when it failed and the error is shown.
    func save() async -> Patient? {
        let validName: String
        do {
            validName = try Patient.validatedName(name)
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }

        let patient = Patient(
            id: original?.id ?? UUID(),
            name: validName,
            color: color,
            createdAt: original?.createdAt ?? .now
        )

        isSaving = true
        defer { isSaving = false }

        do {
            try await patients.save(patient)
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }

        // A rename changes the title of the patient's pending reminders.
        if isEditing { await reminders.refresh() }
        return patient
    }
}
