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
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)

        do {
            return try ModelContainer(for: schema, configurations: configuration)
        } catch {
            Log.persistence.error("ModelContainer failed: \(error.localizedDescription, privacy: .public)")
            throw .containerFailed
        }
    }
}
