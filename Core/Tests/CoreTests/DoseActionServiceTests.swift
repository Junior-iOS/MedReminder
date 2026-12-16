//
//  DoseActionServiceTests.swift
//  CoreTests
//
//  Created by NJ Development on 15/12/26.
//

@testable import Core
import Foundation
import Testing

struct DoseActionServiceTests {
    // MARK: - Fixtures

    private static let everyDay8and20 = DoseSchedule.fixedTimes([TimeOfDay(hour: 8), TimeOfDay(hour: 20)], weekdays: Weekday.everyDay)

    private func makeService(
        medications: [Medication],
        patients: [Patient] = [],
        logs: [DoseLog] = [],
        now: Date,
        reminders: DoseReminderSchedulerMock = DoseReminderSchedulerMock(),
        widgets: WidgetReloaderMock = WidgetReloaderMock(),
        doseLogs: DoseLogRepositoryMock? = nil
    ) -> DoseActionService {
        DoseActionService(
            medications: MedicationRepositoryMock(medications: medications),
            patients: PatientRepositoryMock(patients: patients),
            doseLogs: doseLogs ?? DoseLogRepositoryMock(logs: logs),
            reminders: reminders,
            widgets: widgets,
            calendar: TestCalendar.gmt,
            now: { now }
        )
    }

    // MARK: - pendingDoses

    @Test
    func pendingDoses_keepsOverdueOfTodayAndNextDay_withoutAnswered() async throws {
        let medication = try Medication(name: "A", dosage: "1", schedule: Self.everyDay8and20, startDate: TestCalendar.date(2026, 12, 1))
        let now = try TestCalendar.date(2026, 12, 10, 21)
        let taken = try DoseLog(medicationID: medication.id, scheduledDate: TestCalendar.date(2026, 12, 10, 8), status: .taken)
        let service = makeService(medications: [medication], logs: [taken], now: now)

        let doses = try await service.pendingDoses(limit: nil)

        // 08:00 taken, 20:00 overdue, next day's 08:00 and 20:00 within 24 hours.
        #expect(try doses.map(\.scheduledDate) == [
            TestCalendar.date(2026, 12, 10, 20),
            TestCalendar.date(2026, 12, 11, 8),
            TestCalendar.date(2026, 12, 11, 20)
        ])
    }

    @Test
    func pendingDoses_attachesPatientAndRespectsLimit() async throws {
        let patient = Patient(name: "Ana", color: .pink)
        let medication = try Medication(name: "A", dosage: "1", patientID: patient.id, schedule: Self.everyDay8and20, startDate: TestCalendar.date(2026, 12, 1))
        let service = try makeService(medications: [medication], patients: [patient], now: TestCalendar.date(2026, 12, 10, 7))

        let doses = try await service.pendingDoses(limit: 1)

        #expect(doses.count == 1)
        #expect(doses.first?.patientName == "Ana")
        #expect(doses.first?.patientColor == .pink)
    }

    @Test
    func pendingDoses_skipsPausedMedications() async throws {
        let paused = try Medication(name: "A", dosage: "1", schedule: Self.everyDay8and20, startDate: TestCalendar.date(2026, 12, 1), isActive: false)
        let service = try makeService(medications: [paused], now: TestCalendar.date(2026, 12, 10, 7))

        #expect(try await service.pendingDoses(limit: nil).isEmpty)
    }

    @Test
    func pendingDoses_throwsLoadFailed_whenRepositoryFails() async throws {
        let service = try makeService(
            medications: [],
            now: TestCalendar.date(2026, 12, 10),
            doseLogs: DoseLogRepositoryMock(logs: [], error: .fetchFailed)
        )

        await #expect(throws: DoseActionError.loadFailed) {
            try await service.pendingDoses(limit: nil)
        }
    }

    // MARK: - log

    @Test
    func log_savesAnswer_reconcilesAndReloadsWidgets() async throws {
        let medication = try Medication(name: "A", dosage: "1", schedule: Self.everyDay8and20, startDate: TestCalendar.date(2026, 12, 1))
        let doseLogs = DoseLogRepositoryMock(logs: [])
        let reminders = DoseReminderSchedulerMock()
        let widgets = WidgetReloaderMock()
        let date = try TestCalendar.date(2026, 12, 10, 8)
        let service = try makeService(
            medications: [medication],
            now: TestCalendar.date(2026, 12, 10, 8, 5),
            reminders: reminders,
            widgets: widgets,
            doseLogs: doseLogs
        )

        try await service.log(medicationID: medication.id, scheduledDate: date, as: .taken)

        let saved = await doseLogs.logs
        #expect(saved.count == 1)
        #expect(saved.first?.medicationID == medication.id)
        #expect(saved.first?.scheduledDate == date)
        #expect(saved.first?.status == .taken)
        #expect(await reminders.reconcileCount == 1)
        #expect(await widgets.reloadCount == 1)
    }

    @Test
    func log_stillSucceeds_whenReconcileFails() async throws {
        let reminders = DoseReminderSchedulerMock(error: .schedulingFailed)
        let widgets = WidgetReloaderMock()
        let service = try makeService(medications: [], now: TestCalendar.date(2026, 12, 10), reminders: reminders, widgets: widgets)

        try await service.log(medicationID: UUID(), scheduledDate: TestCalendar.date(2026, 12, 10, 8), as: .skipped)

        #expect(await widgets.reloadCount == 1)
    }

    @Test
    func log_throwsLogFailed_andKeepsWidgets_whenSaveFails() async throws {
        let widgets = WidgetReloaderMock()
        let service = try makeService(
            medications: [],
            now: TestCalendar.date(2026, 12, 10),
            widgets: widgets,
            doseLogs: DoseLogRepositoryMock(logs: [], error: .saveFailed)
        )

        await #expect(throws: DoseActionError.logFailed) {
            try await service.log(medicationID: UUID(), scheduledDate: .now, as: .taken)
        }
        #expect(await widgets.reloadCount == 0)
    }
}
