//
//  DoseSchedule.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

import Foundation

/// When a medication must be taken.
public enum DoseSchedule: Codable, Hashable, Sendable {
    /// Every `hours` hours, counted from the medication's start date.
    case interval(hours: Int)
    /// At the given times, on the given weekdays. An empty set yields no doses.
    case fixedTimes([TimeOfDay], weekdays: Set<Weekday>)

    // MARK: - Occurrences

    /// Dose dates in `[lower, upper)`, with `anchor` as the first interval dose.
    func occurrences(
        from lower: Date,
        to upper: Date,
        anchor: Date,
        calendar: Calendar
    ) -> [Date] {
        guard lower < upper else { return [] }

        switch self {
        case let .interval(hours):
            return intervalOccurrences(every: hours, from: lower, to: upper, anchor: anchor)
        case let .fixedTimes(times, weekdays):
            return fixedOccurrences(times: times, weekdays: weekdays, from: lower, to: upper, calendar: calendar)
        }
    }

    private func intervalOccurrences(every hours: Int, from lower: Date, to upper: Date, anchor: Date) -> [Date] {
        guard hours > 0 else { return [] }

        let step = TimeInterval(hours) * 3600
        // Each dose is computed from the anchor, not the previous dose,
        // so the same occurrence always yields the exact same Date.
        var index = max(0, (lower.timeIntervalSince(anchor) / step).rounded(.up))
        var dates: [Date] = []
        var date = anchor.addingTimeInterval(index * step)

        while date < upper {
            dates.append(date)
            index += 1
            date = anchor.addingTimeInterval(index * step)
        }
        return dates
    }

    private func fixedOccurrences(
        times: [TimeOfDay],
        weekdays: Set<Weekday>,
        from lower: Date,
        to upper: Date,
        calendar: Calendar
    ) -> [Date] {
        guard !times.isEmpty, !weekdays.isEmpty else { return [] }

        let sortedTimes = Set(times).sorted()
        var dates: [Date] = []
        var day = calendar.startOfDay(for: lower)

        while day < upper {
            if let weekday = Weekday(date: day, calendar: calendar), weekdays.contains(weekday) {
                for time in sortedTimes {
                    guard let date = calendar.date(bySettingHour: time.hour, minute: time.minute, second: 0, of: day),
                          date >= lower, date < upper else { continue }
                    dates.append(date)
                }
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return dates
    }
}
