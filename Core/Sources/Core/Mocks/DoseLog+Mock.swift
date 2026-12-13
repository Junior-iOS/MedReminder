//
//  DoseLog+Mock.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

#if DEBUG
import Foundation

public extension DoseLog {
    /// Yesterday's doses of `Medication.mock`: morning taken, evening skipped.
    static let mock = DoseLog(
        medicationID: Medication.mock.id,
        scheduledDate: yesterday(hour: 8),
        status: .taken,
        loggedAt: yesterday(hour: 8).addingTimeInterval(5 * 60)
    )

    static let mock2 = DoseLog(
        medicationID: Medication.mock.id,
        scheduledDate: yesterday(hour: 20),
        status: .skipped,
        loggedAt: yesterday(hour: 21)
    )

    static let mocks: [DoseLog] = [.mock, .mock2]

    private static func yesterday(hour: Int) -> Date {
        let today = Calendar.current.startOfDay(for: .now)
        return today.addingTimeInterval(TimeInterval(hour * 3600 - 86400))
    }
}
#endif
