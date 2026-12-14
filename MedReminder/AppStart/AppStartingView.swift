//
//  AppStartingView.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import SwiftUI

/// Root of the app: onboarding on first launch, the tabs afterwards.
struct AppStartingView: View {
    @AppStorage(UserDefaultsKey.hasSeenOnboarding) private var hasSeenOnboarding = false

    let dependencies: FeatureDependencies

    var body: some View {
        if hasSeenOnboarding {
            AppTabView(dependencies: dependencies)
        } else {
            OnboardingView(dependencies: dependencies)
        }
    }
}

#if DEBUG
    #Preview("Light Mode") {
        AppStartingView(dependencies: .mock)
            .preferredColorScheme(.light)
    }

    #Preview("Dark Mode") {
        AppStartingView(dependencies: .mock)
            .preferredColorScheme(.dark)
    }
#endif
