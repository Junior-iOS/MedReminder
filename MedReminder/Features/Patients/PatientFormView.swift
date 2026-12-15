//
//  PatientFormView.swift
//  MedReminder
//
//  Created by NJ Development on 14/12/26.
//

import Core
import SwiftUI

/// Creates or edits a patient. Shown from Settings and inline from the medication form.
struct PatientFormView: View {
    @State private var viewModel: PatientFormViewModel
    @Environment(\.dismiss) private var dismiss

    private let onSave: (Patient) -> Void

    init(
        patient: Patient?,
        usedColors: [PatientColor] = [],
        dependencies: FeatureDependencies,
        onSave: @escaping (Patient) -> Void = { _ in }
    ) {
        _viewModel = State(initialValue: PatientFormViewModel(
            patient: patient,
            usedColors: usedColors,
            dependencies: dependencies
        ))
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(Localizable.string("patientName"), text: $viewModel.name)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.done)
                }

                Section(Localizable.string("patientColor")) {
                    PatientColorPicker(selection: $viewModel.color)
                }
            }
            .navigationTitle(Localizable.string(viewModel.isEditing ? "patientEditTitle" : "patientNewTitle"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(Localizable.string("cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(Localizable.string("save")) {
                        Task {
                            guard let patient = await viewModel.save() else { return }
                            onSave(patient)
                            dismiss()
                        }
                    }
                    .disabled(viewModel.isSaving)
                }
            }
            .errorAlert($viewModel.errorMessage)
        }
        .interactiveDismissDisabled(viewModel.isSaving)
    }
}

#if DEBUG
    #Preview("New") {
        PatientFormView(patient: nil, usedColors: [.blue], dependencies: .mock)
    }

    #Preview("Edit") {
        PatientFormView(patient: .mock, dependencies: .mock)
    }
#endif
