//
//  Schedule+Formatting.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import Foundation

extension TimeOfDay {
    /// This time on `day`, for pickers and formatting.
    func date(on day: Date = .now, calendar: Calendar = .current) -> Date {
        calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
    }

    func formatted(calendar: Calendar = .current) -> String {
        date(calendar: calendar).formatted(date: .omitted, time: .shortened)
    }
}

extension Weekday {
    func shortName(calendar: Calendar = .current) -> String {
        let symbols = calendar.shortWeekdaySymbols
        let index = rawValue - 1
        return symbols.indices.contains(index) ? symbols[index] : ""
    }

    func veryShortName(calendar: Calendar = .current) -> String {
        let symbols = calendar.veryShortWeekdaySymbols
        let index = rawValue - 1
        return symbols.indices.contains(index) ? symbols[index] : ""
    }

    /// Every weekday, starting on the locale's first day of the week.
    static func ordered(calendar: Calendar = .current) -> [Weekday] {
        let all = Weekday.allCases
        let first = max(0, calendar.firstWeekday - 1)
        return Array(all[first...] + all[..<first])
    }
}

extension DoseSchedule {
    var summary: String {
        switch self {
        case let .interval(hours):
            return hours == 1
                ? Localizable.string("scheduleEveryHour")
                : Localizable.string("scheduleEveryHours", hours)
        case let .fixedTimes(times, weekdays):
            let timesText = times.map { $0.formatted() }.formatted(.list(type: .and))
            let daysText = weekdays == Weekday.everyDay
                ? Localizable.string("scheduleEveryDay")
                : Weekday.ordered().filter(weekdays.contains).map { $0.shortName() }.formatted(.list(type: .and))
            return Localizable.string("scheduleTimesOnDays", timesText, daysText)
        }
    }
}

extension Medication {
    /// Shown instead of the schedule when the medication won't remind anymore.
    var statusText: String? {
        if !isActive { return Localizable.string("medicationPaused") }
        if hasEnded() { return Localizable.string("medicationEnded") }
        return nil
    }
}
