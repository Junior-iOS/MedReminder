//
//  NextDoseWidget.swift
//  MedReminderWidgets
//
//  Created by NJ Development on 15/12/26.
//

import AppIntents
import Core
import Foundation
import SwiftUI
import WidgetKit

struct NextDoseWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: WidgetKind.nextDose, intent: NextDoseConfigurationIntent.self, provider: NextDoseProvider(doseActions: WidgetDependencies.live.doseActions)) { entry in
            NextDoseWidgetView(entry: entry)
        }
        .configurationDisplayName(Localizable.string("widgetNextDoseName"))
        .description(Localizable.string("widgetNextDoseDescription"))
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

// MARK: - Entry

struct NextDoseEntry: TimelineEntry {
    let date: Date
    /// Pending doses, overdue first; judged against `date`.
    let doses: [UpcomingDose]
    var loadFailed = false

    /// Redacted while the widget loads, so its text never shows.
    static var placeholder: NextDoseEntry {
        let doses = (1 ... 3).map { hour in
            UpcomingDose(
                medicationID: UUID(),
                medicationName: Localizable.string("widgetNextDoseName"),
                dosage: "",
                scheduledDate: .now.addingTimeInterval(Double(hour) * 3600)
            )
        }
        return NextDoseEntry(date: .now, doses: doses)
    }

    /// One entry now and one at each dose time, so a dose turns overdue on time.
    static func timeline(doses: [UpcomingDose], now: Date) -> [NextDoseEntry] {
        let turns = Set(doses.map(\.scheduledDate).filter { $0 > now }).sorted()
        return ([now] + turns).map { NextDoseEntry(date: $0, doses: doses) }
    }
}

// MARK: - Provider

struct NextDoseProvider: AppIntentTimelineProvider {
    /// Retry soon after a failed load instead of waiting for midnight.
    private static let retryInterval: TimeInterval = 15 * 60

    /// Injected: `@AppDependency` crashes outside intents and entity queries.
    let doseActions: any DoseActing

    func placeholder(in _: Context) -> NextDoseEntry {
        .placeholder
    }

    // The gallery shows the user's real doses: they're on the device already.
    func snapshot(for configuration: NextDoseConfigurationIntent, in _: Context) async -> NextDoseEntry {
        await load(for: configuration, now: .now).entry
    }

    func timeline(for configuration: NextDoseConfigurationIntent, in _: Context) async -> Timeline<NextDoseEntry> {
        let now = Date.now
        let result = await load(for: configuration, now: now)
        guard !result.entry.loadFailed else {
            return Timeline(entries: [result.entry], policy: .after(now.addingTimeInterval(Self.retryInterval)))
        }

        // Past midnight yesterday's missed doses leave the list.
        let calendar = Calendar.current
        let midnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now.addingTimeInterval(86400)
        return Timeline(entries: NextDoseEntry.timeline(doses: result.doses, now: now), policy: .after(midnight))
    }

    // MARK: - Helpers

    private func load(for configuration: NextDoseConfigurationIntent, now: Date) async -> (entry: NextDoseEntry, doses: [UpcomingDose]) {
        do {
            let patientID = configuration.patient?.id
            let doses = try await doseActions.pendingDoses(limit: nil)
                .filter { patientID == nil || $0.patientID == patientID }
            return (NextDoseEntry(date: now, doses: doses), doses)
        } catch {
            return (NextDoseEntry(date: now, doses: [], loadFailed: true), [])
        }
    }
}
