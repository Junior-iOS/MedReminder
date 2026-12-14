//
//  ReminderError.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

import Foundation

public enum ReminderError: LocalizedError, Equatable {
    /// Medications or dose logs couldn't be read.
    case loadFailed
    /// At least one notification couldn't be added.
    case schedulingFailed
    /// The dose answered from a notification couldn't be saved.
    case logFailed

    public var errorDescription: String? {
        switch self {
        case .loadFailed, .schedulingFailed:
            Localizable.string("reminderSchedulingFailed")
        case .logFailed:
            Localizable.string("reminderLogFailed")
        }
    }
}
