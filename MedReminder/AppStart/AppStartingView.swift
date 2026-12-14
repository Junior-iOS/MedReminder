//
//  AppStartingView.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import SwiftUI

/// Root of the app: onboarding on first launch, the tabs afterwards, and
/// the lock screen on top when the app lock is on.
struct AppStartingView: View {
    @AppStorage(UserDefaultsKey.hasSeenOnboarding) private var hasSeenOnboarding = false
    @State private var lock: AppLockViewModel
    @Environment(\.scenePhase) private var scenePhase

    private let dependencies: FeatureDependencies

    init(dependencies: FeatureDependencies) {
        self.dependencies = dependencies
        _lock = State(initialValue: AppLockViewModel(biometrics: dependencies.biometrics))
    }

    var body: some View {
        content
            .overlay {
                if lock.isLocked {
                    LockView(viewModel: lock)
                }
            }
            // Only on background: the Face ID prompt itself makes the scene inactive.
            .onChange(of: scenePhase) { _, phase in
                if phase == .background { lock.lock() }
            }
    }

    @ViewBuilder
    private var content: some View {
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
            .environment(AppRouter())
            .preferredColorScheme(.light)
    }

    #Preview("Dark Mode") {
        AppStartingView(dependencies: .mock)
            .environment(AppRouter())
            .preferredColorScheme(.dark)
    }
#endif
