//
//  SwiftDataMedicationRepository.swift
//  Persistence
//
//  Created by NJ Development on 13/12/26.
//

import Core
import Foundation
import SwiftData

@ModelActor
public actor SwiftDataMedicationRepository: MedicationRepository {
    // MARK: - MedicationRepository

    public func fetchAll() async throws(PersistenceError) -> [Medication] {
        let descriptor = FetchDescriptor<MedicationEntity>(sortBy: [SortDescriptor(\.name)])
        let entities: [MedicationEntity]
        do {
            entities = try modelContext.fetch(descriptor)
        } catch {
            Log.persistence.error("Medications fetch failed: \(error.localizedDescription, privacy: .public)")
            throw .fetchFailed
        }

        return try entities
            .map { entity throws(PersistenceError) in try entity.toDomain() }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    public func fetch(id: UUID) async throws(PersistenceError) -> Medication {
        try entity(id: id).toDomain()
    }

    public func save(_ medication: Medication) async throws(PersistenceError) {
        let existing: MedicationEntity?
        do {
            existing = try entity(id: medication.id)
        } catch .notFound {
            existing = nil
        }

        if let existing {
            try existing.update(from: medication)
        } else {
            try modelContext.insert(MedicationEntity(medication))
        }
        try saveContext(failure: .saveFailed)
    }

    public func delete(id: UUID) async throws(PersistenceError) {
        let target = try entity(id: id)
        modelContext.delete(target)
        try saveContext(failure: .deleteFailed)
    }

    // MARK: - Helpers

    private func entity(id: UUID) throws(PersistenceError) -> MedicationEntity {
        var descriptor = FetchDescriptor<MedicationEntity>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1

        let result: MedicationEntity?
        do {
            result = try modelContext.fetch(descriptor).first
        } catch {
            Log.persistence.error("Medication fetch failed: \(error.localizedDescription, privacy: .public)")
            throw .fetchFailed
        }
        guard let result else { throw .notFound }
        return result
    }

    private func saveContext(failure: PersistenceError) throws(PersistenceError) {
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            Log.persistence.error("Medication save failed: \(error.localizedDescription, privacy: .public)")
            throw failure
        }
    }
}
