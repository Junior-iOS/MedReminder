//
//  NextDoseComplicationView.swift
//  MedReminderWatchComplication
//
//  Created by NJ Development on 16/12/26.
//

import Core
import SwiftUI
import WidgetKit

struct NextDoseComplicationView: View {
    let entry: NextDoseComplicationEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            circular
        case .accessoryInline:
            inline
        case .accessoryCorner:
            corner
        default:
            rectangular
        }
    }

    // MARK: - Families

    private var circular: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Image(icon: entry.dose == nil ? .checkmark : .pillsFill)
                    .font(.body)
                    .widgetAccentable()
                if entry.dose != nil {
                    Text(timeText)
                        .font(.system(.caption2, design: .rounded))
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                }
            }
            .padding(2)
        }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            if let dose = entry.dose {
                Label(timeText, icon: .pillsFill)
                    .font(.headline)
                    .widgetAccentable()
                Text(dose.medicationName)
                    .font(.body)
                    .lineLimit(1)
                Text(dose.patientName ?? dose.dosage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            } else {
                Label(Localizable.string("widgetAllDoneTitle"), icon: .checkmarkCircleFill)
                    .font(.headline)
                    .widgetAccentable()
                Text(Localizable.string("widgetAllDoneMessage"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var inline: some View {
        if let dose = entry.dose {
            Label(Localizable.string("widgetInlineDose", timeText, dose.title), icon: .pillsFill)
        } else {
            Label(Localizable.string("complicationAllDone"), icon: .checkmarkCircleFill)
        }
    }

    private var corner: some View {
        Image(icon: entry.dose == nil ? .checkmark : .pillsFill)
            .font(.title3)
            .widgetAccentable()
            .widgetLabel {
                if let dose = entry.dose {
                    Text(Localizable.string("widgetInlineDose", timeText, dose.medicationName))
                } else {
                    Text(Localizable.string("complicationAllDone"))
                }
            }
    }

    // MARK: - Helpers

    /// "Overdue" once the dose time passed, its time before that.
    private var timeText: String {
        guard let dose = entry.dose else { return "" }
        return entry.isOverdue
            ? Localizable.string("doseOverdue")
            : dose.scheduledDate.formatted(date: .omitted, time: .shortened)
    }
}

#if DEBUG
    #Preview("Rectangular", as: .accessoryRectangular) {
        NextDoseComplication()
    } timeline: {
        NextDoseComplicationEntry(date: .now, dose: .mock2)
        NextDoseComplicationEntry(date: .now, dose: .mock)
        NextDoseComplicationEntry(date: .now, dose: nil)
    }

    #Preview("Circular", as: .accessoryCircular) {
        NextDoseComplication()
    } timeline: {
        NextDoseComplicationEntry(date: .now, dose: .mock2)
        NextDoseComplicationEntry(date: .now, dose: nil)
    }

    #Preview("Inline", as: .accessoryInline) {
        NextDoseComplication()
    } timeline: {
        NextDoseComplicationEntry(date: .now, dose: .mock3)
    }

    #Preview("Corner", as: .accessoryCorner) {
        NextDoseComplication()
    } timeline: {
        NextDoseComplicationEntry(date: .now, dose: .mock2)
    }
#endif
