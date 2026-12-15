//
//  LogDoseIntent.swift
//  MedReminder
//
//  Created by NJ Development on 15/12/26.
//

import AppIntents
import Core

/// "Log a dose in Med Reminder": marks a pending dose as taken, asking
/// which one only when there is more than one.
struct LogDoseIntent: AppIntent {
    static let title: LocalizedStringResource = "Log Dose as Taken"
    static let description = IntentDescription("Marks a pending dose as taken.")

    /// Siri reads the options aloud, so a short list.
    private static let choiceLimit = 5

    // Optional, so `perform` picks or asks itself: a plain required value
    // prompt can't match a spoken medication name and Siri just fails.
    @Parameter(title: "Dose")
    var dose: DoseEntity?

    @Dependency private var doseActions: any DoseActing

    func perform() async throws -> some IntentResult & ProvidesDialog {
        Log.intents.notice("LogDoseIntent started, dose given: \(dose != nil, privacy: .public)")
        do {
            return try await logDose()
        } catch {
            Log.intents.error("LogDoseIntent failed: \(String(describing: error), privacy: .public)")
            throw error
        }
    }

    // MARK: - Helpers

    private func logDose() async throws -> some IntentResult & ProvidesDialog {
        let chosen: DoseEntity
        if let dose {
            chosen = dose
        } else {
            let pending = try await doseActions.pendingDoses(limit: Self.choiceLimit).map(DoseEntity.init)
            Log.intents.notice("LogDoseIntent pending doses: \(pending.count, privacy: .public)")
            switch pending.count {
            case 0:
                return .result(dialog: IntentDialog(.verbatim(Localizable.string("siriNoPendingDoses"))))
            case 1:
                chosen = pending[0]
            default:
                chosen = try await $dose.requestDisambiguation(among: pending, dialog: "Which dose?")
            }
        }

        try await doseActions.log(medicationID: chosen.dose.medicationID, scheduledDate: chosen.dose.scheduledDate, as: .taken)
        Log.intents.notice("LogDoseIntent logged a dose")
        return .result(dialog: IntentDialog(.verbatim(Localizable.string("siriDoseLogged", chosen.dose.title))))
    }
}
