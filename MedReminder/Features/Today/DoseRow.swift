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
    var patient: Patient?
    let onTake: () -> Void

    /// Fits the regular-size "Take" button; grows with Dynamic Type.
    @ScaledMetric(relativeTo: .body) var trailingColumnWidth: CGFloat = 96

    var body: some View {
        // Icon and time line up with the center of the name, even when it wraps.
        HStack(alignment: .medicationName, spacing: Spacing.sm) {
            Image(icon: state.icon)
                .font(.title)
                .foregroundStyle(state.color)
                .accessibilityLabel(state.title)
                .alignmentGuide(.medicationName) { $0[VerticalAlignment.center] }

            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(dose.medication.name)
                    .font(.title3.weight(.semibold))
                    .alignmentGuide(.medicationName) { $0[VerticalAlignment.center] }
                Text(dose.medication.dosage)
                    .font(.body)
                    .foregroundStyle(.secondary)
                if let patient {
                    PatientBadge(patient: patient)
                }
            }

            Spacer()

            // Centered in a fixed-width column: trailing alignment looked off next to
            // the capsule button, and equal widths keep every row's time aligned.
            VStack(alignment: .center, spacing: Spacing.xxs) {
                Text(dose.date, style: .time)
                    .font(.body.monospacedDigit())
                    .alignmentGuide(.medicationName) { $0[VerticalAlignment.center] }
                if state == .overdue || state == .upcoming {
                    Button(Localizable.string("doseTake"), action: onTake)
                        .buttonStyle(.borderedProminent)
                        .controlSize(.regular)
                } else {
                    Text(state.title)
                        .font(.subheadline)
                        .foregroundStyle(state.color)
                }
            }
            .frame(minWidth: trailingColumnWidth)
        }
        .padding(.vertical, Spacing.xxs)
    }
}

// MARK: - Alignment

private extension VerticalAlignment {
    /// Center of the medication name, like `centerYAnchor` in UIKit.
    enum MedicationName: AlignmentID {
        static func defaultValue(in context: ViewDimensions) -> CGFloat {
            context[VerticalAlignment.center]
        }
    }

    static let medicationName = VerticalAlignment(MedicationName.self)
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
            DoseRow(dose: ScheduledDose(medication: .mock2, date: .now), state: .overdue, patient: .mock) {}
            DoseRow(dose: ScheduledDose(medication: .longNameMock, date: .now), state: .upcoming) {}
            DoseRow(dose: ScheduledDose(medication: .mock, date: .now, log: .mock), state: .taken) {}
            DoseRow(dose: ScheduledDose(medication: .mock, date: .now, log: .mock2), state: .skipped) {}
        }
    }
#endif
