//
//  DoseEntity.swift
//  MedReminder
//
//  Created by NJ Development on 15/12/26.
//

import AppIntents
import Core

/// A pending dose, as Siri and Shortcuts list it.
struct DoseEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Dose"
    static let defaultQuery = DoseEntityQuery()

    let dose: UpcomingDose

    var id: String {
        dose.id
    }

    var displayRepresentation: DisplayRepresentation {
        let time = dose.scheduledDate.formatted(date: .omitted, time: .shortened)
        return DisplayRepresentation(
            title: .verbatim(dose.title),
            subtitle: .verbatim(Localizable.string("doseTimeAndDosage", time, dose.dosage))
        )
    }
}

// MARK: - Query

struct DoseEntityQuery: EntityStringQuery {
    /// Siri reads the list aloud, so a short one.
    private static let suggestionLimit = 5

    @Dependency private var doseActions: any DoseActing

    func entities(for identifiers: [DoseEntity.ID]) async throws -> [DoseEntity] {
        Log.intents.notice("DoseEntityQuery by id: \(identifiers.count, privacy: .public)")
        let wanted = Set(identifiers)
        return try await doseActions.pendingDoses(limit: nil)
            .filter { wanted.contains($0.id) }
            .map(DoseEntity.init)
    }

    /// What the user said or typed: a medication or patient name.
    func entities(matching string: String) async throws -> [DoseEntity] {
        Log.intents.notice("DoseEntityQuery by text")
        return try await doseActions.pendingDoses(limit: nil)
            .filter { dose in
                dose.medicationName.localizedStandardContains(string)
                    || (dose.patientName?.localizedStandardContains(string) ?? false)
            }
            .map(DoseEntity.init)
    }

    func suggestedEntities() async throws -> [DoseEntity] {
        Log.intents.notice("DoseEntityQuery suggestions")
        return try await doseActions.pendingDoses(limit: Self.suggestionLimit).map(DoseEntity.init)
    }
}
