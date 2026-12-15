//
//  FirebaseBootstrap.swift
//  FirebaseServices
//
//  Created by NJ Development on 15/12/26.
//

import Core
import FirebaseCore
import Foundation

/// Configures Firebase at launch, so the app target never imports it directly.
///
/// `GoogleService-Info.plist` isn't versioned: without it in the bundle the
/// app runs normally and nothing is sent, instead of crashing on launch.
public enum FirebaseBootstrap {
    private static let configFile = "GoogleService-Info"

    /// Safe to call more than once. `true` when Firebase is running.
    @MainActor
    @discardableResult
    public static func configureIfAvailable() -> Bool {
        if FirebaseApp.app() != nil { return true }

        guard Bundle.main.path(forResource: configFile, ofType: "plist") != nil else {
            Log.app.notice("GoogleService-Info.plist missing: Firebase disabled")
            return false
        }

        // Also starts Crashlytics, linked through this package.
        FirebaseApp.configure()
        return true
    }
}
