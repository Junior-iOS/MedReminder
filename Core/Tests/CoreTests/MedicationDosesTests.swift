//
//  MedicationDosesTests.swift
//  CoreTests
//
//  Created by NJ Development on 13/12/26.
//

@testable import Core
import Foundation
import Testing

struct MedicationDosesTests {
    private let calendar = TestCalendar.gmt

    // MARK: - Interval

    @Test
    func interval_returnsDosesFromStartDateEveryNHours() throws {
        // Given — 2026-12-07 is a Monday
        let start = try TestCalendar.date(2026, 12, 7, 7)
        let medication = Medication(name: "A", dosage: "1", schedule: .interval(hours: 8), startDate: start)
        let window = try DateInterval(start: TestCalendar.date(2026, 12, 8), end: TestCalendar.date(2026, 12, 9))

        // When
        let doses = medication.doses(in: window, calendar: calendar)

        // Then
        #expect(try doses == [
            TestCalendar.date(2026, 12, 8, 7),
            TestCalendar.date(2026, 12, 8, 15),
            TestCalendar.date(2026, 12, 8, 23)
        ])
    }

    @Test
    func interval_windowBeforeStart_beginsAtStartDate() throws {
        // Given
        let start = try TestCalendar.date(2026, 12, 7, 10)
        let medication = Medication(name: "A", dosage: "1", schedule: .interval(hours: 12), startDate: start)
        let window = try DateInterval(start: TestCalendar.date(2026, 12, 7), end: TestCalendar.date(2026, 12, 8))

        // When
        let doses = medication.doses(in: window, calendar: calendar)

        // Then
        #expect(try doses == [TestCalendar.date(2026, 12, 7, 10), TestCalendar.date(2026, 12, 7, 22)])
    }

    @Test
    func interval_withZeroHours_returnsNoDoses() throws {
        // Given
        let start = try TestCalendar.date(2026, 12, 7)
        let medication = Medication(name: "A", dosage: "1", schedule: .interval(hours: 0), startDate: start)

        // When
        let doses = medication.doses(in: DateInterval(start: start, duration: 86400), calendar: calendar)

        // Then
        #expect(doses.isEmpty)
    }

    // MARK: - Fixed times

    @Test
    func fixedTimes_returnsSortedTimesOnSelectedWeekdaysOnly() throws {
        // Given — Mon 7 to Thu 10
        let medication = try Medication(
            name: "A",
            dosage: "1",
            schedule: .fixedTimes([TimeOfDay(hour: 20), TimeOfDay(hour: 8, minute: 30)], weekdays: [.monday, .wednesday]),
            startDate: TestCalendar.date(2026, 12, 1)
        )
        let window = try DateInterval(start: TestCalendar.date(2026, 12, 7), end: TestCalendar.date(2026, 12, 10))

        // When
        let doses = medication.doses(in: window, calendar: calendar)

        // Then
        #expect(try doses == [
            TestCalendar.date(2026, 12, 7, 8, 30),
            TestCalendar.date(2026, 12, 7, 20),
            TestCalendar.date(2026, 12, 9, 8, 30),
            TestCalendar.date(2026, 12, 9, 20)
        ])
    }

    @Test
    func fixedTimes_withNoWeekdays_returnsNoDoses() throws {
        // Given
        let start = try TestCalendar.date(2026, 12, 7)
        let medication = Medication(
            name: "A",
            dosage: "1",
            schedule: .fixedTimes([TimeOfDay(hour: 8)], weekdays: []),
            startDate: start
        )

        // When
        let doses = medication.doses(in: DateInterval(start: start, duration: 7 * 86400), calendar: calendar)

        // Then
        #expect(doses.isEmpty)
    }

    // MARK: - Treatment period

    @Test
    func doses_areClippedToStartAndEndDate() throws {
        // Given — starts at noon, ends (exclusive) on the 9th at 08:00
        let medication = try Medication(
            name: "A",
            dosage: "1",
            schedule: .fixedTimes([TimeOfDay(hour: 8), TimeOfDay(hour: 20)], weekdays: Weekday.everyDay),
            startDate: TestCalendar.date(2026, 12, 7, 12),
            endDate: TestCalendar.date(2026, 12, 9, 8)
        )
        let window = try DateInterval(start: TestCalendar.date(2026, 12, 1), end: TestCalendar.date(2026, 12, 31))

        // When
        let doses = medication.doses(in: window, calendar: calendar)

        // Then
        #expect(try doses == [
            TestCalendar.date(2026, 12, 7, 20),
            TestCalendar.date(2026, 12, 8, 8),
            TestCalendar.date(2026, 12, 8, 20)
        ])
    }

    @Test
    func inactiveMedication_hasNoDoses() throws {
        // Given
        let start = try TestCalendar.date(2026, 12, 7)
        let medication = Medication(name: "A", dosage: "1", schedule: .interval(hours: 1), startDate: start, isActive: false)

        // When
        let doses = medication.doses(in: DateInterval(start: start, duration: 86400), calendar: calendar)

        // Then
        #expect(doses.isEmpty)
    }

    @Test
    func hasEnded_isTrueOnlyFromEndDate() throws {
        // Given
        let end = try TestCalendar.date(2026, 12, 9)
        let medication = try Medication(
            name: "A",
            dosage: "1",
            schedule: .interval(hours: 8),
            startDate: TestCalendar.date(2026, 12, 1),
            endDate: end
        )

        // Then
        #expect(!medication.hasEnded(at: end.addingTimeInterval(-1)))
        #expect(medication.hasEnded(at: end))
    }

    // MARK: - Codable

    @Test(arguments: [
        DoseSchedule.interval(hours: 6),
        DoseSchedule.fixedTimes([TimeOfDay(hour: 9, minute: 15)], weekdays: [.saturday, .sunday])
    ])
    func schedule_roundTripsThroughJSON(schedule: DoseSchedule) throws {
        // When
        let data = try JSONEncoder().encode(schedule)
        let decoded = try JSONDecoder().decode(DoseSchedule.self, from: data)

        // Then
        #expect(decoded == schedule)
    }

    @Test
    func timeOfDay_clampsOutOfRangeValues() {
        // When
        let time = TimeOfDay(hour: 25, minute: -3)

        // Then
        #expect(time == TimeOfDay(hour: 23, minute: 0))
    }
}
