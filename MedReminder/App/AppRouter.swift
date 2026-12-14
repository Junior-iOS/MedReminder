//
//  AppRouter.swift
//  MedReminder
//
//  Created by NJ Development on 14/12/26.
//

import Observation

/// App-wide navigation state, so code outside the views (the notification
/// delegate) can change the selected tab.
@MainActor
@Observable
final class AppRouter {
    var selectedTab: AppTab = .today

    /// Where a tapped reminder lands: the dose is answered from Today.
    func showToday() {
        selectedTab = .today
    }
}
