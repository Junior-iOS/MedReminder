//
//  DoseReminderSchedulerBadgeTests.swift
//  CoreTests
//
//  Created by NJ Development on 17/12/26.
//

@testable import Core
import Foundation
import Testing

struct DoseReminderSchedulerBadgeTests {
    /// 08:00 and 20:00 every day.
    private let medication: Medication
    /// Monday, Dec 7 2026, 06:00 GMT: no dose due yet.
    private let morning: Date
    /// Same day, 09:00 GMT: the 08:00 dose is overdue unless logged.
    private let afterFirstDose: Date

    init() throws {
        morning = try TestCalendar.date(2026, 12, 7, 6)
        afterFirstDose = try TestCalendar.date(2026, 12, 7, 9)
        medication = try Medication(
            name: "Losartana",
            dosage: "50 mg",
            schedule: .fixedTimes([TimeOfDay(hour: 8), TimeOfDay(hour: 20)], weekdays: Weekday.everyDay),
            startDate: TestCalendar.date(2026, 12, 1)
        )
    }

    private func makeSUT(
        logs: DoseLogRepositoryMock = DoseLogRepositoryMock(logs: []),
        center: NotificationCenterClientMock,
        at now: Date,
        limit: Int = 60
    ) -> DoseReminderScheduler {
        DoseReminderScheduler(
            medications: MedicationRepositoryMock(medications: [medication]),
            doseLogs: logs,
            center: center,
            calendar: TestCalendar.gmt,
            now: { now },
            limit: limit
        )
    }

    // MARK: - Reminders

    @Test
    func reconcile_setsEachReminderBadgeToTheDosesDueByThen() async throws {
        // Given
        let center = NotificationCenterClientMock()
        let sut = makeSUT(center: center, at: morning, limit: 4)

        // When
        try await sut.reconcile()

        // Then — the count starts over each day
        #expect(await center.pendingReminders().map(\.badge) == [1, 2, 1, 2])
    }

    @Test
    func reconcile_withDoseMissedToday_countsItOnLaterReminders() async throws {
        // Given
        let center = NotificationCenterClientMock()
        let sut = makeSUT(center: center, at: afterFirstDose, limit: 2)

        // When
        try await sut.reconcile()

        // Then
        #expect(await center.pendingReminders().map(\.badge) == [2, 1])
    }

    @Test
    func reconcile_afterLoggingTheMissedDose_lowersTheBadges() async throws {
        // Given
        let center = NotificationCenterClientMock()
        let logs = DoseLogRepositoryMock(logs: [])
        let sut = makeSUT(logs: logs, center: center, at: afterFirstDose, limit: 2)
        try await sut.reconcile()

        // When
        try await logs.save(DoseLog(medicationID: medication.id, scheduledDate: TestCalendar.date(2026, 12, 7, 8), status: .taken))
        try await sut.reconcile()

        // Then
        #expect(await center.badgeCount == 0)
        #expect(await center.pendingReminders().map(\.badge) == [1, 1])
    }

    @Test
    func handleSnooze_setsSnoozeBadgeToTheDosesDueByThen() async throws {
        // Given — snoozing the 08:00 dose at 09:00
        let center = NotificationCenterClientMock()
        let sut = makeSUT(center: center, at: afterFirstDose)
        let date = try TestCalendar.date(2026, 12, 7, 8)
        let reminder = ReminderRequest(
            kind: .dose,
            medicationID: medication.id,
            scheduledDate: date,
            fireDate: date,
            title: medication.name,
            body: "Time to take 50 mg."
        )

        // When
        try await sut.handle(.snooze, for: reminder)

        // Then
        let snooze = try #require(await center.pendingReminders().first { $0.kind == .snooze })
        #expect(snooze.badge == 1)
    }

    // MARK: - Icon

    @Test
    func reconcile_withNothingOverdue_clearsIconBadge() async throws {
        // Given
        let center = NotificationCenterClientMock()
        let sut = makeSUT(center: center, at: morning)

        // When
        try await sut.reconcile()

        // Then
        #expect(await center.badgeCount == 0)
    }

    @Test
    func reconcile_withDoseMissedToday_setsIconBadge() async throws {
        // Given
        let center = NotificationCenterClientMock()
        let sut = makeSUT(center: center, at: afterFirstDose)

        // When
        try await sut.reconcile()

        // Then
        #expect(await center.badgeCount == 1)
    }

    // MARK: - BadgeCounter

    @Test
    func badgeCounter_countsOnlyTheSameDayUpToTheDate() throws {
        // Given
        let sut = try BadgeCounter(
            dueDates: [
                TestCalendar.date(2026, 12, 6, 20),
                TestCalendar.date(2026, 12, 7, 8),
                TestCalendar.date(2026, 12, 7, 20)
            ],
            calendar: TestCalendar.gmt
        )

        // Then
        #expect(try sut.count(at: TestCalendar.date(2026, 12, 7, 6)) == 0)
        #expect(try sut.count(at: TestCalendar.date(2026, 12, 7, 8)) == 1)
        #expect(try sut.count(at: TestCalendar.date(2026, 12, 7, 21)) == 2)
    }
}
