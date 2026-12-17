//
//  PhoneWatchSession.swift
//  MedReminder
//
//  Created by NJ Development on 16/12/26.
//

import Core
import Foundation
import WatchConnectivity

/// WatchConnectivity on the phone: answers the Watch's messages and pushes
/// the pending doses to it. A `WidgetReloading`, so every widget reload
/// brings the Watch up to date too.
final class PhoneWatchSession: NSObject, WidgetReloading, Sendable {
    private let handler: WatchRequestHandler

    init(handler: WatchRequestHandler) {
        self.handler = handler
        super.init()
    }

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    // MARK: - WidgetReloading

    func reloadAll() async {
        guard Self.canReachWatchApp else { return }
        do {
            try await push(handler.snapshot())
        } catch {
            Log.watch.error("Watch snapshot load failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    // MARK: - Helpers

    private static var canReachWatchApp: Bool {
        let session = WCSession.default
        return WCSession.isSupported() && session.activationState == .activated && session.isPaired && session.isWatchAppInstalled
    }

    /// The application context keeps only the latest snapshot, delivered even
    /// when the Watch app opens later.
    private func push(_ snapshot: WatchSnapshot) {
        guard Self.canReachWatchApp else { return }
        do {
            try WCSession.default.updateApplicationContext(WatchPayload.dictionary(snapshot))
        } catch {
            Log.watch.error("Watch snapshot push failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func answer(_ data: Data) async -> Data {
        let reply: WatchReply
        do {
            reply = try await handler.reply(to: WatchPayload.decode(WatchMessage.self, from: data))
        } catch {
            // An unreadable message saved nothing: the Watch shows the dose again.
            reply = .logFailed
        }
        if case let .snapshot(snapshot) = reply {
            push(snapshot)
        }
        return (try? WatchPayload.encode(reply)) ?? Data()
    }
}

// MARK: - WCSessionDelegate

extension PhoneWatchSession: WCSessionDelegate {
    func session(_: WCSession, activationDidCompleteWith _: WCSessionActivationState, error: (any Error)?) {
        if let error {
            Log.watch.error("Phone session activation failed: \(error.localizedDescription, privacy: .public)")
            return
        }
        Task { await reloadAll() }
    }

    func sessionDidBecomeInactive(_: WCSession) {
        // Required on iOS; nothing to flush, the next push follows activation.
    }

    /// The user switched to another Watch: activate again for the new one.
    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    func session(_: WCSession, didReceiveMessageData messageData: Data, replyHandler: @escaping (Data) -> Void) {
        // Called once, from any thread; the Task only moves it past the await.
        nonisolated(unsafe) let reply = replyHandler
        Task {
            await reply(answer(messageData))
        }
    }

    /// Answers queued while the phone was out of reach.
    func session(_: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        guard let data = userInfo[WatchPayload.key] as? Data else { return }
        Task {
            _ = await answer(data)
        }
    }
}
