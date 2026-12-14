//
//  MedicationListView.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import SwiftUI

struct MedicationListView: View {
    @State private var viewModel: MedicationListViewModel
    @State private var isAdding = false
    @State private var pendingDeletion: Medication?

    private let dependencies: FeatureDependencies

    init(dependencies: FeatureDependencies) {
        self.dependencies = dependencies
        _viewModel = State(initialValue: MedicationListViewModel(dependencies: dependencies))
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(Localizable.string("tabMedications"))
                .navigationDestination(for: Medication.ID.self) { id in
                    MedicationDetailView(medicationID: id, dependencies: dependencies)
                }
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            isAdding = true
                        } label: {
                            Label(Localizable.string("medicationAdd"), icon: .plus)
                        }
                    }
                }
        }
        // Runs again when coming back from the detail, which may have changed the list.
        .task { await viewModel.load() }
        .sheet(isPresented: $isAdding, onDismiss: { Task { await viewModel.load() } }) {
            MedicationFormView(medication: nil, dependencies: dependencies)
        }
        .confirmationDialog(
            Localizable.string("deleteMedicationTitle", pendingDeletion?.name ?? ""),
            isPresented: Binding(get: { pendingDeletion != nil }, set: { if !$0 { pendingDeletion = nil } }),
            titleVisibility: .visible,
            presenting: pendingDeletion
        ) { medication in
            Button(Localizable.string("delete"), role: .destructive) {
                Task { await viewModel.delete(medication) }
            }
        } message: { _ in
            Text(Localizable.string("deleteMedicationMessage"))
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
        case let .loaded(medications) where medications.isEmpty:
            emptyView
        case .loaded:
            list
        }
    }

    private var emptyView: some View {
        ContentUnavailableView {
            Label(Localizable.string("medicationsEmptyTitle"), icon: .pillsFill)
        } description: {
            Text(Localizable.string("medicationsEmptyMessage"))
        } actions: {
            Button(Localizable.string("medicationAdd")) {
                isAdding = true
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var list: some View {
        List {
            section(Localizable.string("medicationsCurrent"), viewModel.current)
            section(Localizable.string("medicationsInactive"), viewModel.inactive)
        }
    }

    @ViewBuilder
    private func section(_ title: String, _ medications: [Medication]) -> some View {
        if !medications.isEmpty {
            Section(title) {
                ForEach(medications) { medication in
                    NavigationLink(value: medication.id) {
                        MedicationRow(medication: medication)
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            pendingDeletion = medication
                        } label: {
                            Label(Localizable.string("delete"), icon: .trash)
                        }
                    }
                }
            }
        }
    }
}

#if DEBUG
    #Preview {
        MedicationListView(dependencies: .mock)
    }
#endif
