//
//  WatchDoseRow.swift
//  MedReminderWatch
//
//  Created by NJ Development on 16/12/26.
//

import Core
import SwiftUI

/// One pending dose: patient, medication, time and a Take button.
struct WatchDoseRow: View {
    let dose: UpcomingDose
    let isOverdue: Bool
    let onTake: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 8) {
                Capsule()
                    .fill(tint)
                    .frame(width: 4)

                VStack(alignment: .leading, spacing: 2) {
                    if let patientName = dose.patientName {
                        Text(patientName)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(tint)
                    }
                    Text(dose.medicationName)
                        .font(.headline)
                        .lineLimit(2)
                    detail
                }
            }

            Button(action: onTake) {
                Label(Localizable.string("doseTake"), icon: .checkmark)
                    .frame(maxWidth: .infinity)
            }
            .tint(.green)
        }
        .padding(.vertical, 4)
    }

    private var detail: some View {
        HStack(spacing: 4) {
            if isOverdue {
                Image(icon: .exclamationmarkCircleFill)
                    .accessibilityLabel(Localizable.string("doseOverdue"))
            }
            Text(Localizable.string("doseTimeAndDosage", dose.scheduledDate.formatted(date: .omitted, time: .shortened), dose.dosage))
        }
        .font(.caption2)
        .foregroundStyle(isOverdue ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
    }

    private var tint: Color {
        dose.patientColor?.color ?? .accentColor
    }
}

#if DEBUG
    #Preview {
        List {
            WatchDoseRow(dose: .mock, isOverdue: true) {}
            WatchDoseRow(dose: .mock2, isOverdue: false) {}
            WatchDoseRow(dose: .mock3, isOverdue: false) {}
        }
    }
#endif
