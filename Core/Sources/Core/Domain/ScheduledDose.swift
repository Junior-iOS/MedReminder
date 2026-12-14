//
//  ScheduledDose.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

import Foundation

/// One dose a medication calls for, with the answer given to it, if any.
public struct ScheduledDose: Identifiable, Hashable, Sendable {
    public enum State: Hashable, Sendable {
        case upcoming
        case overdue
        case taken
        case skipped
    }

    public let medication: Medication
    public let date: Date
    public let log: DoseLog?

    public init(medication: Medication, date: Date, log: DoseLog? = nil) {
        self.medication = medication
        self.date = date
        self.log = log
    }

    public var id: String {
        "\(medication.id.uuidString).\(date.timeIntervalSinceReferenceDate)"
    }

    public func state(at now: Date = .now) -> State {
        switch log?.status {
        case .taken: .taken
        case .skipped: .skipped
        case nil: date <= now ? .overdue : .upcoming
        }
    }

    /// Doses of every medication in `window`, matched to their logs, sorted by time then name.
    public static func list(
        for medications: [Medication],
        logs: [DoseLog],
        in window: DateInterval,
        calendar: Calendar = .current
    ) -> [ScheduledDose] {
        let logsByDose = Dictionary(
            logs.map { (DoseKey(medicationID: $0.medicationID, date: $0.scheduledDate), $0) },
            uniquingKeysWith: { first, _ in first }
        )

        return medications
            .flatMap { medication in
                medication.doses(in: window, calendar: calendar).map { date in
                    ScheduledDose(
                        medication: medication,
                        date: date,
                        log: logsByDose[DoseKey(medicationID: medication.id, date: date)]
                    )
                }
            }
            .sorted { lhs, rhs in
                if lhs.date != rhs.date { return lhs.date < rhs.date }
                return lhs.medication.name.localizedStandardCompare(rhs.medication.name) == .orderedAscending
            }
    }
}

// MARK: - Helpers

private struct DoseKey: Hashable {
    let medicationID: UUID
    let date: Date
}
