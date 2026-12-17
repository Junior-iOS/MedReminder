//
//  WatchSnapshot.swift
//  Core
//
//  Created by NJ Development on 16/12/26.
//

import Foundation

/// The phone's pending doses as sent to the Watch, which has no store of its own.
public struct WatchSnapshot: Codable, Hashable, Sendable {
    /// Unanswered doses from the start of the phone's day, a day ahead.
    public let doses: [UpcomingDose]
    public let createdAt: Date

    public init(doses: [UpcomingDose], createdAt: Date = .now) {
        self.doses = doses.sorted { $0.scheduledDate < $1.scheduledDate }
        self.createdAt = createdAt
    }

    // MARK: - Reading

    /// The doses of the day `now` falls in. A snapshot from yesterday shows none
    /// of yesterday's doses, which the phone no longer lists either.
    public func todayDoses(at now: Date = .now, calendar: Calendar = .current) -> [UpcomingDose] {
        doses.filter { calendar.isDate($0.scheduledDate, inSameDayAs: now) }
    }

    /// The dose a complication shows: the earliest one from today on.
    public func nextDose(at now: Date = .now, calendar: Calendar = .current) -> UpcomingDose? {
        let startOfDay = calendar.startOfDay(for: now)
        return doses.first { $0.scheduledDate >= startOfDay }
    }

    // MARK: - Changing

    /// Without the dose answered on the Watch, before the phone confirms it.
    public func removing(doseID: String) -> WatchSnapshot {
        WatchSnapshot(doses: doses.filter { $0.id != doseID }, createdAt: createdAt)
    }

    /// With the dose back, when its answer couldn't reach the phone.
    public func inserting(_ dose: UpcomingDose) -> WatchSnapshot {
        guard !doses.contains(where: { $0.id == dose.id }) else { return self }
        return WatchSnapshot(doses: doses + [dose], createdAt: createdAt)
    }
}
