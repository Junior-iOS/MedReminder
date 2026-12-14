//
//  ScheduledDoseTests.swift
//  CoreTests
//
//  Created by NJ Development on 13/12/26.
//

@testable import Core
import Foundation
import Testing

struct ScheduledDoseTests {
    // MARK: - list

    @Test
    func list_mergesMedicationsSortedByTimeThenName() throws {
        let start = try TestCalendar.date(2026, 12, 1)
        let zinc = Medication(name: "Zinc", dosage: "1", schedule: .fixedTimes([TimeOfDay(hour: 8)], weekdays: Weekday.everyDay), startDate: start)
        let aspirin = Medication(name: "Aspirin", dosage: "1", schedule: .fixedTimes([TimeOfDay(hour: 8), TimeOfDay(hour: 20)], weekdays: Weekday.everyDay), startDate: start)
        let window = try DateInterval(start: TestCalendar.date(2026, 12, 2), end: TestCalendar.date(2026, 12, 3))

        let doses = ScheduledDose.list(for: [zinc, aspirin], logs: [], in: window, calendar: TestCalendar.gmt)

        #expect(doses.map(\.medication.name) == ["Aspirin", "Zinc", "Aspirin"])
        #expect(try doses.map(\.date) == [
            TestCalendar.date(2026, 12, 2, 8),
            TestCalendar.date(2026, 12, 2, 8),
            TestCalendar.date(2026, 12, 2, 20)
        ])
    }

    @Test
    func list_attachesLogOnlyToItsOwnDose() throws {
        let start = try TestCalendar.date(2026, 12, 1)
        let medication = Medication(name: "A", dosage: "1", schedule: .fixedTimes([TimeOfDay(hour: 8), TimeOfDay(hour: 20)], weekdays: Weekday.everyDay), startDate: start)
        let log = try DoseLog(medicationID: medication.id, scheduledDate: TestCalendar.date(2026, 12, 2, 8), status: .taken)
        let otherLog = try DoseLog(medicationID: UUID(), scheduledDate: TestCalendar.date(2026, 12, 2, 20), status: .taken)
        let window = try DateInterval(start: TestCalendar.date(2026, 12, 2), end: TestCalendar.date(2026, 12, 3))

        let doses = ScheduledDose.list(for: [medication], logs: [log, otherLog], in: window, calendar: TestCalendar.gmt)

        #expect(doses.map(\.log) == [log, nil])
    }

    // MARK: - state

    @Test
    func state_followsLogThenTime() throws {
        let date = try TestCalendar.date(2026, 12, 2, 8)
        let medication = Medication.mock
        let before = date.addingTimeInterval(-60)
        let after = date.addingTimeInterval(60)

        #expect(ScheduledDose(medication: medication, date: date).state(at: before) == .upcoming)
        #expect(ScheduledDose(medication: medication, date: date).state(at: after) == .overdue)

        let taken = DoseLog(medicationID: medication.id, scheduledDate: date, status: .taken)
        let skipped = DoseLog(medicationID: medication.id, scheduledDate: date, status: .skipped)
        #expect(ScheduledDose(medication: medication, date: date, log: taken).state(at: before) == .taken)
        #expect(ScheduledDose(medication: medication, date: date, log: skipped).state(at: after) == .skipped)
    }
}
