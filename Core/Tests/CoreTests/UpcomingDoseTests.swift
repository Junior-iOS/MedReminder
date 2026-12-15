//
//  UpcomingDoseTests.swift
//  CoreTests
//
//  Created by NJ Development on 15/12/26.
//

@testable import Core
import Foundation
import Testing

struct UpcomingDoseTests {
    @Test
    func id_matchesScheduledDoseAndRoundTrips() throws {
        let medication = try Medication(name: "A", dosage: "1", schedule: .interval(hours: 8), startDate: TestCalendar.date(2026, 12, 1))
        let date = try TestCalendar.date(2026, 12, 2, 8, 30)
        let dose = UpcomingDose(dose: ScheduledDose(medication: medication, date: date), patient: nil)

        #expect(dose.id == ScheduledDose(medication: medication, date: date).id)

        let parsed = try #require(UpcomingDose.parse(id: dose.id))
        #expect(parsed.medicationID == medication.id)
        #expect(parsed.scheduledDate == date)
    }

    @Test(arguments: ["", "not-a-uuid.123", "\(UUID().uuidString).abc", UUID().uuidString])
    func parse_rejectsMalformedIDs(id: String) {
        #expect(UpcomingDose.parse(id: id) == nil)
    }

    @Test
    func init_copiesPatientNameAndColor() throws {
        let patient = Patient(name: "Ana", color: .teal)
        let medication = try Medication(name: "A", dosage: "5 ml", patientID: patient.id, schedule: .interval(hours: 8), startDate: TestCalendar.date(2026, 12, 1))

        let dose = try UpcomingDose(dose: ScheduledDose(medication: medication, date: TestCalendar.date(2026, 12, 2)), patient: patient)

        #expect(dose.patientID == patient.id)
        #expect(dose.patientName == "Ana")
        #expect(dose.patientColor == .teal)
        #expect(dose.dosage == "5 ml")
    }

    @Test
    func isOverdue_fromTheScheduledInstantOn() throws {
        let date = try TestCalendar.date(2026, 12, 2, 8)
        let dose = UpcomingDose(medicationID: UUID(), medicationName: "A", dosage: "1", scheduledDate: date)

        #expect(!dose.isOverdue(at: date.addingTimeInterval(-1)))
        #expect(dose.isOverdue(at: date))
    }
}
