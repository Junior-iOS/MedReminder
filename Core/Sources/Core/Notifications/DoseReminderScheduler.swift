//
//  DoseReminderScheduler.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

import Foundation

public protocol DoseReminderScheduling: Sendable {
    func authorizationStatus() async -> NotificationAuthorizationStatus
    /// Asks for permission and tracks the answer. `false` on any failure.
    func requestAuthorization() async -> Bool
    /// Makes the pending notifications match the upcoming, unanswered doses.
    /// Call it after any change to medications or dose logs, and on launch.
    func reconcile() async throws(ReminderError)
    /// Answers a notification button.
    func handle(_ action: ReminderAction, for reminder: ReminderRequest) async throws(ReminderError)
}

/// Schedules one notification per upcoming dose.
///
/// iOS keeps at most 64 pending notifications per app, so only the next
/// `limit` doses inside a rolling `windowDays` window are scheduled; every
/// `reconcile()` moves the window forward. The remaining slots are left
/// for snoozed doses.
public actor DoseReminderScheduler: DoseReminderScheduling {
    public static let snoozeInterval: TimeInterval = 10 * 60

    private let medications: any MedicationRepository
    private let patients: (any PatientRepository)?
    private let doseLogs: any DoseLogRepository
    private let center: any NotificationCenterClient
    private let analytics: any AnalyticsTracking
    private let calendar: Calendar
    private let now: @Sendable () -> Date
    private let windowDays: Int
    private let limit: Int

    public init(
        medications: any MedicationRepository,
        patients: (any PatientRepository)? = nil,
        doseLogs: any DoseLogRepository,
        center: any NotificationCenterClient,
        analytics: any AnalyticsTracking = NoOpAnalyticsService(),
        calendar: Calendar = .current,
        now: @escaping @Sendable () -> Date = { .now },
        windowDays: Int = 7,
        limit: Int = 60
    ) {
        self.medications = medications
        self.patients = patients
        self.doseLogs = doseLogs
        self.center = center
        self.analytics = analytics
        self.calendar = calendar
        self.now = now
        self.windowDays = windowDays
        self.limit = limit
    }

    // MARK: - Authorization

    public func authorizationStatus() async -> NotificationAuthorizationStatus {
        await center.authorizationStatus()
    }

    public func requestAuthorization() async -> Bool {
        let granted: Bool
        do {
            granted = try await center.requestAuthorization()
        } catch {
            Log.notifications.error("Authorization request failed: \(error.localizedDescription, privacy: .public)")
            granted = false
        }
        analytics.track(.notificationPermission(granted: granted))
        return granted
    }

    // MARK: - Reconcile

    public func reconcile() async throws(ReminderError) {
        let current = now()
        let window = DateInterval(start: current, duration: TimeInterval(windowDays) * 86400)

        let allMedications: [Medication]
        let logged: Set<DoseKey>
        do {
            allMedications = try await medications.fetchAll()
            // From a day back, to also catch snoozed doses answered in the app.
            let logStart = min(current.addingTimeInterval(-86400), calendar.startOfDay(for: current))
            let logWindow = DateInterval(start: logStart, end: window.end)
            logged = try await Set(doseLogs.logs(in: logWindow).map(DoseKey.init))
        } catch {
            Log.notifications.error("Reconcile load failed: \(error.localizedDescription, privacy: .public)")
            throw .loadFailed
        }
        let patientNames = await loadPatientNames()
        let badges = makeBadgeCounter(medications: allMedications, logged: logged, from: current, to: window.end)

        let desired = allMedications
            .flatMap { medication in
                let patientName = medication.patientID.flatMap { patientNames[$0] }
                return medication.doses(in: window, calendar: calendar)
                    .filter { !logged.contains(DoseKey(medicationID: medication.id, scheduledDate: $0)) }
                    .map {
                        makeRequest(.dose, for: medication, patientName: patientName, scheduledDate: $0, fireDate: $0)
                            .badged(badges.count(at: $0))
                    }
            }
            .sorted { $0.fireDate < $1.fireDate }
            .prefix(limit)

        let pending = await center.pendingReminders()
        let activeIDs = Set(allMedications.filter(\.isActive).map(\.id))
        let desiredSet = Set(desired)
        let pendingDoses = Set(pending.filter { $0.kind == .dose })

        // A changed dose (renamed medication, new dosage) differs in content,
        // so it's removed and added back under the same id.
        let staleDoses = pendingDoses.subtracting(desiredSet)
        let staleSnoozes = pending.filter { snooze in
            snooze.kind == .snooze
                && (!activeIDs.contains(snooze.medicationID) || logged.contains(DoseKey(snooze)))
        }
        await center.removePending(ids: (staleDoses.map(\.id) + staleSnoozes.map(\.id)))
        let clearedCount = await clearObsoleteDelivered(medications: allMedications, logged: logged)

        let rebadgedSnoozes = rebadged(snoozes: pending.filter { $0.kind == .snooze }, removed: staleSnoozes, badges: badges)

        let failures = await add(desired.filter { !pendingDoses.contains($0) } + rebadgedSnoozes)

        let badge = badges.count(at: current)
        await updateIconBadge(badge)

        Log.notifications.info("Reconciled: \(desired.count) scheduled, \(staleDoses.count + staleSnoozes.count) removed, \(clearedCount) delivered cleared, badge \(badge)")
        if failures > 0 { throw .schedulingFailed }
    }

    // MARK: - Actions

    public func handle(_ action: ReminderAction, for reminder: ReminderRequest) async throws(ReminderError) {
        switch action {
        case .taken:
            let log = DoseLog(
                medicationID: reminder.medicationID,
                scheduledDate: reminder.scheduledDate,
                status: .taken,
                loggedAt: now()
            )
            do {
                try await doseLogs.save(log)
            } catch {
                Log.notifications.error("Taken from notification failed: \(error.localizedDescription, privacy: .public)")
                throw .logFailed
            }

        case .snooze:
            let snooze = ReminderRequest(
                kind: .snooze,
                medicationID: reminder.medicationID,
                scheduledDate: reminder.scheduledDate,
                fireDate: now().addingTimeInterval(Self.snoozeInterval),
                title: reminder.title,
                body: reminder.body
            )
            do {
                try await center.add(snooze)
            } catch {
                Log.notifications.error("Snooze failed: \(error.localizedDescription, privacy: .public)")
                throw .schedulingFailed
            }
        }

        // Also drops the snooze of a dose just taken and moves the window forward.
        try await reconcile()
    }

    // MARK: - Helpers

    /// Removes from Notification Center the reminders of doses that no longer
    /// exist (medication deleted, paused or rescheduled) or were answered in
    /// the app. A dose can fire seconds before the edit that drops it.
    private func clearObsoleteDelivered(medications: [Medication], logged: Set<DoseKey>) async -> Int {
        let byID = Dictionary(uniqueKeysWithValues: medications.map { ($0.id, $0) })
        let obsolete = await center.deliveredReminders().filter { reminder in
            guard let medication = byID[reminder.medicationID] else { return true }
            if logged.contains(DoseKey(reminder)) { return true }
            let instant = DateInterval(start: reminder.scheduledDate, duration: 1)
            return !medication.doses(in: instant, calendar: calendar).contains(reminder.scheduledDate)
        }
        await center.removeDelivered(ids: obsolete.map(\.id))
        return obsolete.count
    }

    /// Counts unanswered doses from the start of the day, like Today:
    /// a dose missed this morning still counts.
    private func makeBadgeCounter(medications: [Medication], logged: Set<DoseKey>, from date: Date, to end: Date) -> BadgeCounter {
        let window = DateInterval(start: calendar.startOfDay(for: date), end: end)
        let dueDates = medications.flatMap { medication in
            medication.doses(in: window, calendar: calendar)
                .filter { !logged.contains(DoseKey(medicationID: medication.id, scheduledDate: $0)) }
        }
        return BadgeCounter(dueDates: dueDates, calendar: calendar)
    }

    /// Adds or replaces each request; returns how many failed.
    private func add(_ requests: [ReminderRequest]) async -> Int {
        var failures = 0
        for request in requests {
            do {
                try await center.add(request)
            } catch {
                failures += 1
                Log.notifications.error("Add reminder failed: \(error.localizedDescription, privacy: .public)")
            }
        }
        return failures
    }

    /// Snoozes keep the badge they were added with; the ones still pending
    /// whose count changed since, with the current one.
    private func rebadged(snoozes: [ReminderRequest], removed: [ReminderRequest], badges: BadgeCounter) -> [ReminderRequest] {
        let removedIDs = Set(removed.map(\.id))
        return snoozes
            .filter { !removedIDs.contains($0.id) && $0.badge != badges.count(at: $0.fireDate) }
            .map { $0.badged(badges.count(at: $0.fireDate)) }
    }

    private func updateIconBadge(_ count: Int) async {
        do {
            try await center.setBadgeCount(count)
        } catch {
            // The next reconcile or reminder sets it again.
            Log.notifications.error("Set badge failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Names by patient id. A failure only drops the names from the reminders.
    private func loadPatientNames() async -> [UUID: String] {
        guard let patients else { return [:] }
        do {
            return try await Dictionary(uniqueKeysWithValues: patients.fetchAll().map { ($0.id, $0.name) })
        } catch {
            Log.notifications.error("Reconcile patients load failed: \(error.localizedDescription, privacy: .public)")
            return [:]
        }
    }

    private func makeRequest(
        _ kind: ReminderRequest.Kind,
        for medication: Medication,
        patientName: String?,
        scheduledDate: Date,
        fireDate: Date
    ) -> ReminderRequest {
        let title = patientName.map { Localizable.string("reminderTitleWithPatient", $0, medication.name) } ?? medication.name
        return ReminderRequest(
            kind: kind,
            medicationID: medication.id,
            scheduledDate: scheduledDate,
            fireDate: fireDate,
            title: title,
            body: Localizable.string("reminderBody", medication.dosage)
        )
    }
}

// MARK: - BadgeCounter

/// Icon badge at a given moment: the unanswered doses due from the start of
/// that day up to it. Fixed when a reminder is scheduled, since no app code
/// runs when it fires.
struct BadgeCounter {
    private let dueDates: [Date]
    private let calendar: Calendar

    init(dueDates: [Date], calendar: Calendar) {
        self.dueDates = dueDates
        self.calendar = calendar
    }

    func count(at date: Date) -> Int {
        let startOfDay = calendar.startOfDay(for: date)
        return dueDates.count { $0 >= startOfDay && $0 <= date }
    }
}

// MARK: - DoseKey

private struct DoseKey: Hashable {
    let medicationID: UUID
    let scheduledDate: Date

    init(medicationID: UUID, scheduledDate: Date) {
        self.medicationID = medicationID
        self.scheduledDate = scheduledDate
    }

    init(_ log: DoseLog) {
        self.init(medicationID: log.medicationID, scheduledDate: log.scheduledDate)
    }

    init(_ reminder: ReminderRequest) {
        self.init(medicationID: reminder.medicationID, scheduledDate: reminder.scheduledDate)
    }
}
