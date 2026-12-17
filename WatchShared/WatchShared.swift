//
//  WatchShared.swift
//  MedReminderWatch
//
//  Created by NJ Development on 16/12/26.
//

import Core
import WidgetKit

/// Shared by the Watch app and its complication.
enum WatchShared {
    /// The Watch's own container: the iPhone's store never reaches the Watch.
    static let appGroupIdentifier = "group.com.njdevelopment.MedReminder"
    static let nextDoseComplicationKind = "NextDoseComplication"

    static var snapshotStore: any WatchSnapshotStoring {
        UserDefaultsWatchSnapshotStore(suiteName: appGroupIdentifier)
    }
}

/// Redraws the complications after the cached snapshot changed.
struct ComplicationReloader: WidgetReloading {
    func reloadAll() async {
        WidgetCenter.shared.reloadAllTimelines()
    }
}
