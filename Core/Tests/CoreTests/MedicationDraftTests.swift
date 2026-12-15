//
//  MedicationDraftTests.swift
//  CoreTests
//
//  Created by NJ Development on 13/12/26.
//

@testable import Core
import Foundation
import Testing

struct MedicationDraftTests {
    // MARK: - Validation

    @Test
    func validate_reportsFirstProblem() throws {
        let start = try TestCalendar.date(2026, 12, 10, 9)
        var draft = MedicationDraft(startDate: start)

        #expect(throws: MedicationDraftError.missingName) { try draft.validate(calendar: TestCalendar.gmt) }

        draft.name = "  Losartan "
        #expect(throws: MedicationDraftError.missingDosage) { try draft.validate(calendar: TestCalendar.gmt) }

        draft.dosage = "50 mg"
        draft.weekdays = []
        #expect(throws: MedicationDraftError.missingWeekdays) { try draft.validate(calendar: TestCalendar.gmt) }

        draft.weekdays = Weekday.everyDay
        draft.times = []
        #expect(throws: MedicationDraftError.missingTimes) { try draft.validate(calendar: TestCalendar.gmt) }

        draft.scheduleKind = .interval
        draft.intervalHours = 0
        #expect(throws: MedicationDraftError.invalidInterval) { try draft.validate(calendar: TestCalendar.gmt) }

        draft.intervalHours = 8
        draft.hasEndDate = true
        draft.lastDay = try TestCalendar.date(2026, 12, 9)
        #expect(throws: MedicationDraftError.endBeforeStart) { try draft.validate(calendar: TestCalendar.gmt) }

        draft.lastDay = try TestCalendar.date(2026, 12, 10)
        #expect(throws: Never.self) { try draft.validate(calendar: TestCalendar.gmt) }
    }

    // MARK: - makeMedication

    @Test
    func makeMedication_fixedTimes_normalizesFields() throws {
        var draft = try MedicationDraft(startDate: TestCalendar.date(2026, 12, 10, 9, 30))
        draft.name = " Losartan "
        draft.dosage = "50 mg "
        draft.notes = "   "
        draft.times = [TimeOfDay(hour: 20), TimeOfDay(hour: 8), TimeOfDay(hour: 20)]
        draft.weekdays = [.monday]
        draft.hasEndDate = true
        draft.lastDay = try TestCalendar.date(2026, 12, 20, 15)

        let medication = try draft.makeMedication(calendar: TestCalendar.gmt)

        #expect(medication.name == "Losartan")
        #expect(medication.dosage == "50 mg")
        #expect(medication.notes == nil)
        #expect(medication.schedule == .fixedTimes([TimeOfDay(hour: 8), TimeOfDay(hour: 20)], weekdays: [.monday]))
        #expect(try medication.startDate == TestCalendar.date(2026, 12, 10))
        #expect(try medication.endDate == TestCalendar.date(2026, 12, 21))
    }

    @Test
    func makeMedication_interval_keepsFirstDoseTime() throws {
        let start = try TestCalendar.date(2026, 12, 10, 9, 30)
        var draft = MedicationDraft(startDate: start)
        draft.name = "Amoxicillin"
        draft.dosage = "500 mg"
        draft.scheduleKind = .interval
        draft.intervalHours = 8

        let medication = try draft.makeMedication(calendar: TestCalendar.gmt)

        #expect(medication.schedule == .interval(hours: 8))
        #expect(medication.startDate == start)
        #expect(medication.endDate == nil)
    }

    @Test
    func initFromMedication_roundTrips() throws {
        let original = try Medication(
            name: "Losartan",
            dosage: "50 mg",
            notes: "After breakfast",
            patientID: UUID(),
            schedule: .fixedTimes([TimeOfDay(hour: 8)], weekdays: [.monday, .friday]),
            startDate: TestCalendar.date(2026, 12, 10),
            endDate: TestCalendar.date(2026, 12, 21),
            isActive: false,
            createdAt: TestCalendar.date(2026, 12, 1)
        )

        let draft = MedicationDraft(medication: original, calendar: TestCalendar.gmt)
        let rebuilt = try draft.makeMedication(id: original.id, createdAt: original.createdAt, calendar: TestCalendar.gmt)

        #expect(try draft.lastDay == TestCalendar.date(2026, 12, 20))
        #expect(rebuilt == original)
    }

    @Test
    func makeMedication_withoutPatient_leavesPatientIDNil() throws {
        var draft = try MedicationDraft(startDate: TestCalendar.date(2026, 12, 10))
        draft.name = "Losartan"
        draft.dosage = "50 mg"

        let medication = try draft.makeMedication(calendar: TestCalendar.gmt)

        #expect(medication.patientID == nil)
    }
}
