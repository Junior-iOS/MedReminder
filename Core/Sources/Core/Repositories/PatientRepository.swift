//
//  PatientRepository.swift
//  Core
//
//  Created by NJ Development on 14/12/26.
//

import Foundation

public protocol PatientRepository: Sendable {
    /// All patients, sorted by name.
    func fetchAll() async throws(PersistenceError) -> [Patient]
    /// Inserts or updates by `id`.
    func save(_ patient: Patient) async throws(PersistenceError)
    /// Keeps the patient's medications, clearing their `patientID`.
    func delete(id: UUID) async throws(PersistenceError)
}
