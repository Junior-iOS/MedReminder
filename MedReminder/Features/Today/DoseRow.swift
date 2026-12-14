//
//  DoseRow.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import DesignSystem
import SwiftUI

struct DoseRow: View {
    let dose: ScheduledDose
    let state: ScheduledDose.State
    let onTake: () -> Void

    var body: some View {
        HStack(spacing: Spacing.sm) {
            Image(icon: state.icon)
                .font(.title2)
                .foregroundStyle(state.color)
                .accessibilityLabel(state.title)

            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(dose.medication.name)
                    .font(.headline)
                Text(dose.medication.dosage)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: Spacing.xxs) {
                Text(dose.date, style: .time)
                    .font(.subheadline.monospacedDigit())
                if state == .overdue || state == .upcoming {
                    Button(Localizable.string("doseTake"), action: onTake)
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                } else {
                    Text(state.title)
                        .font(.caption)
                        .foregroundStyle(state.color)
                }
            }
        }
        .padding(.vertical, Spacing.xxs)
    }
}

// MARK: - Presentation

extension ScheduledDose.State {
    var title: String {
        switch self {
        case .upcoming: Localizable.string("doseUpcoming")
        case .overdue: Localizable.string("doseOverdue")
        case .taken: Localizable.string("doseTaken")
        case .skipped: Localizable.string("doseSkipped")
        }
    }

    var icon: Icon {
        switch self {
        case .upcoming: .circle
        case .overdue: .exclamationmarkCircleFill
        case .taken: .checkmarkCircleFill
        case .skipped: .xmarkCircleFill
        }
    }

    var color: Color {
        switch self {
        case .upcoming: .secondary
        case .overdue: .orange
        case .taken: .green
        case .skipped: .gray
        }
    }
}

#if DEBUG
    #Preview {
        List {
            DoseRow(dose: ScheduledDose(medication: .mock, date: .now), state: .upcoming) {}
            DoseRow(dose: ScheduledDose(medication: .mock2, date: .now), state: .overdue) {}
            DoseRow(dose: ScheduledDose(medication: .mock, date: .now, log: .mock), state: .taken) {}
            DoseRow(dose: ScheduledDose(medication: .mock, date: .now, log: .mock2), state: .skipped) {}
        }
    }
#endif
