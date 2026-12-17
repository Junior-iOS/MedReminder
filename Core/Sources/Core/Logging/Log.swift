//
//  Log.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

import Foundation
import OSLog

/// App loggers, one per subject.
///
/// The subsystem comes from the running bundle, so the app, widget and watch
/// each log under their own identifier without a hand-typed string.
public enum Log {
    static let subsystem = Bundle.main.bundleIdentifier ?? "com.njdevelopment.MedReminder"

    public static let app = category("App")
    public static let persistence = category("Persistence")
    public static let notifications = category("Notifications")
    public static let analytics = category("Analytics")
    public static let security = category("Security")
    public static let settings = category("Settings")
    /// Siri, Shortcuts and widget buttons.
    public static let intents = category("Intents")
    /// WatchConnectivity, on both the phone and the Watch.
    public static let watch = category("Watch")

    private static func category(_ name: String) -> Logger {
        Logger(subsystem: subsystem, category: name)
    }
}
