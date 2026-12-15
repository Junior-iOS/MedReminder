//
//  SettingsView.swift
//  MedReminder
//
//  Created by NJ Development on 14/12/26.
//

import Core
import DesignSystem
import SwiftUI
import UIKit

struct SettingsView: View {
    @State private var viewModel: SettingsViewModel
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    #if DEBUG
        @State private var isDebugMenuPresented = false
    #endif

    private let dependencies: FeatureDependencies

    init(dependencies: FeatureDependencies) {
        self.dependencies = dependencies
        _viewModel = State(initialValue: SettingsViewModel(dependencies: dependencies))
    }

    var body: some View {
        NavigationStack {
            Form {
                patientsSection
                securitySection
                notificationsSection
                infoSection
                footNoteSection
            }
            .navigationTitle(Localizable.string("tabSettings"))
        }
        .task { await viewModel.load() }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await viewModel.refreshStatus() }
        }
        .errorAlert($viewModel.errorMessage)
    }

    // MARK: - Sections

    private var patientsSection: some View {
        Section {
            NavigationLink {
                PatientListView(dependencies: dependencies)
            } label: {
                Label(Localizable.string("settingsPatients"), icon: .person2)
            }
        } footer: {
            Text(Localizable.string("settingsPatientsFooter"))
        }
    }

    private var securitySection: some View {
        Section {
            Toggle(isOn: Binding(
                get: { viewModel.isAppLockEnabled },
                set: { enabled in Task { await viewModel.setAppLock(enabled) } }
            )) {
                Label(viewModel.biometry.lockTitle, icon: viewModel.biometry.icon)
            }
            .disabled(!viewModel.canUseAppLock)
        } header: {
            Text(Localizable.string("settingsSecurity"))
        } footer: {
            Text(Localizable.string(viewModel.canUseAppLock ? "settingsLockFooter" : "settingsLockUnavailable"))
        }
    }

    private var notificationsSection: some View {
        Section(Localizable.string("settingsNotifications")) {
            LabeledContent(Localizable.string("settingsNotificationStatus"), value: viewModel.notificationStatus.title)

            switch viewModel.notificationStatus {
            case .notDetermined:
                Button(Localizable.string("onboardingEnableReminders")) {
                    Task { await viewModel.enableNotifications() }
                }
            case .denied, .authorized:
                Button(Localizable.string("openSettings")) {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                        openURL(url)
                    }
                }
            }
        }
    }

    private var infoSection: some View {
        Section {
            NavigationLink {
                AboutView()
            } label: {
                Label(Localizable.string("settingsAbout"), icon: .infoCircle)
            }
        }
    }

    /// In DEBUG, three taps on the footnote open the debug menu, as in CineNow.
    private var footNoteSection: some View {
        Section {
            #if DEBUG
                FootNoteView()
                    .onTapGesture(count: 3) {
                        isDebugMenuPresented = true
                    }
                    .sheet(isPresented: $isDebugMenuPresented) {
                        NavigationStack {
                            DebugView(dependencies: dependencies)
                        }
                    }
            #else
                FootNoteView()
            #endif
        }
        .listRowBackground(Color.clear)
    }
}

// MARK: - Presentation

extension BiometryKind {
    var lockTitle: String {
        switch self {
        case .faceID: Localizable.string("lockWithFaceID")
        case .touchID: Localizable.string("lockWithTouchID")
        case .opticID: Localizable.string("lockWithOpticID")
        case .none: Localizable.string("lockWithPasscode")
        }
    }

    var icon: Icon {
        switch self {
        case .faceID: .faceid
        case .touchID: .touchid
        case .opticID: .opticid
        case .none: .lockFill
        }
    }
}

extension NotificationAuthorizationStatus {
    var title: String {
        switch self {
        case .notDetermined: Localizable.string("notificationStatusNotDetermined")
        case .denied: Localizable.string("notificationStatusDenied")
        case .authorized: Localizable.string("notificationStatusAuthorized")
        }
    }
}

#if DEBUG
    #Preview {
        SettingsView(dependencies: .mock)
    }
#endif
