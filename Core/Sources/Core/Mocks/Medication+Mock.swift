//
//  Medication+Mock.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

#if DEBUG
import Foundation

public extension Medication {
    /// Fixed times, every day, continuous use.
    static let mock = Medication(
        name: "Losartana",
        dosage: "50 mg",
        notes: "After breakfast",
        schedule: .fixedTimes([TimeOfDay(hour: 8), TimeOfDay(hour: 20)], weekdays: Weekday.everyDay),
        startDate: Calendar.current.startOfDay(for: .now).addingTimeInterval(-7 * 86400)
    )

    /// Every 8 hours, 10-day treatment.
    static let mock2 = Medication(
        name: "Amoxicilina",
        dosage: "500 mg",
        patientID: Patient.mock.id,
        schedule: .interval(hours: 8),
        startDate: Calendar.current.startOfDay(for: .now).addingTimeInterval(-2 * 86400 + 7 * 3600),
        endDate: Calendar.current.startOfDay(for: .now).addingTimeInterval(8 * 86400)
    )

    /// Weekdays only, paused.
    static let mock3 = Medication(
        name: "Vitamina D",
        dosage: "2 drops",
        patientID: Patient.mock2.id,
        schedule: .fixedTimes([TimeOfDay(hour: 12, minute: 30)], weekdays: [.monday, .wednesday, .friday]),
        startDate: Calendar.current.startOfDay(for: .now).addingTimeInterval(-30 * 86400),
        isActive: false
    )

    /// Wraps to two lines, for layout checks.
    static let longNameMock = Medication(
        name: "Besilato De Levanlodipino",
        dosage: "10 mg",
        schedule: .fixedTimes([TimeOfDay(hour: 20)], weekdays: Weekday.everyDay),
        startDate: Calendar.current.startOfDay(for: .now)
    )

    static let mocks: [Medication] = [.mock, .mock2, .mock3]
}
#endif
