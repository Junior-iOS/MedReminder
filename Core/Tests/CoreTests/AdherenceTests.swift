//
//  AdherenceTests.swift
//  CoreTests
//
//  Created by NJ Development on 13/12/26.
//

@testable import Core
import Foundation
import Testing

struct AdherenceTests {
    private let calendar = TestCalendar.gmt

    /// 08:00 and 20:00 every day from Dec 7.
    private func makeMedication() throws -> Medication {
        try Medication(
            name: "A",
            dosage: "1",
            schedule: .fixedTimes([TimeOfDay(hour: 8), TimeOfDay(hour: 20)], weekdays: Weekday.everyDay),
            startDate: TestCalendar.date(2026, 12, 7)
        )
    }

    @Test
    func calculate_countsTakenSkippedAndMissedUntilNow() throws {
        // Given — Dec 7 08:00, 20:00 and Dec 8 08:00 are due; Dec 8 20:00 is still ahead
        let medication = try makeMedication()
        let window = try DateInterval(start: TestCalendar.date(2026, 12, 7), end: TestCalendar.date(2026, 12, 9))
        let now = try TestCalendar.date(2026, 12, 8, 12)
        let logs = try [
            DoseLog(medicationID: medication.id, scheduledDate: TestCalendar.date(2026, 12, 7, 8), status: .taken),
            DoseLog(medicationID: medication.id, scheduledDate: TestCalendar.date(2026, 12, 7, 20), status: .skipped)
        ]

        // When
        let adherence = Adherence.calculate(for: medication, logs: logs, in: window, now: now, calendar: calendar)

        // Then
        #expect(adherence == Adherence(taken: 1, skipped: 1, missed: 1))
        #expect(adherence.rate == 1.0 / 3.0)
    }

    @Test
    func calculate_ignoresLogsOfOtherMedicationsAndUnscheduledDates() throws {
        // Given
        let medication = try makeMedication()
        let window = try DateInterval(start: TestCalendar.date(2026, 12, 7), end: TestCalendar.date(2026, 12, 8))
        let now = try TestCalendar.date(2026, 12, 8)
        let logs = try [
            DoseLog(medicationID: UUID(), scheduledDate: TestCalendar.date(2026, 12, 7, 8), status: .taken),
            DoseLog(medicationID: medication.id, scheduledDate: TestCalendar.date(2026, 12, 7, 9), status: .taken)
        ]

        // When
        let adherence = Adherence.calculate(for: medication, logs: logs, in: window, now: now, calendar: calendar)

        // Then
        #expect(adherence == Adherence(taken: 0, skipped: 0, missed: 2))
        #expect(adherence.rate == 0)
    }

    @Test
    func calculate_beforeAnyDoseIsDue_hasNoRate() throws {
        // Given
        let medication = try makeMedication()
        let window = try DateInterval(start: TestCalendar.date(2026, 12, 7), end: TestCalendar.date(2026, 12, 8))
        let now = try TestCalendar.date(2026, 12, 7, 6)

        // When
        let adherence = Adherence.calculate(for: medication, logs: [], in: window, now: now, calendar: calendar)

        // Then
        #expect(adherence.total == 0)
        #expect(adherence.rate == nil)
    }
}
