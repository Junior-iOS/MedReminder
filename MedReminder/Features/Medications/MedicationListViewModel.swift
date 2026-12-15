//
//  MedicationListViewModel.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import Foundation

@MainActor
@Observable
final class MedicationListViewModel {
    // MARK: - Properties

    private(set) var state: ViewState<[Medication]> = .idle
    private(set) var patients: [Patient] = []
    /// Kept across launches.
    var filter: PatientFilter {
        didSet { defaults.set(filter.storageValue, forKey: UserDefaultsKey.medicationsPatientFilter) }
    }

    var errorMessage: String?

    private let medications: any MedicationRepository
    private let patientRepository: any PatientRepository
    private let reminders: any DoseReminderScheduling
    private let analytics: any AnalyticsTracking
    private let defaults: UserDefaults

    /// Still reminding: active and not past the end date.
    var current: [Medication] {
        all.filter { $0.statusText == nil }
    }

    /// Paused or finished.
    var inactive: [Medication] {
        all.filter { $0.statusText != nil }
    }

    var showsPatientFilter: Bool {
        patients.count >= PatientFilter.minimumPatients
    }

    /// The selected patient's medications, or all of them.
    private var all: [Medication] {
        guard case let .loaded(medications) = state else { return [] }
        return medications.filter { filter.includes($0) }
    }

    // MARK: - Init

    init(dependencies: FeatureDependencies, defaults: UserDefaults = .standard) {
        medications = dependencies.medications
        patientRepository = dependencies.patients
        reminders = dependencies.reminders
        analytics = dependencies.analytics
        self.defaults = defaults
        filter = PatientFilter(storageValue: defaults.string(forKey: UserDefaultsKey.medicationsPatientFilter))
    }

    // MARK: - Actions

    func load() async {
        if !state.isLoaded { state = .loading }

        do {
            let loaded = try await medications.fetchAll()
            patients = try await patientRepository.fetchAll()
            filter = filter.normalized(for: patients)
            state = .loaded(loaded)
        } catch {
            Log.app.error("Medication list load failed: \(error.localizedDescription, privacy: .public)")
            state = .error(error)
        }
    }

    func patient(of medication: Medication) -> Patient? {
        guard let id = medication.patientID else { return nil }
        return patients.first { $0.id == id }
    }

    func delete(_ medication: Medication) async {
        do {
            try await medications.delete(id: medication.id)
        } catch {
            errorMessage = error.localizedDescription
            return
        }

        analytics.track(.medicationDeleted)
        await reminders.refresh()
        await load()
    }
}
