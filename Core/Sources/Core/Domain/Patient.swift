//
//  Patient.swift
//  Core
//
//  Created by NJ Development on 14/12/26.
//

import Foundation

/// A person whose medications the user manages, such as themself or a child.
public struct Patient: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public var color: PatientColor
    public let createdAt: Date

    public init(id: UUID = UUID(), name: String, color: PatientColor = .blue, createdAt: Date = .now) {
        self.id = id
        self.name = name
        self.color = color
        self.createdAt = createdAt
    }

    // MARK: - Validation

    /// The trimmed name, or `.missingName` when there is nothing left.
    public static func validatedName(_ name: String) throws(PatientError) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { throw .missingName }
        return trimmed
    }
}

// MARK: - PatientColor

/// Closed palette, so every patient stays readable in light and dark mode.
public enum PatientColor: String, CaseIterable, Codable, Identifiable, Sendable {
    case blue
    case teal
    case green
    case yellow
    case orange
    case red
    case pink
    case purple

    public var id: Self {
        self
    }

    public var title: String {
        switch self {
        case .blue: Localizable.string("patientColorBlue")
        case .teal: Localizable.string("patientColorTeal")
        case .green: Localizable.string("patientColorGreen")
        case .yellow: Localizable.string("patientColorYellow")
        case .orange: Localizable.string("patientColorOrange")
        case .red: Localizable.string("patientColorRed")
        case .pink: Localizable.string("patientColorPink")
        case .purple: Localizable.string("patientColorPurple")
        }
    }

    /// The first color no patient uses yet, so new patients tell apart by default.
    public static func next(after used: [PatientColor]) -> PatientColor {
        allCases.first { !used.contains($0) } ?? allCases[used.count % allCases.count]
    }
}

// MARK: - PatientError

public enum PatientError: LocalizedError, Equatable {
    case missingName

    public var errorDescription: String? {
        switch self {
        case .missingName: Localizable.string("patientMissingName")
        }
    }
}

// MARK: - PatientFilter

/// Which patient's medications a list shows.
public enum PatientFilter: Hashable, Sendable {
    case all
    case patient(UUID)

    public func includes(_ medication: Medication) -> Bool {
        switch self {
        case .all: true
        case let .patient(id): medication.patientID == id
        }
    }

    /// Falls back to `.all` once the filter can't apply: the patient was
    /// deleted, or there are too few patients for the filter to show.
    public func normalized(for patients: [Patient]) -> PatientFilter {
        guard patients.count >= Self.minimumPatients else { return .all }
        switch self {
        case .all:
            return .all
        case let .patient(id):
            return patients.contains { $0.id == id } ? self : .all
        }
    }

    /// The filter only makes sense with two or more patients.
    public static let minimumPatients = 2

    // MARK: - Storage

    private static let allStorageValue = "all"

    /// Plain text, to keep the selection in `UserDefaults`.
    public var storageValue: String {
        switch self {
        case .all: Self.allStorageValue
        case let .patient(id): id.uuidString
        }
    }

    /// `.all` for a missing or unreadable value.
    public init(storageValue: String?) {
        if let storageValue, let id = UUID(uuidString: storageValue) {
            self = .patient(id)
        } else {
            self = .all
        }
    }
}
