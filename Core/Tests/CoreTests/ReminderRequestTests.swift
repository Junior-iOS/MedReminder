//
//  ReminderRequestTests.swift
//  CoreTests
//
//  Created by NJ Development on 13/12/26.
//

@testable import Core
import Foundation
import Testing

struct ReminderRequestTests {
    @Test
    func userInfo_roundTripsExactly() {
        // Given — a date with fractional seconds, as from a form's `Date.now`
        let scheduled = Date(timeIntervalSinceReferenceDate: 819_000_000.123_456)
        let request = ReminderRequest(
            kind: .snooze,
            medicationID: UUID(),
            scheduledDate: scheduled,
            fireDate: scheduled.addingTimeInterval(600),
            title: "A",
            body: "B"
        )

        // When
        let rebuilt = ReminderRequest(title: "A", body: "B", userInfo: request.userInfo)

        // Then
        #expect(rebuilt == request)
    }

    @Test
    func init_withForeignUserInfo_returnsNil() {
        // When
        let request = ReminderRequest(title: "A", body: "B", userInfo: ["other": "value"])

        // Then
        #expect(request == nil)
    }

    @Test
    func id_isStablePerDoseAndKind() {
        // Given
        let medicationID = UUID()
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let dose = ReminderRequest(kind: .dose, medicationID: medicationID, scheduledDate: date, fireDate: date, title: "A", body: "B")
        let renamed = ReminderRequest(kind: .dose, medicationID: medicationID, scheduledDate: date, fireDate: date, title: "C", body: "D")
        let snooze = ReminderRequest(kind: .snooze, medicationID: medicationID, scheduledDate: date, fireDate: date, title: "A", body: "B")

        // Then
        #expect(dose.id == renamed.id)
        #expect(dose.id != snooze.id)
    }
}
