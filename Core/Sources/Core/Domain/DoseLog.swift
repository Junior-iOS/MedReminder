//
//  DoseLog.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

import Foundation

/// What the user did with a dose.
public enum DoseStatus: String, Codable, CaseIterable, Sendable {
    case taken
    case skipped
}

/// The record of one scheduled dose. There is at most one per
/// medication and scheduled date.
public struct DoseLog: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let medicationID: UUID
    /// The occurrence this log answers, as returned by `Medication.doses(in:)`.
    public let scheduledDate: Date
    public var status: DoseStatus
    public var loggedAt: Date

    public init(
        id: UUID = UUID(),
        medicationID: UUID,
        scheduledDate: Date,
        status: DoseStatus,
        loggedAt: Date = .now
    ) {
        self.id = id
        self.medicationID = medicationID
        self.scheduledDate = scheduledDate
        self.status = status
        self.loggedAt = loggedAt
    }
}
