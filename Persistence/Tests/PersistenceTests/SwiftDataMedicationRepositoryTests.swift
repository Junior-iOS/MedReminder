//
//  SwiftDataMedicationRepositoryTests.swift
//  PersistenceTests
//
//  Created by NJ Development on 13/12/26.
//

import Core
@testable import Persistence
import Foundation
import SwiftData
import Testing

struct SwiftDataMedicationRepositoryTests {
    private let container = try? ModelContainerFactory.make(inMemory: true)

    private func makeSUT() throws -> (SwiftDataMedicationRepository, SwiftDataDoseLogRepository) {
        let container = try #require(container)
        return (
            SwiftDataMedicationRepository(modelContainer: container),
            SwiftDataDoseLogRepository(modelContainer: container)
        )
    }

    private func makeMedication(name: String = "Losartana") -> Medication {
        Medication(
            name: name,
            dosage: "50 mg",
            patientID: UUID(),
            schedule: .fixedTimes([TimeOfDay(hour: 8)], weekdays: [.monday]),
            startDate: Date(timeIntervalSince1970: 1_800_000_000),
            endDate: Date(timeIntervalSince1970: 1_810_000_000)
        )
    }

    @Test
    func save_thenFetch_returnsSameMedication() async throws {
        // Given
        let (sut, _) = try makeSUT()
        let medication = makeMedication()

        // When
        try await sut.save(medication)

        // Then
        #expect(try await sut.fetch(id: medication.id) == medication)
    }

    @Test
    func save_existingID_updatesInsteadOfDuplicating() async throws {
        // Given
        let (sut, _) = try makeSUT()
        var medication = makeMedication()
        try await sut.save(medication)

        // When
        medication.dosage = "100 mg"
        medication.schedule = .interval(hours: 12)
        try await sut.save(medication)

        // Then
        #expect(try await sut.fetchAll() == [medication])
    }

    @Test
    func fetchAll_sortsByName() async throws {
        // Given
        let (sut, _) = try makeSUT()
        try await sut.save(makeMedication(name: "Vitamina D"))
        try await sut.save(makeMedication(name: "amoxicilina"))

        // When
        let names = try await sut.fetchAll().map(\.name)

        // Then
        #expect(names == ["amoxicilina", "Vitamina D"])
    }

    @Test
    func fetch_unknownID_throwsNotFound() async throws {
        // Given
        let (sut, _) = try makeSUT()

        // Then
        await #expect(throws: PersistenceError.notFound) {
            try await sut.fetch(id: UUID())
        }
    }

    @Test
    func delete_removesMedicationAndItsLogs() async throws {
        // Given
        let (sut, logs) = try makeSUT()
        let medication = makeMedication()
        try await sut.save(medication)
        try await logs.save(DoseLog(medicationID: medication.id, scheduledDate: medication.startDate, status: .taken))

        // When
        try await sut.delete(id: medication.id)

        // Then
        #expect(try await sut.fetchAll().isEmpty)
        #expect(try await logs.logs(for: medication.id).isEmpty)
    }

    @Test
    func delete_unknownID_throwsNotFound() async throws {
        // Given
        let (sut, _) = try makeSUT()

        // Then
        await #expect(throws: PersistenceError.notFound) {
            try await sut.delete(id: UUID())
        }
    }
}
