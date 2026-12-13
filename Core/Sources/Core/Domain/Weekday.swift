//
//  Weekday.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

import Foundation

/// Raw values match `Calendar.Component.weekday` (Sunday = 1).
public enum Weekday: Int, Codable, CaseIterable, Comparable, Sendable {
    case sunday = 1
    case monday
    case tuesday
    case wednesday
    case thursday
    case friday
    case saturday

    public static let everyDay = Set(Weekday.allCases)

    public init?(date: Date, calendar: Calendar = .current) {
        self.init(rawValue: calendar.component(.weekday, from: date))
    }

    // MARK: - Comparable

    public static func < (lhs: Weekday, rhs: Weekday) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
