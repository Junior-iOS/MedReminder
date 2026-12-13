//
//  RepositoryMocks.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

#if DEBUG
import Foundation

/// In-memory `MedicationRepository` for previews and ViewModel tests.
public actor MedicationRepositoryMock: MedicationRepository {
    public private(set) var medications: [UUID: Medication]
    /// When set, every call throws it.
    public var error: PersistenceError?

    public init(medications: [Medication] = Medication.mocks, error: PersistenceError? = nil) {
        self.medications = Dictionary(uniqueKeysWithValues: medications.map { ($0.id, $0) })
        self.error = error
    }

    public func setError(_ error: PersistenceError?) {
        self.error = error
    }

    // MARK: - MedicationRepository

    public func fetchAll() async throws(PersistenceError) -> [Medication] {
        if let error { throw error }
        return medications.values.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    public func fetch(id: UUID) async throws(PersistenceError) -> Medication {
        if let error { throw error }
        guard let medication = medications[id] else { throw .notFound }
        return medication
    }

    public func save(_ medication: Medication) async throws(PersistenceError) {
        if let error { throw error }
        medications[medication.id] = medication
    }

    public func delete(id: UUID) async throws(PersistenceError) {
        if let error { throw error }
        guard medications.removeValue(forKey: id) != nil else { throw .notFound }
    }
}

/// In-memory `DoseLogRepository` for previews and ViewModel tests.
/// Unlike the real one, it doesn't check that the medication exists.
public actor DoseLogRepositoryMock: DoseLogRepository {
    public private(set) var logs: [DoseLog]
    /// When set, every call throws it.
    public var error: PersistenceError?

    public init(logs: [DoseLog] = DoseLog.mocks, error: PersistenceError? = nil) {
        self.logs = logs
        self.error = error
    }

    public func setError(_ error: PersistenceError?) {
        self.error = error
    }

    // MARK: - DoseLogRepository

    public func logs(in window: DateInterval) async throws(PersistenceError) -> [DoseLog] {
        if let error { throw error }
        return logs
            .filter { $0.scheduledDate >= window.start && $0.scheduledDate < window.end }
            .sorted { $0.scheduledDate < $1.scheduledDate }
    }

    public func logs(for medicationID: UUID) async throws(PersistenceError) -> [DoseLog] {
        if let error { throw error }
        return logs
            .filter { $0.medicationID == medicationID }
            .sorted { $0.scheduledDate > $1.scheduledDate }
    }

    public func save(_ log: DoseLog) async throws(PersistenceError) {
        if let error { throw error }
        logs.removeAll { $0.medicationID == log.medicationID && $0.scheduledDate == log.scheduledDate }
        logs.append(log)
    }

    public func delete(id: UUID) async throws(PersistenceError) {
        if let error { throw error }
        guard logs.contains(where: { $0.id == id }) else { throw .notFound }
        logs.removeAll { $0.id == id }
    }
}
#endif
