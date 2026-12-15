//
//  MedicationEntity.swift
//  Persistence
//
//  Created by NJ Development on 13/12/26.
//

import Core
import Foundation
import SwiftData

@Model
final class MedicationEntity {
    @Attribute(.unique) var id: UUID
    var name: String
    var dosage: String
    var notes: String?
    /// Optional, so stores from before patients existed migrate without a plan.
    var patientID: UUID?
    /// JSON of `DoseSchedule`: SwiftData can't reliably store enums with associated values.
    var scheduleData: Data
    var startDate: Date
    var endDate: Date?
    var isActive: Bool
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \DoseLogEntity.medication)
    var logs: [DoseLogEntity] = []

    init(
        id: UUID,
        name: String,
        dosage: String,
        notes: String?,
        patientID: UUID?,
        scheduleData: Data,
        startDate: Date,
        endDate: Date?,
        isActive: Bool,
        createdAt: Date
    ) {
        self.id = id
        self.name = name
        self.dosage = dosage
        self.notes = notes
        self.patientID = patientID
        self.scheduleData = scheduleData
        self.startDate = startDate
        self.endDate = endDate
        self.isActive = isActive
        self.createdAt = createdAt
    }
}

// MARK: - Mapping

extension MedicationEntity {
    convenience init(_ medication: Medication) throws(PersistenceError) {
        try self.init(
            id: medication.id,
            name: medication.name,
            dosage: medication.dosage,
            notes: medication.notes,
            patientID: medication.patientID,
            scheduleData: Self.encode(medication.schedule),
            startDate: medication.startDate,
            endDate: medication.endDate,
            isActive: medication.isActive,
            createdAt: medication.createdAt
        )
    }

    func update(from medication: Medication) throws(PersistenceError) {
        name = medication.name
        dosage = medication.dosage
        notes = medication.notes
        patientID = medication.patientID
        scheduleData = try Self.encode(medication.schedule)
        startDate = medication.startDate
        endDate = medication.endDate
        isActive = medication.isActive
    }

    func toDomain() throws(PersistenceError) -> Medication {
        let schedule: DoseSchedule
        do {
            schedule = try JSONDecoder().decode(DoseSchedule.self, from: scheduleData)
        } catch {
            Log.persistence.error("Schedule decode failed: \(error.localizedDescription, privacy: .public)")
            throw .fetchFailed
        }

        return Medication(
            id: id,
            name: name,
            dosage: dosage,
            notes: notes,
            patientID: patientID,
            schedule: schedule,
            startDate: startDate,
            endDate: endDate,
            isActive: isActive,
            createdAt: createdAt
        )
    }

    private static func encode(_ schedule: DoseSchedule) throws(PersistenceError) -> Data {
        do {
            return try JSONEncoder().encode(schedule)
        } catch {
            Log.persistence.error("Schedule encode failed: \(error.localizedDescription, privacy: .public)")
            throw .saveFailed
        }
    }
}
