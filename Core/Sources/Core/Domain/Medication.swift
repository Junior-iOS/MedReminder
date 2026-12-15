//
//  Medication.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

import Foundation

/// A medication the user takes, with its schedule and treatment period.
public struct Medication: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    /// Free text, such as "500 mg" or "2 drops".
    public var dosage: String
    public var notes: String?
    /// Who takes it. `nil` when the user doesn't track patients.
    public var patientID: UUID?
    public var schedule: DoseSchedule
    /// Treatment start; also the first dose of an interval schedule.
    public var startDate: Date
    /// Exclusive end of the treatment. `nil` means continuous use.
    public var endDate: Date?
    /// Paused medications keep their history but have no upcoming doses.
    public var isActive: Bool
    public let createdAt: Date

    public init(
        id: UUID = UUID(),
        name: String,
        dosage: String,
        notes: String? = nil,
        patientID: UUID? = nil,
        schedule: DoseSchedule,
        startDate: Date,
        endDate: Date? = nil,
        isActive: Bool = true,
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.dosage = dosage
        self.notes = notes
        self.patientID = patientID
        self.schedule = schedule
        self.startDate = startDate
        self.endDate = endDate
        self.isActive = isActive
        self.createdAt = createdAt
    }

    // MARK: - Doses

    /// Scheduled dose dates in `[window.start, window.end)`, clipped to the treatment period.
    public func doses(in window: DateInterval, calendar: Calendar = .current) -> [Date] {
        guard isActive else { return [] }

        let lower = max(window.start, startDate)
        let upper = min(window.end, endDate ?? .distantFuture)
        return schedule.occurrences(from: lower, to: upper, anchor: startDate, calendar: calendar)
    }

    /// Whether the treatment is over at `date`.
    public func hasEnded(at date: Date = .now) -> Bool {
        guard let endDate else { return false }
        return date >= endDate
    }
}
