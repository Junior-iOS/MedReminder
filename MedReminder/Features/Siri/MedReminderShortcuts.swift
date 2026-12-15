//
//  MedReminderShortcuts.swift
//  MedReminder
//
//  Created by NJ Development on 15/12/26.
//

import AppIntents

/// Siri phrases that work without any setup. Translations live in `AppShortcuts.xcstrings`.
///
/// `systemImageName` must be a compile-time literal, so `Icon` can't be used
/// here; keep the names in step with `Icon.pillsFill` and `Icon.checkmarkCircleFill`.
struct MedReminderShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: NextDoseIntent(),
            phrases: [
                "What's my next dose in \(.applicationName)",
                "Next dose in \(.applicationName)"
            ],
            shortTitle: "Next Dose",
            systemImageName: "pills.fill"
        )
        AppShortcut(
            intent: LogDoseIntent(),
            phrases: [
                "Log a dose in \(.applicationName)",
                "Mark a dose as taken in \(.applicationName)"
            ],
            shortTitle: "Log Dose",
            systemImageName: "checkmark.circle.fill"
        )
    }
}
