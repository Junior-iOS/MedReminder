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

    var analyticsScreen: AnalyticsScreen {
        switch self {
        case .today: .today
        case .medications: .medications
        }
    }
}

struct AppTabView: View {
    @State private var selection: AppTab = .today

    let dependencies: FeatureDependencies

    var body: some View {
        TabView(selection: $selection) {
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
        }
        // The selected tab is the exact "screen viewed" signal.
        .task { dependencies.analytics.track(.screenViewed(selection.analyticsScreen)) }
        .onChange(of: selection) { _, tab in
            dependencies.analytics.track(.screenViewed(tab.analyticsScreen))
        }
    }
}

#if DEBUG
    #Preview {
        AppTabView(dependencies: .mock)
    }
#endif
