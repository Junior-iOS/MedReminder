//
//  DoseActionService.swift
//  Core
//
//  Created by NJ Development on 15/12/26.
//

import Foundation

/// Reads and answers doses from outside the app's screens (widget, Siri),
/// keeping reminders and widgets in step with every answer.
public protocol DoseActing: Sendable {
    /// Unanswered doses from the start of today up to a day ahead, overdue
    /// ones first. `limit` caps the count; `nil` returns them all.
    func pendingDoses(limit: Int?) async throws(DoseActionError) -> [UpcomingDose]
    /// Saves the answer, drops the dose's reminders and redraws the widgets.
    func log(medicationID: UUID, scheduledDate: Date, as status: DoseStatus) async throws(DoseActionError)
}

public actor DoseActionService: DoseActing {
    /// How far ahead pending doses are listed.
    public static let horizon: TimeInterval = 86400

    private let medications: any MedicationRepository
    private let patients: any PatientRepository
    private let doseLogs: any DoseLogRepository
    private let reminders: any DoseReminderScheduling
    private let widgets: any WidgetReloading
    private let analytics: any AnalyticsTracking
    private let calendar: Calendar
    private let now: @Sendable () -> Date

    public init(
        medications: any MedicationRepository,
        patients: any PatientRepository,
        doseLogs: any DoseLogRepository,
        reminders: any DoseReminderScheduling,
        widgets: any WidgetReloading = NoOpWidgetReloader(),
        analytics: any AnalyticsTracking = NoOpAnalyticsService(),
        calendar: Calendar = .current,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.medications = medications
        self.patients = patients
        self.doseLogs = doseLogs
        self.reminders = reminders
        self.widgets = widgets
        self.analytics = analytics
        self.calendar = calendar
        self.now = now
    }

    // MARK: - Reading

    public func pendingDoses(limit: Int? = nil) async throws(DoseActionError) -> [UpcomingDose] {
        let current = now()
        // From the start of the day, so a dose missed this morning still shows.
        let window = DateInterval(start: calendar.startOfDay(for: current), end: current.addingTimeInterval(Self.horizon))

        let doses: [ScheduledDose]
        let patientsByID: [UUID: Patient]
        do {
            let allMedications = try await medications.fetchAll()
            let logs = try await doseLogs.logs(in: window)
            patientsByID = try await Dictionary(uniqueKeysWithValues: patients.fetchAll().map { ($0.id, $0) })
            doses = ScheduledDose.list(for: allMedications, logs: logs, in: window, calendar: calendar)
        } catch {
            Log.app.error("Pending doses load failed: \(error.localizedDescription, privacy: .public)")
            throw .loadFailed
        }

        let pending = doses
            .filter { $0.log == nil }
            .map { UpcomingDose(dose: $0, patient: $0.medication.patientID.flatMap { patientsByID[$0] }) }
        return limit.map { Array(pending.prefix($0)) } ?? pending
    }

    // MARK: - Answering

    public func log(medicationID: UUID, scheduledDate: Date, as status: DoseStatus) async throws(DoseActionError) {
        let log = DoseLog(medicationID: medicationID, scheduledDate: scheduledDate, status: status, loggedAt: now())
        do {
            try await doseLogs.save(log)
        } catch {
            Log.app.error("Log dose failed: \(error.localizedDescription, privacy: .public)")
            throw .logFailed
        }

        analytics.track(.doseLogged(status))

        // The answer is saved; a reminder failure only waits for the next reconcile.
        do {
            try await reminders.reconcile()
        } catch {
            Log.notifications.error("Reconcile after log failed: \(error.localizedDescription, privacy: .public)")
        }
        await widgets.reloadAll()
    }
}

// MARK: - DoseActionError

public enum DoseActionError: LocalizedError, Equatable {
    case loadFailed
    case logFailed

    public var errorDescription: String? {
        switch self {
        case .loadFailed: Localizable.string("doseActionLoadFailed")
        case .logFailed: Localizable.string("doseActionLogFailed")
        }
    }
}
