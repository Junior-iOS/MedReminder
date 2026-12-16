//
//  PatientEntity.swift
//  MedReminderWidgets
//
//  Created by NJ Development on 15/12/26.
//

import AppIntents
import Core
import Foundation

/// A patient to pick in the widget's settings.
struct PatientEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Patient"
    static let defaultQuery = PatientEntityQuery()

    let id: UUID
    let name: String

    init(patient: Patient) {
        id = patient.id
        name = patient.name
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: .verbatim(name))
    }
}

// MARK: - Query

struct PatientEntityQuery: EntityQuery {
    @Dependency private var patients: any PatientRepository

    func entities(for identifiers: [PatientEntity.ID]) async throws -> [PatientEntity] {
        let wanted = Set(identifiers)
        return try await patients.fetchAll()
            .filter { wanted.contains($0.id) }
            .map(PatientEntity.init)
    }

    func suggestedEntities() async throws -> [PatientEntity] {
        try await patients.fetchAll().map(PatientEntity.init)
    }
}

// MARK: - Configuration

struct NextDoseConfigurationIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Next Dose"
    static let description = IntentDescription("See your next dose and mark it as taken.")

    /// Empty shows every patient, like the app's "All" filter.
    @Parameter(title: "Patient")
    var patient: PatientEntity?
}
