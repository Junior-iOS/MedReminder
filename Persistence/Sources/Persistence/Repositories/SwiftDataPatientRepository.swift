//
//  SwiftDataPatientRepository.swift
//  Persistence
//
//  Created by NJ Development on 14/12/26.
//

import Core
import Foundation
import SwiftData

@ModelActor
public actor SwiftDataPatientRepository: PatientRepository {
    // MARK: - PatientRepository

    public func fetchAll() async throws(PersistenceError) -> [Patient] {
        let entities: [PatientEntity]
        do {
            entities = try modelContext.fetch(FetchDescriptor<PatientEntity>())
        } catch {
            Log.persistence.error("Patients fetch failed: \(error.localizedDescription, privacy: .public)")
            throw .fetchFailed
        }

        return entities
            .map { $0.toDomain() }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    public func save(_ patient: Patient) async throws(PersistenceError) {
        if let existing = try entity(id: patient.id) {
            existing.update(from: patient)
        } else {
            modelContext.insert(PatientEntity(patient))
        }
        try saveContext(failure: .saveFailed)
    }

    /// Unlinks the patient's medications in the same save, so none is left
    /// pointing at a patient that no longer exists.
    public func delete(id: UUID) async throws(PersistenceError) {
        guard let target = try entity(id: id) else { throw .notFound }

        let patientID: UUID? = id
        let descriptor = FetchDescriptor<MedicationEntity>(predicate: #Predicate { $0.patientID == patientID })
        do {
            for medication in try modelContext.fetch(descriptor) {
                medication.patientID = nil
            }
        } catch {
            Log.persistence.error("Patient medications fetch failed: \(error.localizedDescription, privacy: .public)")
            throw .deleteFailed
        }

        modelContext.delete(target)
        try saveContext(failure: .deleteFailed)
    }

    // MARK: - Helpers

    private func entity(id: UUID) throws(PersistenceError) -> PatientEntity? {
        var descriptor = FetchDescriptor<PatientEntity>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1

        do {
            return try modelContext.fetch(descriptor).first
        } catch {
            Log.persistence.error("Patient fetch failed: \(error.localizedDescription, privacy: .public)")
            throw .fetchFailed
        }
    }

    private func saveContext(failure: PersistenceError) throws(PersistenceError) {
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            Log.persistence.error("Patient save failed: \(error.localizedDescription, privacy: .public)")
            throw failure
        }
    }
}
