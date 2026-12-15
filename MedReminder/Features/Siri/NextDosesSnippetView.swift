//
//  NextDosesSnippetView.swift
//  MedReminder
//
//  Created by NJ Development on 15/12/26.
//

import Core
import DesignSystem
import SwiftUI

/// What Siri shows under the spoken answer of `NextDoseIntent`.
struct NextDosesSnippetView: View {
    let doses: [UpcomingDose]
    let now: Date

    var body: some View {
        Group {
            if doses.isEmpty {
                Label(Localizable.string("widgetAllDoneTitle"), icon: .checkmarkCircleFill)
                    .font(.headline)
                    .foregroundStyle(.green)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    ForEach(doses) { dose in
                        row(dose)
                    }
                }
            }
        }
        .padding(Spacing.md)
    }

    // MARK: - Subviews

    private func row(_ dose: UpcomingDose) -> some View {
        let overdue = dose.isOverdue(at: now)
        return HStack(spacing: Spacing.sm) {
            Image(icon: overdue ? .exclamationmarkCircleFill : .clock)
                .foregroundStyle(overdue ? .red : .secondary)

            VStack(alignment: .leading, spacing: 2) {
                Text(dose.medicationName)
                    .font(.headline)
                    .lineLimit(1)
                Text(dose.dosage)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let patientName = dose.patientName {
                    Text(patientName)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(dose.patientColor?.color ?? .secondary)
                }
            }

            Spacer(minLength: Spacing.xs)

            Text(dose.scheduledDate, style: .time)
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(overdue ? .red : .primary)
        }
    }
}

#if DEBUG
    #Preview("Doses") {
        NextDosesSnippetView(doses: UpcomingDose.mocks, now: .now)
    }

    #Preview("All done") {
        NextDosesSnippetView(doses: [], now: .now)
    }
#endif
