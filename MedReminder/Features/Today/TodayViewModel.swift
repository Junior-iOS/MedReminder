//
//  TodayViewModel.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import Foundation

@MainActor
@Observable
final class TodayViewModel {
    // MARK: - Properties

    private(set) var state: ViewState<[ScheduledDose]> = .idle
    private(set) var notificationsDenied = false
    /// Reference time of the last load, so every row is judged against the same instant.
    private(set) var now: Date
    var errorMessage: String?

    private let medications: any MedicationRepository
    private let doseLogs: any DoseLogRepository
    private let reminders: any DoseReminderScheduling
    private let analytics: any AnalyticsTracking
    private let clock: @Sendable () -> Date
    private let calendar: Calendar

    var takenCount: Int {
        doses.count(where: { $0.log?.status == .taken })
    }

    var totalCount: Int {
        doses.count
    }

    private var doses: [ScheduledDose] {
        if case let .loaded(doses) = state { return doses }
        return []
    }

    // MARK: - Init

    init(
        dependencies: FeatureDependencies,
        clock: @escaping @Sendable () -> Date = { .now },
        calendar: Calendar = .current
    ) {
        medications = dependencies.medications
        doseLogs = dependencies.doseLogs
        reminders = dependencies.reminders
        analytics = dependencies.analytics
        self.clock = clock
        self.calendar = calendar
        now = clock()
    }

    // MARK: - Loading

    func load() async {
        if !state.isLoaded { state = .loading }
        now = clock()

        let start = calendar.startOfDay(for: now)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86400)
        let window = DateInterval(start: start, end: end)

        do {
            let medications = try await medications.fetchAll()
            let logs = try await doseLogs.logs(in: window)
            state = .loaded(ScheduledDose.list(for: medications, logs: logs, in: window, calendar: calendar))
        } catch {
            Log.app.error("Today load failed: \(error.localizedDescription, privacy: .public)")
            state = .error(error)
        }

        notificationsDenied = await reminders.authorizationStatus() == .denied
    }

    func state(of dose: ScheduledDose) -> ScheduledDose.State {
        dose.state(at: now)
    }

    // MARK: - Actions

    func log(_ dose: ScheduledDose, as status: DoseStatus) async {
        let log = DoseLog(
            id: dose.log?.id ?? UUID(),
            medicationID: dose.medication.id,
            scheduledDate: dose.date,
            status: status,
            loggedAt: clock()
        )

        do {
            try await doseLogs.save(log)
        } catch {
            errorMessage = error.localizedDescription
            return
        }

        analytics.track(.doseLogged(status))
        await reminders.refresh()
        await load()
    }

    func undo(_ dose: ScheduledDose) async {
        guard let log = dose.log else { return }

        do {
            try await doseLogs.delete(id: log.id)
        } catch {
            errorMessage = error.localizedDescription
            return
        }

        await reminders.refresh()
        await load()
    }
}
