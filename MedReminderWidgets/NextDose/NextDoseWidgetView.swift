//
//  NextDoseWidgetView.swift
//  MedReminderWidgets
//
//  Created by NJ Development on 15/12/26.
//

import AppIntents
import Core
import DesignSystem
import SwiftUI
import WidgetKit

struct NextDoseWidgetView: View {
    let entry: NextDoseEntry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        content
            .containerBackground(.fill.tertiary, for: .widget)
    }

    @ViewBuilder
    private var content: some View {
        if entry.loadFailed {
            message(icon: .exclamationmarkCircleFill, title: Localizable.string("doseActionLoadFailed"), color: .red)
        } else if let next = entry.doses.first {
            switch family {
            case .systemMedium:
                NextDoseListView(doses: entry.doses, now: entry.date)
            case .accessoryRectangular:
                NextDoseRectangularView(dose: next, now: entry.date)
            case .accessoryInline:
                Label {
                    let time = next.scheduledDate.formatted(date: .omitted, time: .shortened)
                    Text(Localizable.string("widgetInlineDose", time, next.medicationName))
                } icon: {
                    Image(icon: .pillsFill)
                }
            default:
                NextDoseSmallView(dose: next, now: entry.date)
            }
        } else {
            message(icon: .checkmarkCircleFill, title: Localizable.string("widgetAllDoneTitle"), color: .green)
        }
    }

    @ViewBuilder
    private func message(icon: Icon, title: String, color: Color) -> some View {
        switch family {
        case .accessoryInline:
            Label(title, icon: icon)
        case .accessoryRectangular:
            Label(title, icon: icon)
                .font(.headline)
        default:
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Image(icon: icon)
                    .font(.title)
                    .foregroundStyle(color)
                Text(title)
                    .font(.headline)
                if !entry.loadFailed {
                    Text(Localizable.string("widgetAllDoneMessage"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

// MARK: - Small

/// The next dose and a Take button.
struct NextDoseSmallView: View {
    let dose: UpcomingDose
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            DoseTimeLabel(dose: dose, now: now)

            Spacer(minLength: 0)

            Text(dose.medicationName)
                .font(.headline)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text(dose.dosage)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            PatientNameLabel(dose: dose)

            Spacer(minLength: 0)

            Button(intent: TakeDoseIntent(dose: dose)) {
                Label(Localizable.string("doseTake"), icon: .checkmark)
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.teal)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Medium

/// The next few doses, each with its own Take button.
struct NextDoseListView: View {
    private static let visibleCount = 3

    let doses: [UpcomingDose]
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            ForEach(doses.prefix(Self.visibleCount)) { dose in
                HStack(spacing: Spacing.sm) {
                    DoseTimeLabel(dose: dose, now: now)
                        .frame(width: 64, alignment: .leading)

                    VStack(alignment: .leading, spacing: 0) {
                        Text(dose.medicationName)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                        HStack(spacing: Spacing.xxs) {
                            Text(dose.dosage)
                                .foregroundStyle(.secondary)
                            PatientNameLabel(dose: dose)
                        }
                        .font(.caption)
                        .lineLimit(1)
                    }

                    Spacer(minLength: 0)

                    Button(intent: TakeDoseIntent(dose: dose)) {
                        Image(icon: .checkmark)
                            .accessibilityLabel(Localizable.string("doseTake"))
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.circle)
                    .tint(.teal)
                }
            }

            if doses.count > Self.visibleCount {
                Text(Localizable.string("widgetMoreDoses", doses.count - Self.visibleCount))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

// MARK: - Lock Screen

struct NextDoseRectangularView: View {
    let dose: UpcomingDose
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Label {
                Text(dose.scheduledDate, style: .time)
            } icon: {
                Image(icon: dose.isOverdue(at: now) ? .exclamationmarkCircleFill : .pillsFill)
            }
            .font(.headline)
            Text(dose.medicationName)
                .lineLimit(1)
            if let patientName = dose.patientName {
                Text(patientName)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Pieces

/// The dose time, red with "Overdue" once it's past.
struct DoseTimeLabel: View {
    let dose: UpcomingDose
    let now: Date

    var body: some View {
        let overdue = dose.isOverdue(at: now)
        VStack(alignment: .leading, spacing: 0) {
            Text(dose.scheduledDate, style: .time)
                .font(.subheadline.weight(.bold).monospacedDigit())
            Text(Localizable.string(overdue ? "doseOverdue" : "doseUpcoming"))
                .font(.caption2.weight(.medium))
                .textCase(.uppercase)
        }
        .foregroundStyle(overdue ? .red : .secondary)
    }
}

struct PatientNameLabel: View {
    let dose: UpcomingDose

    var body: some View {
        if let patientName = dose.patientName {
            Text(patientName)
                .font(.caption.weight(.medium))
                .foregroundStyle(dose.patientColor?.color ?? .secondary)
                .lineLimit(1)
        }
    }
}

#if DEBUG
    #Preview("Small", as: .systemSmall) {
        NextDoseWidget()
    } timeline: {
        NextDoseEntry(date: .now, doses: UpcomingDose.mocks)
        NextDoseEntry(date: .now, doses: [.mock2, .mock3])
        NextDoseEntry(date: .now, doses: [])
    }

    #Preview("Medium", as: .systemMedium) {
        NextDoseWidget()
    } timeline: {
        NextDoseEntry(date: .now, doses: UpcomingDose.mocks + [.mock4])
        NextDoseEntry(date: .now, doses: [], loadFailed: true)
    }

    #Preview("Lock Screen", as: .accessoryRectangular) {
        NextDoseWidget()
    } timeline: {
        NextDoseEntry(date: .now, doses: [.mock2])
    }

    #Preview("Inline", as: .accessoryInline) {
        NextDoseWidget()
    } timeline: {
        NextDoseEntry(date: .now, doses: [.mock])
    }
#endif
