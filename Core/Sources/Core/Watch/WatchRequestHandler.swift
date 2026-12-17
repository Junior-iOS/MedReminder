//
//  WatchRequestHandler.swift
//  Core
//
//  Created by NJ Development on 16/12/26.
//

import Foundation

/// The phone's answer to a `WatchMessage`.
public enum WatchReply: Codable, Hashable, Sendable {
    case snapshot(WatchSnapshot)
    /// The dose couldn't be saved; the Watch shows it again.
    case logFailed
    /// The doses couldn't be read; after a log, the dose itself was saved.
    case loadFailed
}

/// Answers the Watch on the phone. The WatchConnectivity side lives in the app.
public struct WatchRequestHandler: Sendable {
    private let doseActions: any DoseActing
    private let now: @Sendable () -> Date

    public init(doseActions: any DoseActing, now: @escaping @Sendable () -> Date = { .now }) {
        self.doseActions = doseActions
        self.now = now
    }

    /// Every pending dose: the Watch filters by day itself, so a snapshot
    /// sent late at night still has tomorrow's first dose for the complication.
    public func snapshot() async throws(DoseActionError) -> WatchSnapshot {
        try await WatchSnapshot(doses: doseActions.pendingDoses(limit: nil), createdAt: now())
    }

    public func reply(to message: WatchMessage) async -> WatchReply {
        if case let .log(medicationID, scheduledDate, status) = message {
            do {
                try await doseActions.log(medicationID: medicationID, scheduledDate: scheduledDate, as: status)
            } catch {
                return .logFailed
            }
        }

        do {
            return try await .snapshot(snapshot())
        } catch {
            return .loadFailed
        }
    }
}
