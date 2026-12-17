//
//  WatchSessionTransport.swift
//  MedReminderWatch
//
//  Created by NJ Development on 16/12/26.
//

import Core
import Foundation
import Synchronization
import WatchConnectivity

/// WatchConnectivity on the Watch: messages to the phone and the snapshots it pushes.
final class WatchSessionTransport: NSObject, WatchTransport, Sendable {
    let incoming: AsyncStream<Data>
    private let continuation: AsyncStream<Data>.Continuation
    private let activation = Mutex(Activation())

    private struct Activation {
        var isComplete = false
        /// Sends started before activation completed.
        var waiters: [CheckedContinuation<Void, Never>] = []
    }

    override init() {
        (incoming, continuation) = AsyncStream<Data>.makeStream(bufferingPolicy: .bufferingNewest(1))
        super.init()
    }

    func activate() {
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    // MARK: - WatchTransport

    func send(_ data: Data) async throws(WatchSyncError) -> Data {
        await waitForActivation()
        do {
            // WatchConnectivity calls exactly one of the two handlers.
            return try await withCheckedThrowingContinuation { continuation in
                WCSession.default.sendMessageData(data) { reply in
                    continuation.resume(returning: reply)
                } errorHandler: { error in
                    continuation.resume(throwing: error)
                }
            }
        } catch {
            Log.watch.info("Send to phone failed: \(error.localizedDescription, privacy: .public)")
            throw .sendFailed
        }
    }

    func queue(_ data: Data) async throws(WatchSyncError) {
        await waitForActivation()
        guard WCSession.default.activationState == .activated else {
            Log.watch.error("Queue to phone failed: session not activated")
            throw .sendFailed
        }
        WCSession.default.transferUserInfo([WatchPayload.key: data])
    }

    // MARK: - Helpers

    private func waitForActivation() async {
        await withCheckedContinuation { continuation in
            let isComplete = activation.withLock { state in
                if !state.isComplete {
                    state.waiters.append(continuation)
                }
                return state.isComplete
            }
            if isComplete {
                continuation.resume()
            }
        }
    }

    private func receive(_ context: [String: Any]) {
        guard let data = context[WatchPayload.key] as? Data else { return }
        continuation.yield(data)
    }
}

// MARK: - WCSessionDelegate

extension WatchSessionTransport: WCSessionDelegate {
    func session(_ session: WCSession, activationDidCompleteWith _: WCSessionActivationState, error: (any Error)?) {
        if let error {
            Log.watch.error("Watch session activation failed: \(error.localizedDescription, privacy: .public)")
        }
        // Waiters resume even after a failure: their send fails instead of hanging.
        let waiters = activation.withLock { state in
            state.isComplete = true
            defer { state.waiters.removeAll() }
            return state.waiters
        }
        waiters.forEach { $0.resume() }

        // The last snapshot the phone pushed while the app was closed.
        receive(session.receivedApplicationContext)
    }

    func session(_: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        receive(applicationContext)
    }
}
