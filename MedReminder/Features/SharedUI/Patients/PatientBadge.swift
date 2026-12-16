//
//  PatientBadge.swift
//  MedReminder
//
//  Created by NJ Development on 14/12/26.
//

import Core
import DesignSystem
import SwiftUI

/// Patient's name in a tinted capsule, shown on medication and dose rows.
struct PatientBadge: View {
    let patient: Patient

    var body: some View {
        Text(patient.name)
            .font(.subheadline.weight(.medium))
            .lineLimit(1)
            .foregroundStyle(patient.color.color)
            .padding(.horizontal, Spacing.xs)
            .padding(.vertical, 2)
            .background(patient.color.color.opacity(0.15), in: Capsule())
    }
}

#if DEBUG
    #Preview {
        VStack(alignment: .leading) {
            PatientBadge(patient: .mock)
            PatientBadge(patient: .mock2)
        }
    }
#endif
