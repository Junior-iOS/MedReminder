//
//  MedicationDetailViewModel.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import Foundation

struct MedicationDetail: Equatable {
    let medication: Medication
    let history: [DoseLog]
    let adherence: Adherence
}

@MainActor
@Observable
final class MedicationDetailViewModel {
    // MARK: - Properties

    static let adherenceDays = 30

    private(set) var state: ViewState<MedicationDetail> = .idle
    private(set) var didDelete = false
    var errorMessage: String?

    private let medicationID: UUID
    private let medications: any MedicationRepository
    private let doseLogs: any DoseLogRepository
    private let reminders: any DoseReminderScheduling
    private let analytics: any AnalyticsTracking
    private let clock: @Sendable () -> Date
    private let calendar: Calendar

    var medication: Medication? {
        if case let .loaded(detail) = state { return detail.medication }
        return nil
    }

    // MARK: - Init

    init(
        medicationID: UUID,
        dependencies: FeatureDependencies,
        clock: @escaping @Sendable () -> Date = { .now },
        calendar: Calendar = .current
    ) {
        self.medicationID = medicationID
        medications = dependencies.medications
        doseLogs = dependencies.doseLogs
        reminders = dependencies.reminders
        analytics = dependencies.analytics
        self.clock = clock
        self.calendar = calendar
    }

    // MARK: - Loading

    func load() async {
        if !state.isLoaded { state = .loading }

        do {
            let medication = try await medications.fetch(id: medicationID)
            let history = try await doseLogs.logs(for: medicationID)
            state = .loaded(MedicationDetail(
                medication: medication,
                history: history,
                adherence: adherence(of: medication, logs: history)
            ))
        } catch {
            Log.app.error("Medication detail load failed: \(error.localizedDescription, privacy: .public)")
            state = .error(error)
        }
    }

    // MARK: - Actions

    func togglePause() async {
        guard var medication else { return }
        medication.isActive.toggle()

        do {
            try await medications.save(medication)
        } catch {
            errorMessage = error.localizedDescription
            return
        }

        analytics.track(.medicationSaved(isNew: false))
        await reminders.refresh()
        await load()
    }

    func delete() async {
        do {
            try await medications.delete(id: medicationID)
        } catch {
            errorMessage = error.localizedDescription
            return
        }

        analytics.track(.medicationDeleted)
        await reminders.refresh()
        didDelete = true
    }

    // MARK: - Helpers

    private func adherence(of medication: Medication, logs: [DoseLog]) -> Adherence {
        let now = clock()
        let start = calendar.date(byAdding: .day, value: -Self.adherenceDays, to: now) ?? now
        return Adherence.calculate(
            for: medication,
            logs: logs,
            in: DateInterval(start: start, end: now),
            now: now,
            calendar: calendar
        )
    }
}
