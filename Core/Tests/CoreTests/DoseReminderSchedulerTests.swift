//
//  DoseReminderSchedulerTests.swift
//  CoreTests
//
//  Created by NJ Development on 13/12/26.
//

@testable import Core
import Foundation
import Testing

struct DoseReminderSchedulerTests {
    /// 08:00 and 20:00 every day: 14 doses in the default 7-day window.
    private let medication: Medication
    /// Monday, Dec 7 2026, 06:00 GMT.
    private let now: Date

    init() throws {
        now = try TestCalendar.date(2026, 12, 7, 6)
        medication = try Medication(
            name: "Losartana",
            dosage: "50 mg",
            schedule: .fixedTimes([TimeOfDay(hour: 8), TimeOfDay(hour: 20)], weekdays: Weekday.everyDay),
            startDate: TestCalendar.date(2026, 12, 1)
        )
    }

    private func makeSUT(
        medications: MedicationRepositoryMock? = nil,
        patients: PatientRepositoryMock? = nil,
        logs: DoseLogRepositoryMock = DoseLogRepositoryMock(logs: []),
        center: NotificationCenterClientMock = NotificationCenterClientMock(),
        analytics: any AnalyticsTracking = NoOpAnalyticsService(),
        limit: Int = 60
    ) -> DoseReminderScheduler {
        let now = now
        return DoseReminderScheduler(
            medications: medications ?? MedicationRepositoryMock(medications: [medication]),
            patients: patients,
            doseLogs: logs,
            center: center,
            analytics: analytics,
            calendar: TestCalendar.gmt,
            now: { now },
            limit: limit
        )
    }

    // MARK: - Reconcile

    @Test
    func reconcile_schedulesEveryUpcomingDoseInWindow() async throws {
        // Given
        let center = NotificationCenterClientMock()
        let sut = makeSUT(center: center)

        // When
        try await sut.reconcile()

        // Then
        let pending = await center.pendingReminders()
        #expect(pending.count == 14)
        #expect(try pending.first?.fireDate == TestCalendar.date(2026, 12, 7, 8))
        #expect(pending.allSatisfy { $0.kind == .dose && $0.title == "Losartana" })
    }

    @Test
    func reconcile_keepsOnlyTheEarliestDosesUpToLimit() async throws {
        // Given
        let center = NotificationCenterClientMock()
        let sut = makeSUT(center: center, limit: 3)

        // When
        try await sut.reconcile()

        // Then
        #expect(try await center.pendingReminders().map(\.fireDate) == [
            TestCalendar.date(2026, 12, 7, 8),
            TestCalendar.date(2026, 12, 7, 20),
            TestCalendar.date(2026, 12, 8, 8)
        ])
    }

    @Test
    func reconcile_skipsDosesAlreadyLogged() async throws {
        // Given
        let center = NotificationCenterClientMock()
        let logs = try DoseLogRepositoryMock(logs: [
            DoseLog(medicationID: medication.id, scheduledDate: TestCalendar.date(2026, 12, 7, 8), status: .taken)
        ])
        let sut = makeSUT(logs: logs, center: center)

        // When
        try await sut.reconcile()

        // Then
        let pending = await center.pendingReminders()
        #expect(pending.count == 13)
        #expect(try pending.first?.fireDate == TestCalendar.date(2026, 12, 7, 20))
    }

    @Test
    func reconcile_twice_doesNotAddUnchangedRemindersAgain() async throws {
        // Given
        let center = NotificationCenterClientMock()
        let sut = makeSUT(center: center)
        try await sut.reconcile()

        // When
        try await sut.reconcile()

        // Then
        #expect(await center.added.count == 14)
        #expect(await center.removedIDs.isEmpty)
    }

    @Test
    func reconcile_afterEditingMedication_replacesItsReminders() async throws {
        // Given
        let center = NotificationCenterClientMock()
        let repository = MedicationRepositoryMock(medications: [medication])
        let sut = makeSUT(medications: repository, center: center)
        try await sut.reconcile()

        // When
        var renamed = medication
        renamed.name = "Losartana Potássica"
        try await repository.save(renamed)
        try await sut.reconcile()

        // Then
        let pending = await center.pendingReminders()
        #expect(pending.count == 14)
        #expect(pending.allSatisfy { $0.title == "Losartana Potássica" })
    }

    @Test
    func reconcile_afterPausingMedication_removesItsReminders() async throws {
        // Given
        let center = NotificationCenterClientMock()
        let repository = MedicationRepositoryMock(medications: [medication])
        let sut = makeSUT(medications: repository, center: center)
        try await sut.reconcile()

        // When
        var paused = medication
        paused.isActive = false
        try await repository.save(paused)
        try await sut.reconcile()

        // Then
        #expect(await center.pendingReminders().isEmpty)
    }

    @Test
    func reconcile_withPatient_putsTheirNameInTheTitle() async throws {
        // Given
        let center = NotificationCenterClientMock()
        let patient = Patient(name: "Lucas")
        var assigned = medication
        assigned.patientID = patient.id
        let sut = makeSUT(
            medications: MedicationRepositoryMock(medications: [assigned]),
            patients: PatientRepositoryMock(patients: [patient]),
            center: center
        )

        // When
        try await sut.reconcile()

        // Then
        let pending = await center.pendingReminders()
        #expect(pending.count == 14)
        #expect(pending.allSatisfy { $0.title.hasPrefix("Lucas") && $0.title.hasSuffix("Losartana") })
    }

    @Test
    func reconcile_whenPatientsFailToLoad_stillSchedulesWithoutNames() async throws {
        // Given
        let center = NotificationCenterClientMock()
        var assigned = medication
        assigned.patientID = Patient.mock.id
        let sut = makeSUT(
            medications: MedicationRepositoryMock(medications: [assigned]),
            patients: PatientRepositoryMock(error: .fetchFailed),
            center: center
        )

        // When
        try await sut.reconcile()

        // Then
        #expect(await center.pendingReminders().allSatisfy { $0.title == "Losartana" })
    }

    @Test
    func reconcile_whenLoadingFails_throwsLoadFailed() async throws {
        // Given
        let sut = makeSUT(medications: MedicationRepositoryMock(medications: [], error: .fetchFailed))

        // Then
        await #expect(throws: ReminderError.loadFailed) {
            try await sut.reconcile()
        }
    }

    @Test
    func reconcile_whenAddingFails_throwsSchedulingFailed() async throws {
        // Given
        let center = NotificationCenterClientMock()
        await center.setFailsToAdd(true)
        let sut = makeSUT(center: center)

        // Then
        await #expect(throws: ReminderError.schedulingFailed) {
            try await sut.reconcile()
        }
    }

    // MARK: - Delivered

    /// Today's 08:00 dose, already in Notification Center.
    private func deliveredDose(of medication: Medication) throws -> ReminderRequest {
        let date = try TestCalendar.date(2026, 12, 7, 8)
        return ReminderRequest(
            kind: .dose,
            medicationID: medication.id,
            scheduledDate: date,
            fireDate: date,
            title: medication.name,
            body: "Time to take 50 mg."
        )
    }

    @Test
    func reconcile_keepsDeliveredReminderOfAValidDose() async throws {
        // Given
        let center = NotificationCenterClientMock()
        let reminder = try deliveredDose(of: medication)
        await center.deliver(reminder)
        let sut = makeSUT(center: center)

        // When
        try await sut.reconcile()

        // Then
        #expect(await center.deliveredReminders() == [reminder])
    }

    @Test
    func reconcile_afterDroppingTheWeekday_clearsItsDeliveredReminder() async throws {
        // Given
        let center = NotificationCenterClientMock()
        await center.deliver(try deliveredDose(of: medication))
        var edited = medication
        edited.schedule = .fixedTimes([TimeOfDay(hour: 8), TimeOfDay(hour: 20)], weekdays: Weekday.everyDay.subtracting([.monday]))
        let sut = makeSUT(medications: MedicationRepositoryMock(medications: [edited]), center: center)

        // When
        try await sut.reconcile()

        // Then
        #expect(await center.deliveredReminders().isEmpty)
    }

    @Test
    func reconcile_afterDeletingMedication_clearsItsDeliveredReminder() async throws {
        // Given
        let center = NotificationCenterClientMock()
        await center.deliver(try deliveredDose(of: medication))
        let sut = makeSUT(medications: MedicationRepositoryMock(medications: []), center: center)

        // When
        try await sut.reconcile()

        // Then
        #expect(await center.deliveredReminders().isEmpty)
    }

    @Test
    func reconcile_afterPausingMedication_clearsItsDeliveredReminder() async throws {
        // Given
        let center = NotificationCenterClientMock()
        await center.deliver(try deliveredDose(of: medication))
        var paused = medication
        paused.isActive = false
        let sut = makeSUT(medications: MedicationRepositoryMock(medications: [paused]), center: center)

        // When
        try await sut.reconcile()

        // Then
        #expect(await center.deliveredReminders().isEmpty)
    }

    @Test
    func reconcile_afterLoggingTheDose_clearsItsDeliveredReminder() async throws {
        // Given
        let center = NotificationCenterClientMock()
        let reminder = try deliveredDose(of: medication)
        await center.deliver(reminder)
        let logs = DoseLogRepositoryMock(logs: [
            DoseLog(medicationID: medication.id, scheduledDate: reminder.scheduledDate, status: .taken)
        ])
        let sut = makeSUT(logs: logs, center: center)

        // When
        try await sut.reconcile()

        // Then
        #expect(await center.deliveredReminders().isEmpty)
    }

    // MARK: - Actions

    @Test
    func handleTaken_logsDoseAndRemovesItsReminder() async throws {
        // Given
        let center = NotificationCenterClientMock()
        let logs = DoseLogRepositoryMock(logs: [])
        let sut = makeSUT(logs: logs, center: center)
        try await sut.reconcile()
        let reminder = try #require(await center.pendingReminders().first)

        // When
        try await sut.handle(.taken, for: reminder)

        // Then
        let saved = await logs.logs
        #expect(saved.map(\.status) == [.taken])
        #expect(saved.first?.scheduledDate == reminder.scheduledDate)
        #expect(await center.pendingReminders().contains(reminder) == false)
    }

    @Test
    func handleSnooze_schedulesSameDoseTenMinutesLater() async throws {
        // Given
        let center = NotificationCenterClientMock()
        let sut = makeSUT(center: center)
        try await sut.reconcile()
        let reminder = try #require(await center.pendingReminders().first)

        // When
        try await sut.handle(.snooze, for: reminder)

        // Then
        let snoozes = await center.pendingReminders().filter { $0.kind == .snooze }
        #expect(snoozes.count == 1)
        #expect(snoozes.first?.scheduledDate == reminder.scheduledDate)
        #expect(snoozes.first?.fireDate == now.addingTimeInterval(DoseReminderScheduler.snoozeInterval))
    }

    @Test
    func handleTaken_afterSnooze_removesTheSnooze() async throws {
        // Given
        let center = NotificationCenterClientMock()
        let sut = makeSUT(center: center)
        try await sut.reconcile()
        let reminder = try #require(await center.pendingReminders().first)
        try await sut.handle(.snooze, for: reminder)
        let snooze = try #require(await center.pendingReminders().first { $0.kind == .snooze })

        // When
        try await sut.handle(.taken, for: snooze)

        // Then
        #expect(await center.pendingReminders().allSatisfy { $0.kind == .dose })
    }

    // MARK: - Authorization

    @Test(arguments: [true, false])
    func requestAuthorization_returnsAndTracksAnswer(granted: Bool) async {
        // Given
        let analytics = AnalyticsSpy()
        let sut = makeSUT(center: NotificationCenterClientMock(grantsAuthorization: granted), analytics: analytics)

        // When
        let result = await sut.requestAuthorization()

        // Then
        #expect(result == granted)
        #expect(analytics.events == [.notificationPermission(granted: granted)])
    }
}

// MARK: - AnalyticsSpy

private final class AnalyticsSpy: AnalyticsTracking, @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [AnalyticsEvent] = []

    var events: [AnalyticsEvent] {
        lock.withLock { storage }
    }

    func track(_ event: AnalyticsEvent) {
        lock.withLock { storage.append(event) }
    }
}
