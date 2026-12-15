//
//  UpcomingDose.swift
//  Core
//
//  Created by NJ Development on 15/12/26.
//

import Foundation

/// An unanswered dose, flattened with its patient, for surfaces that show a
/// dose outside the app: the widget, Siri and, later, the Watch.
public struct UpcomingDose: Identifiable, Codable, Hashable, Sendable {
    public let medicationID: UUID
    public let medicationName: String
    public let dosage: String
    public let scheduledDate: Date
    public let patientID: UUID?
    public let patientName: String?
    public let patientColor: PatientColor?

    public init(
        medicationID: UUID,
        medicationName: String,
        dosage: String,
        scheduledDate: Date,
        patientID: UUID? = nil,
        patientName: String? = nil,
        patientColor: PatientColor? = nil
    ) {
        self.medicationID = medicationID
        self.medicationName = medicationName
        self.dosage = dosage
        self.scheduledDate = scheduledDate
        self.patientID = patientID
        self.patientName = patientName
        self.patientColor = patientColor
    }

    public init(dose: ScheduledDose, patient: Patient?) {
        self.init(
            medicationID: dose.medication.id,
            medicationName: dose.medication.name,
            dosage: dose.medication.dosage,
            scheduledDate: dose.date,
            patientID: dose.medication.patientID,
            patientName: patient?.name,
            patientColor: patient?.color
        )
    }

    /// Same format as `ScheduledDose.id`, so one dose has one id everywhere.
    public var id: String {
        Self.id(medicationID: medicationID, scheduledDate: scheduledDate)
    }

    /// "Patient · Medication", like the reminder title, or the medication alone.
    public var title: String {
        patientName.map { Localizable.string("reminderTitleWithPatient", $0, medicationName) } ?? medicationName
    }

    public func isOverdue(at now: Date = .now) -> Bool {
        scheduledDate <= now
    }

    // MARK: - Identifier

    private static let separator: Character = "."

    public static func id(medicationID: UUID, scheduledDate: Date) -> String {
        "\(medicationID.uuidString)\(separator)\(scheduledDate.timeIntervalSinceReferenceDate)"
    }

    /// Splits an `id` back into its medication and date; `nil` when malformed.
    public static func parse(id: String) -> (medicationID: UUID, scheduledDate: Date)? {
        guard let index = id.firstIndex(of: separator),
              let medicationID = UUID(uuidString: String(id[..<index])),
              let interval = TimeInterval(id[id.index(after: index)...])
        else { return nil }
        return (medicationID, Date(timeIntervalSinceReferenceDate: interval))
    }
}
