//
//  TakeDoseIntent.swift
//  MedReminder
//
//  Created by NJ Development on 15/12/26.
//

import AppIntents
import Core
import Foundation

/// The widget's Take button. Plain parameters instead of an entity, so a
/// tap never waits on a query nor fails because the dose left the list.
struct TakeDoseIntent: AppIntent {
    static let title: LocalizedStringResource = "Take Dose"
    // Only the widget calls it; Siri uses `LogDoseIntent`.
    static let isDiscoverable = false

    @Parameter(title: "Medication")
    var medicationID: String

    @Parameter(title: "Time")
    var scheduledDate: Date

    @Dependency private var doseActions: any DoseActing

    init() {}

    init(dose: UpcomingDose) {
        medicationID = dose.medicationID.uuidString
        scheduledDate = dose.scheduledDate
    }

    func perform() async throws -> some IntentResult {
        guard let id = UUID(uuidString: medicationID) else {
            Log.app.error("Take dose with malformed medication id")
            return .result()
        }
        try await doseActions.log(medicationID: id, scheduledDate: scheduledDate, as: .taken)
        return .result()
    }
}
