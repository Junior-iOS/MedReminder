//
//  PatientFilterBar.swift
//  MedReminder
//
//  Created by NJ Development on 14/12/26.
//

import Core
import DesignSystem
import SwiftUI

/// Horizontal chips to show every patient's medications or one patient's.
struct PatientFilterBar: View {
    let patients: [Patient]
    @Binding var selection: PatientFilter

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.xs) {
                chip(Localizable.string("patientFilterAll"), tint: .accentColor, filter: .all)
                ForEach(patients) { patient in
                    chip(patient.name, tint: patient.color.color, filter: .patient(patient.id))
                }
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.xxs)
        }
        .accessibilityLabel(Localizable.string("patientFilterLabel"))
    }

    private func chip(_ title: String, tint: Color, filter: PatientFilter) -> some View {
        let isSelected = selection == filter
        return Button {
            selection = filter
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .padding(.horizontal, Spacing.sm)
                .padding(.vertical, Spacing.xs)
                .foregroundStyle(isSelected ? Color.white : tint)
                .background(isSelected ? tint : tint.opacity(0.15), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#if DEBUG
    #Preview {
        @Previewable @State var selection = PatientFilter.all
        PatientFilterBar(patients: Patient.mocks, selection: $selection)
    }
#endif
