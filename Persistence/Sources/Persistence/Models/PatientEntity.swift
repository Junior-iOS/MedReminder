//
//  PatientEntity.swift
//  Persistence
//
//  Created by NJ Development on 14/12/26.
//

import Core
import Foundation
import SwiftData

@Model
final class PatientEntity {
    @Attribute(.unique) var id: UUID
    var name: String
    /// Raw value of `PatientColor`.
    var colorName: String
    var createdAt: Date

    init(id: UUID, name: String, colorName: String, createdAt: Date) {
        self.id = id
        self.name = name
        self.colorName = colorName
        self.createdAt = createdAt
    }
}

// MARK: - Mapping

extension PatientEntity {
    convenience init(_ patient: Patient) {
        self.init(id: patient.id, name: patient.name, colorName: patient.color.rawValue, createdAt: patient.createdAt)
    }

    func update(from patient: Patient) {
        name = patient.name
        colorName = patient.color.rawValue
    }

    /// An unknown color, from a newer palette, falls back to the default one.
    func toDomain() -> Patient {
        Patient(id: id, name: name, color: PatientColor(rawValue: colorName) ?? .blue, createdAt: createdAt)
    }
}
