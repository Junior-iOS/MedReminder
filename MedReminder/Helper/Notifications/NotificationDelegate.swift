//
//  NotificationDelegate.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import Foundation
import UserNotifications

/// Shows reminders while the app is open, opens Today when one is tapped and
/// forwards the notification buttons to the scheduler, also when the app was
/// launched in background.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate, Sendable {
    private let scheduler: any DoseReminderScheduling
    private let router: AppRouter
    private let widgets: any WidgetReloading

    init(scheduler: any DoseReminderScheduling, router: AppRouter, widgets: any WidgetReloading) {
        self.scheduler = scheduler
        self.router = router
        self.widgets = widgets
    }

    // MARK: - UNUserNotificationCenterDelegate

    func userNotificationCenter(
        _: UNUserNotificationCenter,
        willPresent _: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound, .badge]
    }

    /// Completion-handler variant on purpose: with the `async` one, the system
    /// calls its handler off the main thread and UIKit crashes the app.
    func userNotificationCenter(
        _: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        // Copy plain values now: the response isn't `Sendable`.
        let actionIdentifier = response.actionIdentifier
        let content = response.notification.request.content
        let reminder = ReminderRequest(title: content.title, body: content.body, userInfo: content.userInfo)
        let completion = Completion(handler: completionHandler)

        Task {
            await handle(actionIdentifier: actionIdentifier, reminder: reminder)
            await MainActor.run { completion.handler() }
        }
    }

    // MARK: - Helpers

    private func handle(actionIdentifier: String, reminder: ReminderRequest?) async {
        // Tapping the notification itself: show the day's doses.
        if actionIdentifier == UNNotificationDefaultActionIdentifier {
            await router.showToday()
            return
        }

        guard let action = ReminderAction(rawValue: actionIdentifier), let reminder else { return }

        do {
            try await scheduler.handle(action, for: reminder)
        } catch {
            Log.notifications.error("Notification action failed: \(error.localizedDescription, privacy: .public)")
        }
        // Taken from the notification, often without opening the app.
        await widgets.reloadAll()
    }
}

/// The SDK handler isn't `Sendable`; it's called exactly once, on the main actor.
private struct Completion: @unchecked Sendable {
    let handler: () -> Void
}
