//
//  MedReminderApp.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import SwiftUI

@main
struct MedReminderApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            AppStartingView(dependencies: appDelegate.dependencies.features)
                .environment(appDelegate.dependencies.router)
        }
        // Moves the rolling reminder window forward every time the app opens.
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await appDelegate.dependencies.refreshReminders() }
        }
    }
}
