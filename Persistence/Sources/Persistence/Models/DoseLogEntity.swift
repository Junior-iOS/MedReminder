//
//  DoseLogEntity.swift
//  Persistence
//
//  Created by NJ Development on 13/12/26.
//

import Core
import Foundation
import SwiftData

@Model
final class DoseLogEntity {
    @Attribute(.unique) var id: UUID
    /// Duplicates `medication.id` so predicates don't traverse an optional relationship.
    var medicationID: UUID
    var scheduledDate: Date
    var statusRaw: String
    var loggedAt: Date
    var medication: MedicationEntity?

    init(id: UUID, medicationID: UUID, scheduledDate: Date, statusRaw: String, loggedAt: Date) {
        self.id = id
        self.medicationID = medicationID
        self.scheduledDate = scheduledDate
        self.statusRaw = statusRaw
        self.loggedAt = loggedAt
    }
}

// MARK: - Mapping

extension DoseLogEntity {
    convenience init(_ log: DoseLog) {
        self.init(
            id: log.id,
            medicationID: log.medicationID,
            scheduledDate: log.scheduledDate,
            statusRaw: log.status.rawValue,
            loggedAt: log.loggedAt
        )
    }

    func toDomain() throws(PersistenceError) -> DoseLog {
        guard let status = DoseStatus(rawValue: statusRaw) else {
            Log.persistence.error("Unknown dose status: \(self.statusRaw, privacy: .public)")
            throw .fetchFailed
        }
        return DoseLog(
            id: id,
            medicationID: medicationID,
            scheduledDate: scheduledDate,
            status: status,
            loggedAt: loggedAt
        )
    }
}
