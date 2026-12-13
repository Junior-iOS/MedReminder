//
//  SwiftDataDoseLogRepositoryTests.swift
//  PersistenceTests
//
//  Created by NJ Development on 13/12/26.
//

import Core
@testable import Persistence
import Foundation
import SwiftData
import Testing

struct SwiftDataDoseLogRepositoryTests {
    private let container = try? ModelContainerFactory.make(inMemory: true)
    private let day = Date(timeIntervalSince1970: 1_800_000_000)

    /// Repository with one saved medication.
    private func makeSUT() async throws -> (SwiftDataDoseLogRepository, Medication) {
        let container = try #require(container)
        let medication = Medication(name: "A", dosage: "1", schedule: .interval(hours: 8), startDate: day)
        try await SwiftDataMedicationRepository(modelContainer: container).save(medication)
        return (SwiftDataDoseLogRepository(modelContainer: container), medication)
    }

    @Test
    func save_sameDoseTwice_keepsOnlyLatestAnswer() async throws {
        // Given
        let (sut, medication) = try await makeSUT()
        try await sut.save(DoseLog(medicationID: medication.id, scheduledDate: day, status: .skipped))

        // When
        let latest = DoseLog(medicationID: medication.id, scheduledDate: day, status: .taken)
        try await sut.save(latest)

        // Then
        #expect(try await sut.logs(for: medication.id) == [latest])
    }

    @Test
    func save_unknownMedication_throwsNotFound() async throws {
        // Given
        let (sut, _) = try await makeSUT()

        // Then
        await #expect(throws: PersistenceError.notFound) {
            try await sut.save(DoseLog(medicationID: UUID(), scheduledDate: day, status: .taken))
        }
    }

    @Test
    func logsInWindow_returnsHalfOpenRangeOldestFirst() async throws {
        // Given
        let (sut, medication) = try await makeSUT()
        let dates = [0, 8, 16, 24].map { day.addingTimeInterval(TimeInterval($0) * 3600) }
        for date in dates.reversed() {
            try await sut.save(DoseLog(medicationID: medication.id, scheduledDate: date, status: .taken))
        }

        // When
        let logs = try await sut.logs(in: DateInterval(start: day, duration: 86400))

        // Then
        #expect(logs.map(\.scheduledDate) == Array(dates.prefix(3)))
    }

    @Test
    func logsForMedication_returnsNewestFirst() async throws {
        // Given
        let (sut, medication) = try await makeSUT()
        let older = DoseLog(medicationID: medication.id, scheduledDate: day, status: .taken)
        let newer = DoseLog(medicationID: medication.id, scheduledDate: day.addingTimeInterval(8 * 3600), status: .skipped)
        try await sut.save(older)
        try await sut.save(newer)

        // When
        let logs = try await sut.logs(for: medication.id)

        // Then
        #expect(logs == [newer, older])
    }

    @Test
    func delete_removesLog() async throws {
        // Given
        let (sut, medication) = try await makeSUT()
        let log = DoseLog(medicationID: medication.id, scheduledDate: day, status: .taken)
        try await sut.save(log)

        // When
        try await sut.delete(id: log.id)

        // Then
        #expect(try await sut.logs(for: medication.id).isEmpty)
    }
}
