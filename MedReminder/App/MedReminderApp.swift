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
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                // Moves the rolling reminder window forward every time the app opens.
                Task { await appDelegate.dependencies.refreshReminders() }
            case .background:
                // Widgets aren't visible while the app is, so one reload covers every edit.
                Task { await appDelegate.dependencies.reloadWidgets() }
            default:
                break
            }
        }
    }
}
