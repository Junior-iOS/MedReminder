//
//  SwiftDataPatientRepositoryTests.swift
//  PersistenceTests
//
//  Created by NJ Development on 14/12/26.
//

import Core
import Foundation
@testable import Persistence
import SwiftData
import Testing

struct SwiftDataPatientRepositoryTests {
    private let container = try? ModelContainerFactory.make(inMemory: true)

    private func makeSUT() throws -> (SwiftDataPatientRepository, SwiftDataMedicationRepository) {
        let container = try #require(container)
        return (
            SwiftDataPatientRepository(modelContainer: container),
            SwiftDataMedicationRepository(modelContainer: container)
        )
    }

    private func makeMedication(patientID: UUID?) -> Medication {
        Medication(
            name: "Amoxicilina",
            dosage: "500 mg",
            patientID: patientID,
            schedule: .interval(hours: 8),
            startDate: Date(timeIntervalSince1970: 1_800_000_000)
        )
    }

    @Test
    func save_thenFetchAll_returnsSamePatient() async throws {
        // Given
        let (sut, _) = try makeSUT()
        let patient = Patient(name: "Lucas", color: .green, createdAt: Date(timeIntervalSince1970: 1_800_000_000))

        // When
        try await sut.save(patient)

        // Then
        #expect(try await sut.fetchAll() == [patient])
    }

    @Test
    func save_existingID_updatesInsteadOfDuplicating() async throws {
        // Given
        let (sut, _) = try makeSUT()
        var patient = Patient(name: "Lucas")
        try await sut.save(patient)

        // When
        patient.name = "Lucas Silva"
        patient.color = .purple
        try await sut.save(patient)

        // Then
        #expect(try await sut.fetchAll() == [patient])
    }

    @Test
    func fetchAll_sortsByName() async throws {
        // Given
        let (sut, _) = try makeSUT()
        try await sut.save(Patient(name: "Lucas"))
        try await sut.save(Patient(name: "ana"))

        // When
        let names = try await sut.fetchAll().map(\.name)

        // Then
        #expect(names == ["ana", "Lucas"])
    }

    @Test
    func delete_keepsMedicationsAndClearsTheirPatient() async throws {
        // Given
        let (sut, medications) = try makeSUT()
        let patient = Patient(name: "Lucas")
        let other = Patient(name: "Ana")
        try await sut.save(patient)
        try await sut.save(other)
        let own = makeMedication(patientID: patient.id)
        let others = makeMedication(patientID: other.id)
        try await medications.save(own)
        try await medications.save(others)

        // When
        try await sut.delete(id: patient.id)

        // Then
        #expect(try await sut.fetchAll() == [other])
        #expect(try await medications.fetch(id: own.id).patientID == nil)
        #expect(try await medications.fetch(id: others.id).patientID == other.id)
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
