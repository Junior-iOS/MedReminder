//
//  AnalyticsTracking.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

/// Usage events.
///
/// The protocol lives in Core and the Firebase implementation in its own
/// package, so ViewModels never import an analytics SDK.
public protocol AnalyticsTracking: Sendable {
    func track(_ event: AnalyticsEvent)
}

/// Default for previews, tests and targets without an analytics SDK, so a
/// `#Preview` never sends an event.
public struct NoOpAnalyticsService: AnalyticsTracking {
    public init() {}

    public func track(_: AnalyticsEvent) {}
}
