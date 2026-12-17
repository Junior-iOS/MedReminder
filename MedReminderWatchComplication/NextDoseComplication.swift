//
//  NextDoseComplication.swift
//  MedReminderWatchComplication
//
//  Created by NJ Development on 16/12/26.
//

import Core
import Foundation
import SwiftUI
import WidgetKit

@main
struct MedReminderWatchComplicationBundle: WidgetBundle {
    var body: some Widget {
        NextDoseComplication()
    }
}

struct NextDoseComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WatchShared.nextDoseComplicationKind, provider: NextDoseComplicationProvider(store: WatchShared.snapshotStore)) { entry in
            NextDoseComplicationView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName(Localizable.string("widgetNextDoseName"))
        .description(Localizable.string("complicationNextDoseDescription"))
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline, .accessoryCorner])
    }
}

// MARK: - Entry

struct NextDoseComplicationEntry: TimelineEntry {
    let date: Date
    let dose: UpcomingDose?

    var isOverdue: Bool {
        dose?.isOverdue(at: date) ?? false
    }

    static var placeholder: NextDoseComplicationEntry {
        NextDoseComplicationEntry(
            date: .now,
            dose: UpcomingDose(medicationID: UUID(), medicationName: Localizable.string("widgetNextDoseName"), dosage: "", scheduledDate: .now)
        )
    }

    /// An entry now, at each dose time (turns overdue) and at midnight
    /// (yesterday's doses leave), each showing the dose due by then.
    static func timeline(snapshot: WatchSnapshot?, now: Date, calendar: Calendar = .current) -> [NextDoseComplicationEntry] {
        guard let snapshot else { return [NextDoseComplicationEntry(date: now, dose: nil)] }
        let midnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now.addingTimeInterval(86400)
        let turns = Set(snapshot.doses.map(\.scheduledDate).filter { $0 > now } + [midnight]).sorted()
        return ([now] + turns).map { date in
            NextDoseComplicationEntry(date: date, dose: snapshot.nextDose(at: date, calendar: calendar))
        }
    }
}

// MARK: - Provider

/// Reads the snapshot the Watch app caches; the Watch app reloads it on every change.
struct NextDoseComplicationProvider: TimelineProvider {
    let store: any WatchSnapshotStoring

    func placeholder(in _: Context) -> NextDoseComplicationEntry {
        .placeholder
    }

    // WidgetKit's API for static configurations; the store read is synchronous.
    func getSnapshot(in _: Context, completion: @escaping (NextDoseComplicationEntry) -> Void) {
        let now = Date.now
        completion(NextDoseComplicationEntry(date: now, dose: store.load()?.nextDose(at: now)))
    }

    func getTimeline(in _: Context, completion: @escaping (Timeline<NextDoseComplicationEntry>) -> Void) {
        let entries = NextDoseComplicationEntry.timeline(snapshot: store.load(), now: .now)
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}
