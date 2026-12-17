//
//  ReminderRequest.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

import Foundation

/// A local notification for one dose, independent of `UserNotifications`.
public struct ReminderRequest: Hashable, Sendable {
    public enum Kind: String, Sendable {
        /// The dose at its scheduled time.
        case dose
        /// The same dose again, after the user snoozed it.
        case snooze
    }

    public static let categoryIdentifier = "DOSE_REMINDER"

    public let kind: Kind
    public let medicationID: UUID
    /// The occurrence this reminder is about, as returned by `Medication.doses(in:)`.
    public let scheduledDate: Date
    public let fireDate: Date
    public let title: String
    public let body: String
    /// App icon badge set when the notification fires; `nil` leaves it as is.
    public let badge: Int?

    public init(
        kind: Kind,
        medicationID: UUID,
        scheduledDate: Date,
        fireDate: Date,
        title: String,
        body: String,
        badge: Int? = nil
    ) {
        self.kind = kind
        self.medicationID = medicationID
        self.scheduledDate = scheduledDate
        self.fireDate = fireDate
        self.title = title
        self.body = body
        self.badge = badge
    }

    /// The same request with another badge.
    func badged(_ count: Int) -> ReminderRequest {
        ReminderRequest(
            kind: kind,
            medicationID: medicationID,
            scheduledDate: scheduledDate,
            fireDate: fireDate,
            title: title,
            body: body,
            badge: count
        )
    }

    /// Deterministic, so the same dose always maps to the same notification
    /// and rescheduling replaces it instead of duplicating it.
    public var id: String {
        Self.id(kind: kind, medicationID: medicationID, scheduledDate: scheduledDate)
    }

    static func id(kind: Kind, medicationID: UUID, scheduledDate: Date) -> String {
        "\(kind.rawValue).\(medicationID.uuidString).\(Int(scheduledDate.timeIntervalSince1970))"
    }

    // MARK: - User info

    private enum Key {
        static let kind = "kind"
        static let medicationID = "medicationID"
        static let scheduledDate = "scheduledDate"
        static let fireDate = "fireDate"
    }

    /// Dates go as `Double` text, which round-trips exactly, so a dose
    /// logged from the notification matches the scheduled occurrence.
    public var userInfo: [String: String] {
        [
            Key.kind: kind.rawValue,
            Key.medicationID: medicationID.uuidString,
            Key.scheduledDate: String(scheduledDate.timeIntervalSinceReferenceDate),
            Key.fireDate: String(fireDate.timeIntervalSinceReferenceDate)
        ]
    }

    /// Rebuilds a request from a notification; `nil` for one the app didn't schedule.
    public init?(title: String, body: String, badge: Int? = nil, userInfo: [AnyHashable: Any]) {
        guard let kind = (userInfo[Key.kind] as? String).flatMap(Kind.init(rawValue:)),
              let medicationID = (userInfo[Key.medicationID] as? String).flatMap(UUID.init(uuidString:)),
              let scheduled = (userInfo[Key.scheduledDate] as? String).flatMap(Double.init),
              let fire = (userInfo[Key.fireDate] as? String).flatMap(Double.init) else { return nil }

        self.init(
            kind: kind,
            medicationID: medicationID,
            scheduledDate: Date(timeIntervalSinceReferenceDate: scheduled),
            fireDate: Date(timeIntervalSinceReferenceDate: fire),
            title: title,
            body: body,
            badge: badge
        )
    }
}
