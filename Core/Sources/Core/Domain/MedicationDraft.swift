//
//  MedicationDraft.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

import Foundation

public enum MedicationDraftError: LocalizedError, Equatable {
    case missingName
    case missingDosage
    case invalidInterval
    case missingTimes
    case missingWeekdays
    case endBeforeStart

    public var errorDescription: String? {
        switch self {
        case .missingName: Localizable.string("draftMissingName")
        case .missingDosage: Localizable.string("draftMissingDosage")
        case .invalidInterval: Localizable.string("draftInvalidInterval")
        case .missingTimes: Localizable.string("draftMissingTimes")
        case .missingWeekdays: Localizable.string("draftMissingWeekdays")
        case .endBeforeStart: Localizable.string("draftEndBeforeStart")
        }
    }
}

/// Editable form state of a medication, turned into a `Medication` once valid.
public struct MedicationDraft: Equatable, Sendable {
    public enum ScheduleKind: String, CaseIterable, Identifiable, Sendable {
        case fixedTimes
        case interval

        public var id: Self {
            self
        }
    }

    public static let intervalRange = 1 ... 24

    public var name = ""
    public var dosage = ""
    public var notes = ""
    public var patientID: UUID?
    public var scheduleKind: ScheduleKind = .fixedTimes
    public var intervalHours = 8
    public var times: [TimeOfDay] = [TimeOfDay(hour: 8)]
    public var weekdays: Set<Weekday> = Weekday.everyDay
    /// Fixed times: the first day. Interval: the exact time of the first dose.
    public var startDate: Date
    public var hasEndDate = false
    /// Last day of treatment, inclusive.
    public var lastDay: Date
    public var isActive = true

    public init(startDate: Date = .now) {
        self.startDate = startDate
        lastDay = startDate
    }

    public init(medication: Medication, calendar: Calendar = .current) {
        name = medication.name
        dosage = medication.dosage
        notes = medication.notes ?? ""
        patientID = medication.patientID
        startDate = medication.startDate
        isActive = medication.isActive

        switch medication.schedule {
        case let .interval(hours):
            scheduleKind = .interval
            intervalHours = hours
        case let .fixedTimes(times, weekdays):
            scheduleKind = .fixedTimes
            self.times = times
            self.weekdays = weekdays
        }

        if let endDate = medication.endDate {
            hasEndDate = true
            // `endDate` is exclusive: the last day is the one before it.
            lastDay = calendar.date(byAdding: .day, value: -1, to: endDate) ?? endDate
        } else {
            lastDay = medication.startDate
        }
    }

    // MARK: - Validation

    public func validate(calendar: Calendar = .current) throws(MedicationDraftError) {
        if trimmed(name).isEmpty { throw .missingName }
        if trimmed(dosage).isEmpty { throw .missingDosage }

        switch scheduleKind {
        case .interval:
            if !Self.intervalRange.contains(intervalHours) { throw .invalidInterval }
        case .fixedTimes:
            if times.isEmpty { throw .missingTimes }
            if weekdays.isEmpty { throw .missingWeekdays }
        }

        if hasEndDate, calendar.startOfDay(for: lastDay) < calendar.startOfDay(for: startDate) {
            throw .endBeforeStart
        }
    }

    /// Validates and builds the medication, keeping `id` and `createdAt` when editing.
    public func makeMedication(
        id: UUID = UUID(),
        createdAt: Date = .now,
        calendar: Calendar = .current
    ) throws(MedicationDraftError) -> Medication {
        try validate(calendar: calendar)

        let schedule: DoseSchedule
        let start: Date
        switch scheduleKind {
        case .interval:
            schedule = .interval(hours: intervalHours)
            start = startDate
        case .fixedTimes:
            schedule = .fixedTimes(Array(Set(times)).sorted(), weekdays: weekdays)
            start = calendar.startOfDay(for: startDate)
        }

        let endDate = hasEndDate
            ? calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: lastDay))
            : nil
        let trimmedNotes = trimmed(notes)

        return Medication(
            id: id,
            name: trimmed(name),
            dosage: trimmed(dosage),
            notes: trimmedNotes.isEmpty ? nil : trimmedNotes,
            patientID: patientID,
            schedule: schedule,
            startDate: start,
            endDate: endDate,
            isActive: isActive,
            createdAt: createdAt
        )
    }

    // MARK: - Helpers

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
