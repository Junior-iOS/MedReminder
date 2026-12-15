//
//  FirebaseAnalyticsService.swift
//  FirebaseServices
//
//  Created by NJ Development on 15/12/26.
//

import Core
import FirebaseAnalytics
import FirebaseCore

/// Sends the event catalog to Firebase Analytics.
///
/// Events carry no health data (no medication or patient names), only
/// what the user did. Configuration is `FirebaseBootstrap`'s job.
public struct FirebaseAnalyticsService: AnalyticsTracking {
    public init() {}

    public func track(_ event: AnalyticsEvent) {
        #if DEBUG
            // The SDK doesn't expose what it sent; the copy feeds the debug menu.
            AnalyticsRecorder.shared.record(event)
        #endif

        guard FirebaseApp.app() != nil else { return }
        Analytics.logEvent(event.name, parameters: event.parameters.mapValues(\.firebaseValue))
    }
}

private extension AnalyticsValue {
    /// Firebase takes strings and numbers; a Bool as 0/1 still aggregates.
    var firebaseValue: Any {
        switch self {
        case let .string(value): value
        case let .bool(value): value ? 1 : 0
        }
    }
}
