//
//  MedicationRow.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import DesignSystem
import SwiftUI

struct MedicationRow: View {
    let medication: Medication

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            HStack {
                Text(medication.name)
                    .font(.headline)
                Text(medication.dosage)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Text(medication.statusText ?? medication.schedule.summary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, Spacing.xxs)
    }
}

#if DEBUG
    #Preview {
        List {
            MedicationRow(medication: .mock)
            MedicationRow(medication: .mock2)
            MedicationRow(medication: .mock3)
        }
    }
#endif
