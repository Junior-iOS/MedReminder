//
//  NotificationDelegate.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import Foundation
import UserNotifications

/// Shows reminders while the app is open and forwards the notification
/// buttons to the scheduler, also when the app was launched in background.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate, Sendable {
    private let scheduler: any DoseReminderScheduling

    init(scheduler: any DoseReminderScheduling) {
        self.scheduler = scheduler
    }

    // MARK: - UNUserNotificationCenterDelegate

    func userNotificationCenter(
        _: UNUserNotificationCenter,
        willPresent _: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    func userNotificationCenter(_: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let content = response.notification.request.content
        // Tapping the notification itself has no action; it just opens the app.
        guard let action = ReminderAction(rawValue: response.actionIdentifier),
              let reminder = ReminderRequest(title: content.title, body: content.body, userInfo: content.userInfo) else {
            return
        }

        do {
            try await scheduler.handle(action, for: reminder)
        } catch {
            Log.notifications.error("Notification action failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}
