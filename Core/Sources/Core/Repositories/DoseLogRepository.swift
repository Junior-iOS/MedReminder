//
//  DoseLogRepository.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

import Foundation

public protocol DoseLogRepository: Sendable {
    /// Logs of every medication whose scheduled date is in `[start, end)`, oldest first.
    func logs(in window: DateInterval) async throws(PersistenceError) -> [DoseLog]
    /// The whole history of one medication, newest first.
    func logs(for medicationID: UUID) async throws(PersistenceError) -> [DoseLog]
    /// Inserts, or replaces the log with the same medication and scheduled date.
    /// Throws `.notFound` when the medication doesn't exist.
    func save(_ log: DoseLog) async throws(PersistenceError)
    func delete(id: UUID) async throws(PersistenceError)
}
