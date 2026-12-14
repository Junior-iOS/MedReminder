//
//  AppTabView.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import SwiftUI

enum AppTab: Hashable {
    case today
    case medications
    case settings

    var analyticsScreen: AnalyticsScreen {
        switch self {
        case .today: .today
        case .medications: .medications
        case .settings: .settings
        }
    }
}

struct AppTabView: View {
    @Environment(AppRouter.self) private var router

    let dependencies: FeatureDependencies

    var body: some View {
        @Bindable var router = router

        return TabView(selection: $router.selectedTab) {
            Tab(value: AppTab.today) {
                TodayView(dependencies: dependencies)
            } label: {
                Label(Localizable.string("tabToday"), icon: .calendar)
            }

            Tab(value: AppTab.medications) {
                MedicationListView(dependencies: dependencies)
            } label: {
                Label(Localizable.string("tabMedications"), icon: .pillsFill)
            }

            Tab(value: AppTab.settings) {
                SettingsView(dependencies: dependencies)
            } label: {
                Label(Localizable.string("tabSettings"), icon: .gearshape)
            }
        }
        // The selected tab is the exact "screen viewed" signal.
        .task { dependencies.analytics.track(.screenViewed(router.selectedTab.analyticsScreen)) }
        .onChange(of: router.selectedTab) { _, tab in
            dependencies.analytics.track(.screenViewed(tab.analyticsScreen))
        }
    }
}

#if DEBUG
    #Preview {
        AppTabView(dependencies: .mock)
            .environment(AppRouter())
    }
#endif
