//
//  OnboardingView.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import DesignSystem
import SwiftUI

struct OnboardingView: View {
    @State private var viewModel: OnboardingViewModel

    init(dependencies: FeatureDependencies) {
        _viewModel = State(initialValue: OnboardingViewModel(
            reminders: dependencies.reminders,
            analytics: dependencies.analytics
        ))
    }

    var body: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()
            header
            features
            Spacer()
            buttons
        }
        .padding(Spacing.lg)
    }

    // MARK: - Subviews

    private var header: some View {
        VStack(spacing: Spacing.md) {
            Image(icon: .pillsFill)
                .font(.system(size: 64))
                .foregroundStyle(.tint)
                .accessibilityHidden(true)

            Text(Localizable.string("onboardingTitle"))
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)

            Text(Localizable.string("onboardingSubtitle"))
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private var features: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            Label(Localizable.string("onboardingFeatureSchedule"), icon: .clock)
            Label(Localizable.string("onboardingFeatureReminders"), icon: .bellBadge)
            Label(Localizable.string("onboardingFeatureHistory"), icon: .chartBar)
        }
        .font(.headline)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var buttons: some View {
        VStack(spacing: Spacing.sm) {
            Button {
                Task { await viewModel.enableReminders() }
            } label: {
                Text(Localizable.string("onboardingEnableReminders"))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(viewModel.isRequesting)

            Button(Localizable.string("onboardingNotNow")) {
                viewModel.skip()
            }
            .disabled(viewModel.isRequesting)
        }
    }
}

#if DEBUG
    #Preview {
        OnboardingView(dependencies: .mock)
    }
#endif
