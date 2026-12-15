//
//  PatientListViewModel.swift
//  MedReminder
//
//  Created by NJ Development on 14/12/26.
//

import Core
import Foundation

@MainActor
@Observable
final class PatientListViewModel {
    // MARK: - Properties

    private(set) var state: ViewState<[Patient]> = .idle
    var errorMessage: String?

    private let patients: any PatientRepository
    private let reminders: any DoseReminderScheduling

    var usedColors: [PatientColor] {
        guard case let .loaded(patients) = state else { return [] }
        return patients.map(\.color)
    }

    // MARK: - Init

    init(dependencies: FeatureDependencies) {
        patients = dependencies.patients
        reminders = dependencies.reminders
    }

    // MARK: - Actions

    func load() async {
        if !state.isLoaded { state = .loading }

        do {
            state = try await .loaded(patients.fetchAll())
        } catch {
            Log.app.error("Patient list load failed: \(error.localizedDescription, privacy: .public)")
            state = .error(error)
        }
    }

    /// The patient's medications stay, now without a patient.
    func delete(_ patient: Patient) async {
        do {
            try await patients.delete(id: patient.id)
        } catch {
            errorMessage = error.localizedDescription
            return
        }

        // Their reminders lose the patient's name.
        await reminders.refresh()
        await load()
    }
}
