//
//  AppStartingView.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import SwiftUI

/// Root of the app. Placeholder until the onboarding, lock and tab flows
/// arrive in later phases.
struct AppStartingView: View {
    var body: some View {
        ContentUnavailableView(
            Localizable.string("comingSoonTitle"),
            systemImage: "pills.fill",
            description: Text(Localizable.string("comingSoonMessage"))
        )
    }
}

#if DEBUG
    #Preview("Light Mode") {
        AppStartingView()
            .preferredColorScheme(.light)
    }

    #Preview("Dark Mode") {
        AppStartingView()
            .preferredColorScheme(.dark)
    }
#endif
