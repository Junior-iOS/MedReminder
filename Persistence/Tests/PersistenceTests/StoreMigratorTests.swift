//
//  StoreMigratorTests.swift
//  PersistenceTests
//
//  Created by NJ Development on 15/12/26.
//

import Foundation
@testable import Persistence
import Testing

struct StoreMigratorTests {
    private let root: URL
    private let source: URL
    private let destination: URL
    private let fileManager = FileManager.default

    init() throws {
        root = fileManager.temporaryDirectory.appending(path: "StoreMigratorTests-\(UUID().uuidString)")
        source = root.appending(path: "legacy/default.store")
        destination = root.appending(path: "group/Library/Application Support/default.store")
        try fileManager.createDirectory(at: source.deletingLastPathComponent(), withIntermediateDirectories: true)
    }

    // MARK: - Helpers

    private func write(_ text: String, to url: URL, suffix: String = "") throws {
        try fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: StoreMigrator.sibling(of: url, suffix: suffix))
    }

    private func read(_ url: URL, suffix: String = "") throws -> String {
        try String(decoding: Data(contentsOf: StoreMigrator.sibling(of: url, suffix: suffix)), as: UTF8.self)
    }

    private func exists(_ url: URL, suffix: String = "") -> Bool {
        fileManager.fileExists(atPath: StoreMigrator.sibling(of: url, suffix: suffix).path(percentEncoded: false))
    }

    // MARK: - Tests

    @Test
    func migrate_withoutLegacyStore_doesNothing() throws {
        defer { try? fileManager.removeItem(at: root) }
        #expect(try StoreMigrator.migrate(from: source, to: destination) == false)
        #expect(!exists(destination))
    }

    @Test
    func migrate_movesStoreAndSideFiles() throws {
        defer { try? fileManager.removeItem(at: root) }
        for suffix in StoreMigrator.fileSuffixes {
            try write("legacy\(suffix)", to: source, suffix: suffix)
        }

        #expect(try StoreMigrator.migrate(from: source, to: destination))

        for suffix in StoreMigrator.fileSuffixes {
            #expect(!exists(source, suffix: suffix))
            #expect(try read(destination, suffix: suffix) == "legacy\(suffix)")
        }
    }

    @Test
    func migrate_replacesStoreCreatedBeforeMigration_andDropsItsStaleWAL() throws {
        defer { try? fileManager.removeItem(at: root) }
        try write("legacy", to: source)
        try write("empty", to: destination)
        try write("stale", to: destination, suffix: "-wal")

        #expect(try StoreMigrator.migrate(from: source, to: destination))

        #expect(try read(destination) == "legacy")
        #expect(!exists(destination, suffix: "-wal"))
    }

    @Test
    func migrate_runsOnlyOnce() throws {
        defer { try? fileManager.removeItem(at: root) }
        try write("legacy", to: source)

        #expect(try StoreMigrator.migrate(from: source, to: destination))
        #expect(try StoreMigrator.migrate(from: source, to: destination) == false)
        #expect(try read(destination) == "legacy")
    }

    @Test
    func makeAtURL_createsFolderAndOpensStore() throws {
        defer { try? fileManager.removeItem(at: root) }

        _ = try ModelContainerFactory.make(at: destination)

        #expect(fileManager.fileExists(atPath: destination.deletingLastPathComponent().path(percentEncoded: false)))
    }
}
