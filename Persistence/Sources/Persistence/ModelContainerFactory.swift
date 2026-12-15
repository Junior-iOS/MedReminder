//
//  ModelContainerFactory.swift
//  Persistence
//
//  Created by NJ Development on 13/12/26.
//

import Core
import Foundation
import SwiftData

/// Builds the SwiftData container for the given models.
///
/// `inMemory` is what previews and tests use, so they never touch the
/// user's store on disk.
public enum ModelContainerFactory {
    /// Every model the app stores.
    static var models: [any PersistentModel.Type] {
        [MedicationEntity.self, DoseLogEntity.self, PatientEntity.self]
    }

    /// The app's container, with every model.
    public static func make(inMemory: Bool = false) throws(PersistenceError) -> ModelContainer {
        try make(for: models, inMemory: inMemory)
    }

    public static func make(
        for models: [any PersistentModel.Type],
        inMemory: Bool = false
    ) throws(PersistenceError) -> ModelContainer {
        let schema = Schema(models)
        return try make(schema: schema, configuration: ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory))
    }

    /// The store in the App Group, shared by the app, the widget and Siri.
    ///
    /// Only the app passes `migratingLegacyStore`: the widget can't reach the
    /// app's own container. Falls back to the app's own store when the App
    /// Group is unavailable.
    public static func makeShared(migratingLegacyStore: Bool) throws(PersistenceError) -> ModelContainer {
        guard let url = SharedStore.url() else {
            Log.persistence.error("App Group unavailable, using the target's own store")
            return try make()
        }

        if migratingLegacyStore {
            do {
                if try StoreMigrator.migrate(from: SharedStore.legacyURL, to: url) {
                    Log.persistence.info("Legacy store moved to the App Group")
                }
            } catch {
                // The legacy store stays put, so the next launch tries again.
                Log.persistence.error("Legacy store migration failed: \(error.localizedDescription, privacy: .public)")
            }
        }

        return try make(at: url)
    }

    /// Every model, stored at `url`.
    static func make(at url: URL) throws(PersistenceError) -> ModelContainer {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        } catch {
            Log.persistence.error("Store folder failed: \(error.localizedDescription, privacy: .public)")
            throw .containerFailed
        }

        let schema = Schema(models)
        return try make(schema: schema, configuration: ModelConfiguration(schema: schema, url: url))
    }

    private static func make(schema: Schema, configuration: ModelConfiguration) throws(PersistenceError) -> ModelContainer {
        do {
            return try ModelContainer(for: schema, configurations: configuration)
        } catch {
            Log.persistence.error("ModelContainer failed: \(error.localizedDescription, privacy: .public)")
            throw .containerFailed
        }
    }
}
