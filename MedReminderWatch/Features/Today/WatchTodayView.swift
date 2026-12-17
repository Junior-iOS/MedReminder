//
//  WatchTodayView.swift
//  MedReminderWatch
//
//  Created by NJ Development on 16/12/26.
//

import Core
import SwiftUI

/// Today's pending doses, synced from the iPhone.
struct WatchTodayView: View {
    @State private var viewModel: WatchTodayViewModel
    @Environment(\.scenePhase) private var scenePhase

    init(sync: any WatchDoseSyncing) {
        _viewModel = State(initialValue: WatchTodayViewModel(sync: sync))
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(Localizable.string("tabToday"))
        }
        .task { await viewModel.load() }
        .task { await viewModel.observeUpdates() }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await viewModel.refresh() }
        }
        .sensoryFeedback(.success, trigger: viewModel.answeredCount)
        .alert(Localizable.string("errorTitle"), isPresented: $viewModel.isShowingError) {
            Button(Localizable.string("ok")) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    @ViewBuilder
    private var content: some View {
        if !viewModel.hasSynced {
            if viewModel.isRefreshing {
                ProgressView()
            } else {
                ContentUnavailableView(
                    Localizable.string("watchWaitingTitle"),
                    icon: .iphone,
                    description: Localizable.string("watchWaitingMessage")
                )
            }
        } else if viewModel.doses.isEmpty {
            ScrollView {
                ContentUnavailableView(
                    Localizable.string("todayEmptyTitle"),
                    icon: .checkmarkCircleFill,
                    description: Localizable.string("watchEmptyMessage")
                )
                lastSynced
            }
        } else {
            list
        }
    }

    private var list: some View {
        List {
            Section {
                ForEach(viewModel.doses) { dose in
                    WatchDoseRow(dose: dose, isOverdue: viewModel.isOverdue(dose)) {
                        Task { await viewModel.log(dose, as: .taken) }
                    }
                    .swipeActions {
                        Button(Localizable.string("doseSkip"), role: .destructive) {
                            Task { await viewModel.log(dose, as: .skipped) }
                        }
                    }
                }
            } footer: {
                lastSynced
            }
        }
    }

    @ViewBuilder
    private var lastSynced: some View {
        if let date = viewModel.lastSynced {
            Text(Localizable.string("watchLastSynced", date.formatted(date: .omitted, time: .shortened)))
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}

#if DEBUG
    #Preview("Doses") {
        WatchTodayView(sync: WatchDoseSyncMock())
    }

    #Preview("All done") {
        WatchTodayView(sync: WatchDoseSyncMock(snapshot: .empty))
    }

    #Preview("Never synced") {
        WatchTodayView(sync: WatchDoseSyncMock(snapshot: nil, refreshError: .sendFailed))
    }
#endif
