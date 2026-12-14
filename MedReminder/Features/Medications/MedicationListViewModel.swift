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
    var errorMessage: String?

    private let medications: any MedicationRepository
    private let reminders: any DoseReminderScheduling
    private let analytics: any AnalyticsTracking

    /// Still reminding: active and not past the end date.
    var current: [Medication] {
        all.filter { $0.statusText == nil }
    }

    /// Paused or finished.
    var inactive: [Medication] {
        all.filter { $0.statusText != nil }
    }

    private var all: [Medication] {
        if case let .loaded(medications) = state { return medications }
        return []
    }

    // MARK: - Init

    init(dependencies: FeatureDependencies) {
        medications = dependencies.medications
        reminders = dependencies.reminders
        analytics = dependencies.analytics
    }

    // MARK: - Actions

    func load() async {
        if !state.isLoaded { state = .loading }

        do {
            state = try await .loaded(medications.fetchAll())
        } catch {
            Log.app.error("Medication list load failed: \(error.localizedDescription, privacy: .public)")
            state = .error(error)
        }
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
