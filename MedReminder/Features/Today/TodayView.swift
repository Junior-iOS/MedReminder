//
//  TodayView.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import DesignSystem
import SwiftUI
import UIKit

struct TodayView: View {
    @State private var viewModel: TodayViewModel
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL

    init(dependencies: FeatureDependencies) {
        _viewModel = State(initialValue: TodayViewModel(dependencies: dependencies))
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(Localizable.string("tabToday"))
        }
        .task { await viewModel.load() }
        // Doses can be answered from a notification while the app is in background.
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await viewModel.load() }
        }
        .errorAlert($viewModel.errorMessage)
    }

    // MARK: - Content

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle, .loading:
            ProgressView()
        case let .error(error):
            ContentUnavailableView(
                Localizable.string("loadFailedTitle"),
                icon: .exclamationmarkCircleFill,
                description: error.localizedDescription
            )
        case let .loaded(doses) where doses.isEmpty:
            ContentUnavailableView(
                Localizable.string("todayEmptyTitle"),
                icon: .calendar,
                description: Localizable.string("todayEmptyMessage")
            )
        case .loaded:
            list(viewModel.visibleDoses)
        }
    }

    private func list(_ doses: [ScheduledDose]) -> some View {
        List {
            if viewModel.notificationsDenied {
                notificationsOffSection
            }

            if viewModel.showsPatientFilter {
                filterSection
            }

            Section {
                ForEach(doses) { dose in
                    row(dose)
                }
            } header: {
                Text(Localizable.string("todayProgress", viewModel.takenCount, viewModel.totalCount))
            }
        }
        .refreshable { await viewModel.load() }
    }

    private func row(_ dose: ScheduledDose) -> some View {
        DoseRow(dose: dose, state: viewModel.state(of: dose), patient: viewModel.patient(of: dose)) {
            Task { await viewModel.log(dose, as: .taken) }
        }
        .swipeActions(edge: .trailing) {
            if dose.log == nil {
                Button(Localizable.string("doseSkip")) {
                    Task { await viewModel.log(dose, as: .skipped) }
                }
                .tint(.gray)
            } else {
                Button {
                    Task { await viewModel.undo(dose) }
                } label: {
                    Label(Localizable.string("doseUndo"), icon: .arrowUturnBackward)
                }
            }
        }
    }

    private var filterSection: some View {
        Section {
            PatientFilterBar(patients: viewModel.patients, selection: $viewModel.filter)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
        }
    }

    private var notificationsOffSection: some View {
        Section {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Label(Localizable.string("notificationsOffTitle"), icon: .bellSlash)
                    .font(.headline)
                Text(Localizable.string("notificationsOffMessage"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button(Localizable.string("openSettings")) {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                        openURL(url)
                    }
                }
            }
        }
    }
}

#if DEBUG
    #Preview {
        TodayView(dependencies: .mock)
    }
#endif
