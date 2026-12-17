//
//  UserNotificationCenterClient.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import Foundation
import UserNotifications

/// `NotificationCenterClient` backed by `UNUserNotificationCenter`.
struct UserNotificationCenterClient: NotificationCenterClient {
    private var center: UNUserNotificationCenter {
        .current()
    }

    /// Adds the Taken and Snooze buttons to dose notifications.
    func registerCategories() {
        let taken = UNNotificationAction(
            identifier: ReminderAction.taken.rawValue,
            title: Localizable.string("reminderActionTaken")
        )
        let snooze = UNNotificationAction(
            identifier: ReminderAction.snooze.rawValue,
            title: Localizable.string("reminderActionSnooze")
        )
        let category = UNNotificationCategory(
            identifier: ReminderRequest.categoryIdentifier,
            actions: [taken, snooze],
            intentIdentifiers: []
        )
        center.setNotificationCategories([category])
    }

    // MARK: - NotificationCenterClient

    func authorizationStatus() async -> NotificationAuthorizationStatus {
        switch await center.notificationSettings().authorizationStatus {
        case .notDetermined:
            .notDetermined
        case .authorized, .provisional, .ephemeral:
            .authorized
        case .denied:
            .denied
        @unknown default:
            .denied
        }
    }

    func requestAuthorization() async throws -> Bool {
        try await center.requestAuthorization(options: [.alert, .sound, .badge])
    }

    func pendingReminders() async -> [ReminderRequest] {
        await center.pendingNotificationRequests().compactMap { request in
            ReminderRequest(
                title: request.content.title,
                body: request.content.body,
                badge: request.content.badge?.intValue,
                userInfo: request.content.userInfo
            )
        }
    }

    func add(_ request: ReminderRequest) async throws {
        let content = UNMutableNotificationContent()
        content.title = request.title
        content.body = request.body
        content.sound = .default
        content.categoryIdentifier = ReminderRequest.categoryIdentifier
        content.threadIdentifier = request.medicationID.uuidString
        content.userInfo = request.userInfo
        // No app code runs when it fires, so the icon badge travels with it.
        content.badge = request.badge.map { NSNumber(value: $0) }

        // Wall-clock components, so the dose follows the device's time zone.
        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: request.fireDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        try await center.add(UNNotificationRequest(identifier: request.id, content: content, trigger: trigger))
    }

    func removePending(ids: [String]) async {
        guard !ids.isEmpty else { return }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    func deliveredReminders() async -> [ReminderRequest] {
        await center.deliveredNotifications().compactMap { notification in
            ReminderRequest(
                title: notification.request.content.title,
                body: notification.request.content.body,
                badge: notification.request.content.badge?.intValue,
                userInfo: notification.request.content.userInfo
            )
        }
    }

    func removeDelivered(ids: [String]) async {
        guard !ids.isEmpty else { return }
        center.removeDeliveredNotifications(withIdentifiers: ids)
    }

    func setBadgeCount(_ count: Int) async throws {
        try await center.setBadgeCount(count)
    }
}
