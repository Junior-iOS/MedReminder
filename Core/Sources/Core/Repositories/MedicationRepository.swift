//
//  MedicationRepository.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

import Foundation

public protocol MedicationRepository: Sendable {
    /// All medications, sorted by name.
    func fetchAll() async throws(PersistenceError) -> [Medication]
    func fetch(id: UUID) async throws(PersistenceError) -> Medication
    /// Inserts or updates by `id`.
    func save(_ medication: Medication) async throws(PersistenceError)
    /// Also deletes the medication's dose logs.
    func delete(id: UUID) async throws(PersistenceError)
}
