//
//  PatientListView.swift
//  MedReminder
//
//  Created by NJ Development on 14/12/26.
//

import Core
import DesignSystem
import SwiftUI

/// Settings screen to add, rename, recolor and delete patients.
struct PatientListView: View {
    @State private var viewModel: PatientListViewModel
    @State private var sheet: PatientSheet?
    @State private var pendingDeletion: Patient?

    private let dependencies: FeatureDependencies

    init(dependencies: FeatureDependencies) {
        self.dependencies = dependencies
        _viewModel = State(initialValue: PatientListViewModel(dependencies: dependencies))
    }

    var body: some View {
        content
            .navigationTitle(Localizable.string("settingsPatients"))
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        sheet = .new
                    } label: {
                        Label(Localizable.string("patientAdd"), icon: .plus)
                    }
                }
            }
            .task { await viewModel.load() }
            .sheet(item: $sheet, onDismiss: { Task { await viewModel.load() } }) { sheet in
                PatientFormView(
                    patient: sheet.patient,
                    usedColors: viewModel.usedColors,
                    dependencies: dependencies
                )
            }
            .confirmationDialog(
                Localizable.string("deletePatientTitle", pendingDeletion?.name ?? ""),
                isPresented: Binding(get: { pendingDeletion != nil }, set: { if !$0 { pendingDeletion = nil } }),
                titleVisibility: .visible,
                presenting: pendingDeletion
            ) { patient in
                Button(Localizable.string("delete"), role: .destructive) {
                    Task { await viewModel.delete(patient) }
                }
            } message: { _ in
                Text(Localizable.string("deletePatientMessage"))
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
        case let .loaded(patients) where patients.isEmpty:
            emptyView
        case let .loaded(patients):
            list(patients)
        }
    }

    private var emptyView: some View {
        ContentUnavailableView {
            Label(Localizable.string("patientsEmptyTitle"), icon: .person2)
        } description: {
            Text(Localizable.string("patientsEmptyMessage"))
        } actions: {
            Button(Localizable.string("patientAdd")) {
                sheet = .new
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private func list(_ patients: [Patient]) -> some View {
        List {
            ForEach(patients) { patient in
                Button {
                    sheet = .edit(patient)
                } label: {
                    PatientRow(patient: patient)
                }
                .swipeActions {
                    Button(role: .destructive) {
                        pendingDeletion = patient
                    } label: {
                        Label(Localizable.string("delete"), icon: .trash)
                    }
                }
            }
        }
    }
}

// MARK: - PatientRow

private struct PatientRow: View {
    let patient: Patient

    var body: some View {
        HStack(spacing: Spacing.sm) {
            Image(icon: .personCropCircleFill)
                .font(.title)
                .foregroundStyle(patient.color.color)
                .accessibilityHidden(true)
            Text(patient.name)
                .font(.body)
                .foregroundStyle(.primary)
        }
    }
}

// MARK: - PatientSheet

private enum PatientSheet: Identifiable {
    case new
    case edit(Patient)

    var id: String {
        switch self {
        case .new: "new"
        case let .edit(patient): patient.id.uuidString
        }
    }

    var patient: Patient? {
        if case let .edit(patient) = self { return patient }
        return nil
    }
}

#if DEBUG
    #Preview {
        NavigationStack {
            PatientListView(dependencies: .mock)
        }
    }
#endif
