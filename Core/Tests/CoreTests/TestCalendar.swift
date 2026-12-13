//
//  TestCalendar.swift
//  CoreTests
//
//  Created by NJ Development on 13/12/26.
//

import Foundation
import Testing

/// Gregorian calendar in GMT, so tests don't depend on the machine's time zone.
enum TestCalendar {
    static let gmt: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()

    static func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) throws -> Date {
        let components = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)
        return try #require(gmt.date(from: components))
    }
}
