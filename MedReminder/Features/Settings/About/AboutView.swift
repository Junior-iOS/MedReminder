//
//  AboutView.swift
//  MedReminder
//
//  Created by NJ Development on 14/12/26.
//

import Core
import DesignSystem
import SwiftUI

struct AboutView: View {
    private let bundle: Bundle

    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    var body: some View {
        Form {
            Section {
                VStack(spacing: Spacing.sm) {
                    Image(icon: .pillsFill)
                        .font(.system(size: 48))
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                    Text(Localizable.string("appName"))
                        .font(.title2.bold())
                    Text(Localizable.string("aboutVersion", version, build))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, Spacing.sm)
            }

            Section(Localizable.string("aboutPrivacyTitle")) {
                Text(Localizable.string("aboutPrivacyMessage"))
            }

            Section(Localizable.string("aboutDisclaimerTitle")) {
                Text(Localizable.string("aboutDisclaimerMessage"))
            }
        }
        .navigationTitle(Localizable.string("settingsAbout"))
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Helpers

    private var version: String {
        bundle.infoDictionary?["CFBundleShortVersionString"] as? String ?? "-"
    }

    private var build: String {
        bundle.infoDictionary?["CFBundleVersion"] as? String ?? "-"
    }
}

#if DEBUG
    #Preview {
        NavigationStack {
            AboutView()
        }
    }
#endif
