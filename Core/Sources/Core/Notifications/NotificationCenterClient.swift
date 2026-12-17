//
//  NotificationCenterClient.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

import Foundation

public enum NotificationAuthorizationStatus: Sendable {
    case notDetermined
    case denied
    case authorized
}

/// Buttons on a dose notification. Raw values are the action identifiers.
public enum ReminderAction: String, CaseIterable, Sendable {
    case taken = "DOSE_TAKEN"
    case snooze = "DOSE_SNOOZE"
}

/// The system notification center, behind a protocol so the scheduling
/// logic stays in Core and is tested without `UserNotifications`.
public protocol NotificationCenterClient: Sendable {
    func authorizationStatus() async -> NotificationAuthorizationStatus
    func requestAuthorization() async throws -> Bool
    /// Pending requests the app scheduled; others are left out.
    func pendingReminders() async -> [ReminderRequest]
    /// Replaces a pending request with the same id.
    func add(_ request: ReminderRequest) async throws
    func removePending(ids: [String]) async
    /// Requests already shown in Notification Center; others are left out.
    func deliveredReminders() async -> [ReminderRequest]
    func removeDelivered(ids: [String]) async
    /// The number on the app icon; `0` hides it.
    func setBadgeCount(_ count: Int) async throws
}
