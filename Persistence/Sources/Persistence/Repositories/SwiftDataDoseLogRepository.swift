//
//  SwiftDataDoseLogRepository.swift
//  Persistence
//
//  Created by NJ Development on 13/12/26.
//

import Core
import Foundation
import SwiftData

@ModelActor
public actor SwiftDataDoseLogRepository: DoseLogRepository {
    // MARK: - DoseLogRepository

    public func logs(in window: DateInterval) async throws(PersistenceError) -> [DoseLog] {
        let start = window.start
        let end = window.end
        let descriptor = FetchDescriptor<DoseLogEntity>(
            predicate: #Predicate { $0.scheduledDate >= start && $0.scheduledDate < end },
            sortBy: [SortDescriptor(\.scheduledDate)]
        )
        return try fetch(descriptor)
    }

    public func logs(for medicationID: UUID) async throws(PersistenceError) -> [DoseLog] {
        let descriptor = FetchDescriptor<DoseLogEntity>(
            predicate: #Predicate { $0.medicationID == medicationID },
            sortBy: [SortDescriptor(\.scheduledDate, order: .reverse)]
        )
        return try fetch(descriptor)
    }

    public func save(_ log: DoseLog) async throws(PersistenceError) {
        let medicationID = log.medicationID
        let scheduledDate = log.scheduledDate

        var medicationDescriptor = FetchDescriptor<MedicationEntity>(predicate: #Predicate { $0.id == medicationID })
        medicationDescriptor.fetchLimit = 1
        let sameDose = FetchDescriptor<DoseLogEntity>(
            predicate: #Predicate { $0.medicationID == medicationID && $0.scheduledDate == scheduledDate }
        )

        do {
            guard let medication = try modelContext.fetch(medicationDescriptor).first else { throw PersistenceError.notFound }
            // One log per dose: answering it again replaces the previous answer.
            try modelContext.fetch(sameDose).forEach { modelContext.delete($0) }

            let entity = DoseLogEntity(log)
            modelContext.insert(entity)
            entity.medication = medication
            try modelContext.save()
        } catch let error as PersistenceError {
            modelContext.rollback()
            throw error
        } catch {
            modelContext.rollback()
            Log.persistence.error("Dose log save failed: \(error.localizedDescription, privacy: .public)")
            throw .saveFailed
        }
    }

    public func delete(id: UUID) async throws(PersistenceError) {
        var descriptor = FetchDescriptor<DoseLogEntity>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1

        do {
            guard let entity = try modelContext.fetch(descriptor).first else { throw PersistenceError.notFound }
            modelContext.delete(entity)
            try modelContext.save()
        } catch let error as PersistenceError {
            throw error
        } catch {
            modelContext.rollback()
            Log.persistence.error("Dose log delete failed: \(error.localizedDescription, privacy: .public)")
            throw .deleteFailed
        }
    }

    // MARK: - Helpers

    private func fetch(_ descriptor: FetchDescriptor<DoseLogEntity>) throws(PersistenceError) -> [DoseLog] {
        let entities: [DoseLogEntity]
        do {
            entities = try modelContext.fetch(descriptor)
        } catch {
            Log.persistence.error("Dose logs fetch failed: \(error.localizedDescription, privacy: .public)")
            throw .fetchFailed
        }
        return try entities.map { entity throws(PersistenceError) in try entity.toDomain() }
    }
}
