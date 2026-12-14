//
//  MedicationDetailView.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import SwiftUI

struct MedicationDetailView: View {
    @State private var viewModel: MedicationDetailViewModel
    @State private var isEditing = false
    @State private var isConfirmingDeletion = false
    @Environment(\.dismiss) private var dismiss

    private let dependencies: FeatureDependencies

    init(medicationID: UUID, dependencies: FeatureDependencies) {
        self.dependencies = dependencies
        _viewModel = State(initialValue: MedicationDetailViewModel(
            medicationID: medicationID,
            dependencies: dependencies
        ))
    }

    var body: some View {
        content
            .navigationTitle(viewModel.medication?.name ?? "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if viewModel.medication != nil {
                    ToolbarItem(placement: .primaryAction) {
                        Button(Localizable.string("edit")) {
                            isEditing = true
                        }
                    }
                }
            }
            .task { await viewModel.load() }
            .sheet(isPresented: $isEditing, onDismiss: { Task { await viewModel.load() } }) {
                MedicationFormView(medication: viewModel.medication, dependencies: dependencies)
            }
            .confirmationDialog(
                Localizable.string("deleteMedicationTitle", viewModel.medication?.name ?? ""),
                isPresented: $isConfirmingDeletion,
                titleVisibility: .visible
            ) {
                Button(Localizable.string("delete"), role: .destructive) {
                    Task { await viewModel.delete() }
                }
            } message: {
                Text(Localizable.string("deleteMedicationMessage"))
            }
            .onChange(of: viewModel.didDelete) { _, didDelete in
                if didDelete { dismiss() }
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
        case let .loaded(detail):
            List {
                infoSection(detail.medication)
                AdherenceSection(adherence: detail.adherence, days: MedicationDetailViewModel.adherenceDays)
                historySection(detail.history)
                actionsSection(detail.medication)
            }
        }
    }

    private func infoSection(_ medication: Medication) -> some View {
        Section {
            LabeledContent(Localizable.string("formDosage"), value: medication.dosage)
            LabeledContent(Localizable.string("formSchedule"), value: medication.schedule.summary)
            LabeledContent(Localizable.string("formStartDate")) {
                Text(medication.startDate, format: .dateTime.day().month().year())
            }
            if let endDate = medication.endDate {
                LabeledContent(Localizable.string("detailEndsOn")) {
                    Text(endDate, format: .dateTime.day().month().year())
                }
            }
            if let status = medication.statusText {
                LabeledContent(Localizable.string("detailStatus"), value: status)
            }
            if let notes = medication.notes {
                Text(notes)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func historySection(_ history: [DoseLog]) -> some View {
        Section(Localizable.string("historyHeader")) {
            if history.isEmpty {
                Text(Localizable.string("historyEmpty"))
                    .foregroundStyle(.secondary)
            }
            ForEach(history) { log in
                let state: ScheduledDose.State = log.status == .taken ? .taken : .skipped
                HStack {
                    Text(log.scheduledDate, format: .dateTime.day().month().hour().minute())
                    Spacer()
                    Label(state.title, icon: state.icon)
                        .foregroundStyle(state.color)
                }
            }
        }
    }

    private func actionsSection(_ medication: Medication) -> some View {
        Section {
            Button {
                Task { await viewModel.togglePause() }
            } label: {
                if medication.isActive {
                    Label(Localizable.string("medicationPause"), icon: .pauseCircle)
                } else {
                    Label(Localizable.string("medicationResume"), icon: .playCircle)
                }
            }

            Button(role: .destructive) {
                isConfirmingDeletion = true
            } label: {
                Label(Localizable.string("delete"), icon: .trash)
            }
        }
    }
}

#if DEBUG
    #Preview {
        NavigationStack {
            MedicationDetailView(medicationID: Medication.mock.id, dependencies: .mock)
        }
    }
#endif
