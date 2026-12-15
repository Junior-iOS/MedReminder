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
    var patient: Patient?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            HStack(alignment: .firstTextBaseline) {
                Text(medication.name)
                    .font(.title3.weight(.semibold))
                Text(medication.dosage)
                    .font(.body)
                    .foregroundStyle(.secondary)
            }

            Text(medication.statusText ?? medication.schedule.summary)
                .font(.body)
                .foregroundStyle(.secondary)

            if let patient {
                PatientBadge(patient: patient)
            }
        }
        .padding(.vertical, Spacing.xxs)
    }
}

#if DEBUG
    #Preview {
        List {
            MedicationRow(medication: .mock)
            MedicationRow(medication: .mock2, patient: .mock)
            MedicationRow(medication: .mock3)
        }
    }
#endif
