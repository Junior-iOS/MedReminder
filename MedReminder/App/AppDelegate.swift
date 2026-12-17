//
//  AppDelegate.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import FirebaseServices
import UIKit
import UserNotifications

@MainActor
final class AppDelegate: NSObject, UIApplicationDelegate {
    let dependencies = AppDependencies()

    /// The notification delegate must be set before launch ends, or the
    /// action that launched the app in background is lost.
    func application(
        _: UIApplication,
        didFinishLaunchingWithOptions _: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        FirebaseBootstrap.configureIfAvailable()
        UNUserNotificationCenter.current().delegate = dependencies.notificationDelegate
        dependencies.notificationClient.registerCategories()
        // Early, so a Watch message that launched the app in background is answered.
        dependencies.watchSession.activate()
        return true
    }
}
