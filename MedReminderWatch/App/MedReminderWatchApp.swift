//
//  MedReminderWatchApp.swift
//  MedReminderWatch
//
//  Created by NJ Development on 16/12/26.
//

import SwiftUI

@main
struct MedReminderWatchApp: App {
    private let dependencies = WatchDependencies()

    var body: some Scene {
        WindowGroup {
            WatchTodayView(sync: dependencies.sync)
        }
    }
}
