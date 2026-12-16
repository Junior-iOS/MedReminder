//
//  NextDoseIntent.swift
//  MedReminder
//
//  Created by NJ Development on 15/12/26.
//

import AppIntents
import Core
import Foundation

/// "What's my next dose in Med Reminder": speaks the next pending dose and
/// shows the next few.
struct NextDoseIntent: AppIntent {
    static let title: LocalizedStringResource = "Next Dose"
    static let description = IntentDescription("Tells you which dose is next.")

    private static let snippetLimit = 3

    @Dependency private var doseActions: any DoseActing

    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        Log.intents.notice("NextDoseIntent started")
        let doses = try await doseActions.pendingDoses(limit: Self.snippetLimit)
        return .result(
            dialog: IntentDialog(.verbatim(Self.message(for: doses.first, now: .now))),
            view: NextDosesSnippetView(doses: doses, now: .now)
        )
    }

    // MARK: - Helpers

    static func message(for dose: UpcomingDose?, now: Date) -> String {
        guard let dose else { return Localizable.string("siriNoPendingDoses") }
        let time = dose.scheduledDate.formatted(date: .omitted, time: .shortened)
        let key = dose.isOverdue(at: now) ? "siriOverdueDose" : "siriNextDose"
        return Localizable.string(key, dose.title, time)
    }
}
