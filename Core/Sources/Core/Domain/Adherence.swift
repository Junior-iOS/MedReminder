//
//  Adherence.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

import Foundation

/// How well a schedule was followed over a period.
public struct Adherence: Equatable, Sendable {
    public let taken: Int
    public let skipped: Int
    /// Past doses with no log.
    public let missed: Int

    public init(taken: Int, skipped: Int, missed: Int) {
        self.taken = taken
        self.skipped = skipped
        self.missed = missed
    }

    public var total: Int {
        taken + skipped + missed
    }

    /// Share of doses taken, from 0 to 1. `nil` when no dose was due.
    public var rate: Double? {
        guard total > 0 else { return nil }
        return Double(taken) / Double(total)
    }

    // MARK: - Calculation

    /// Counts only doses due before `now`; logs for dates the schedule
    /// no longer produces (it was edited) are ignored.
    public static func calculate(
        for medication: Medication,
        logs: [DoseLog],
        in window: DateInterval,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> Adherence {
        guard now > window.start else { return Adherence(taken: 0, skipped: 0, missed: 0) }

        let pastWindow = DateInterval(start: window.start, end: min(window.end, now))
        let due = Set(medication.doses(in: pastWindow, calendar: calendar))
        let statuses = Dictionary(
            logs
                .filter { $0.medicationID == medication.id && due.contains($0.scheduledDate) }
                .map { ($0.scheduledDate, $0.status) },
            uniquingKeysWith: { _, latest in latest }
        )

        let taken = statuses.values.count(where: { $0 == .taken })
        let skipped = statuses.values.count(where: { $0 == .skipped })
        return Adherence(taken: taken, skipped: skipped, missed: due.count - taken - skipped)
    }
}
