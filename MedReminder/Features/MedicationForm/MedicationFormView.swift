//
//  MedicationFormView.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import SwiftUI

struct MedicationFormView: View {
    @State private var viewModel: MedicationFormViewModel
    @State private var isAddingPatient = false
    @Environment(\.dismiss) private var dismiss

    private let dependencies: FeatureDependencies

    init(medication: Medication?, dependencies: FeatureDependencies) {
        self.dependencies = dependencies
        _viewModel = State(initialValue: MedicationFormViewModel(
            medication: medication,
            dependencies: dependencies
        ))
    }

    var body: some View {
        NavigationStack {
            Form {
                medicationSection
                patientSection
                ScheduleSection(viewModel: viewModel)
                durationSection
            }
            .navigationTitle(Localizable.string(viewModel.isEditing ? "formEditTitle" : "formNewTitle"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(Localizable.string("cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(Localizable.string("save")) {
                        Task {
                            if await viewModel.save() { dismiss() }
                        }
                    }
                    .disabled(viewModel.isSaving)
                }
            }
            .errorAlert($viewModel.errorMessage)
        }
        .interactiveDismissDisabled(viewModel.isSaving)
        .task { await viewModel.loadPatients() }
        .sheet(isPresented: $isAddingPatient) {
            PatientFormView(
                patient: nil,
                usedColors: viewModel.patients.map(\.color),
                dependencies: dependencies
            ) { patient in
                viewModel.didCreate(patient)
            }
        }
    }

    // MARK: - Sections

    private var medicationSection: some View {
        Section {
            TextField(Localizable.string("formName"), text: $viewModel.draft.name)
                .textInputAutocapitalization(.words)
            TextField(Localizable.string("formDosage"), text: $viewModel.draft.dosage)
            TextField(Localizable.string("formNotes"), text: $viewModel.draft.notes, axis: .vertical)
                .lineLimit(1 ... 4)
        }
    }

    private var patientSection: some View {
        Section {
            if !viewModel.patients.isEmpty {
                Picker(Localizable.string("formPatient"), selection: $viewModel.draft.patientID) {
                    Text(Localizable.string("formNoPatient"))
                        .tag(UUID?.none)
                    ForEach(viewModel.patients) { patient in
                        Text(patient.name)
                            .tag(UUID?.some(patient.id))
                    }
                }
            }

            Button {
                isAddingPatient = true
            } label: {
                Label(Localizable.string("formNewPatient"), icon: .personCropCircleBadgePlus)
            }
        }
    }

    private var durationSection: some View {
        Section(Localizable.string("formDuration")) {
            if viewModel.draft.scheduleKind == .fixedTimes {
                DatePicker(
                    Localizable.string("formStartDate"),
                    selection: $viewModel.draft.startDate,
                    displayedComponents: .date
                )
            }

            Toggle(Localizable.string("formHasEndDate"), isOn: $viewModel.draft.hasEndDate)

            if viewModel.draft.hasEndDate {
                DatePicker(
                    Localizable.string("formLastDay"),
                    selection: $viewModel.draft.lastDay,
                    displayedComponents: .date
                )
            }

            if viewModel.isEditing {
                Toggle(Localizable.string("formRemindersOn"), isOn: $viewModel.draft.isActive)
            }
        }
    }
}

#if DEBUG
    #Preview("New") {
        MedicationFormView(medication: nil, dependencies: .mock)
    }

    #Preview("Edit") {
        MedicationFormView(medication: .mock, dependencies: .mock)
    }
#endif
