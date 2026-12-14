//
//  FileProfileRepositoryTests.swift
//  PersistenceTests
//
//  Created by NJ Development on 14/12/26.
//

import Core
@testable import Persistence
import Foundation
import Testing

struct FileProfileRepositoryTests {
    private let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)

    @Test
    func fetch_withoutSavedProfile_returnsEmpty() async throws {
        let repository = FileProfileRepository(directory: directory)

        #expect(try await repository.fetch() == Profile())
    }

    @Test
    func save_thenFetch_roundTrips() async throws {
        let repository = FileProfileRepository(directory: directory)
        let profile = Profile(name: "Maria", photoData: Data([0xFF, 0xD8, 0xFF]))

        try await repository.save(profile)

        #expect(try await FileProfileRepository(directory: directory).fetch() == profile)
        try? FileManager.default.removeItem(at: directory)
    }
}
