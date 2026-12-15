//
//  PatientColorPicker.swift
//  MedReminder
//
//  Created by NJ Development on 14/12/26.
//

import Core
import DesignSystem
import SwiftUI

/// Grid of the patient palette, with a checkmark on the selected color.
struct PatientColorPicker: View {
    @Binding var selection: PatientColor

    @ScaledMetric(relativeTo: .body) private var swatchSize: CGFloat = 36

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: swatchSize + Spacing.sm))], spacing: Spacing.sm) {
            ForEach(PatientColor.allCases) { color in
                swatch(color)
            }
        }
        .padding(.vertical, Spacing.xs)
    }

    private func swatch(_ color: PatientColor) -> some View {
        let isSelected = selection == color
        return Button {
            selection = color
        } label: {
            Circle()
                .fill(color.color)
                .frame(width: swatchSize, height: swatchSize)
                .overlay {
                    if isSelected {
                        Image(icon: .checkmark)
                            .font(.headline.weight(.bold))
                            .foregroundStyle(.white)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(color.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#if DEBUG
    #Preview {
        @Previewable @State var selection = PatientColor.teal
        Form {
            PatientColorPicker(selection: $selection)
        }
    }
#endif
