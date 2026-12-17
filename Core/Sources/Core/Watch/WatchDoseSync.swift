//
//  WatchDoseSync.swift
//  Core
//
//  Created by NJ Development on 16/12/26.
//

import Foundation

/// The Watch's view of the phone's doses: cached snapshot, refresh and answers.
public protocol WatchDoseSyncing: Sendable {
    /// The snapshot saved on the Watch; `nil` before the first sync.
    func cachedSnapshot() async -> WatchSnapshot?
    /// Asks the phone for its doses and caches them.
    func refresh() async throws(WatchSyncError) -> WatchSnapshot
    /// Drops the dose from the cache at once and sends the answer to the phone,
    /// queued when it can't be reached. Returns what the Watch should show.
    func log(_ dose: UpcomingDose, as status: DoseStatus) async throws(WatchSyncError) -> WatchSnapshot
    /// Snapshots the phone pushes on its own. One listener at a time.
    func updates() async -> AsyncStream<WatchSnapshot>
}

/// Moves encoded payloads between the Watch and the phone; WatchConnectivity
/// in the Watch app, a mock in tests.
public protocol WatchTransport: Sendable {
    /// Payloads the phone pushes, e.g. its application context.
    var incoming: AsyncStream<Data> { get }
    /// Sends now and returns the phone's reply; `.sendFailed` when it can't be reached.
    func send(_ data: Data) async throws(WatchSyncError) -> Data
    /// Queues for delivery whenever the phone is reachable again.
    func queue(_ data: Data) async throws(WatchSyncError)
}

public actor WatchDoseSync: WatchDoseSyncing {
    private let transport: any WatchTransport
    private let store: any WatchSnapshotStoring
    private let complications: any WidgetReloading
    /// Doses answered here that the phone hasn't confirmed yet. A reply to an
    /// earlier message still lists them, and they mustn't come back on screen.
    private var inFlight: Set<String> = []
    private var continuation: AsyncStream<WatchSnapshot>.Continuation?
    private var listening: Task<Void, Never>?

    public init(transport: any WatchTransport, store: any WatchSnapshotStoring, complications: any WidgetReloading) {
        self.transport = transport
        self.store = store
        self.complications = complications
    }

    /// Starts applying what the phone pushes. Idempotent.
    public func start() {
        guard listening == nil else { return }
        let incoming = transport.incoming
        listening = Task { [weak self] in
            for await data in incoming {
                await self?.receive(data)
            }
        }
    }

    // MARK: - WatchDoseSyncing

    public func cachedSnapshot() -> WatchSnapshot? {
        store.load()
    }

    public func refresh() async throws(WatchSyncError) -> WatchSnapshot {
        let reply = try await send(.requestSnapshot)
        guard case let .snapshot(snapshot) = reply else { throw .phoneFailed }
        return await apply(snapshot)
    }

    public func log(_ dose: UpcomingDose, as status: DoseStatus) async throws(WatchSyncError) -> WatchSnapshot {
        let message = WatchMessage.log(dose, as: status)
        inFlight.insert(dose.id)
        defer { inFlight.remove(dose.id) }

        let optimistic = await apply(store.load() ?? WatchSnapshot(doses: []))

        let reply: WatchReply
        do {
            reply = try await send(message)
        } catch .sendFailed {
            do {
                try await transport.queue(WatchPayload.encode(message))
                return optimistic
            } catch {
                await restore(dose)
                throw .sendFailed
            }
        } catch {
            await restore(dose)
            throw error
        }

        switch reply {
        case let .snapshot(snapshot):
            inFlight.remove(dose.id)
            return await apply(snapshot)
        case .loadFailed:
            // Saved on the phone; the next snapshot brings the rest up to date.
            return optimistic
        case .logFailed:
            await restore(dose)
            throw .phoneFailed
        }
    }

    public func updates() -> AsyncStream<WatchSnapshot> {
        continuation?.finish()
        let (stream, continuation) = AsyncStream<WatchSnapshot>.makeStream(bufferingPolicy: .bufferingNewest(1))
        self.continuation = continuation
        return stream
    }

    // MARK: - Helpers

    private func send(_ message: WatchMessage) async throws(WatchSyncError) -> WatchReply {
        let data = try await transport.send(WatchPayload.encode(message))
        return try WatchPayload.decode(WatchReply.self, from: data)
    }

    func receive(_ data: Data) async {
        guard let snapshot = try? WatchPayload.decode(WatchSnapshot.self, from: data) else { return }
        let shown = await apply(snapshot)
        continuation?.yield(shown)
    }

    /// Saves the snapshot without doses still in flight and redraws the complications.
    @discardableResult
    private func apply(_ snapshot: WatchSnapshot) async -> WatchSnapshot {
        let shown = inFlight.reduce(snapshot) { $0.removing(doseID: $1) }
        store.save(shown)
        await complications.reloadAll()
        return shown
    }

    /// Shows a dose again after its answer was lost.
    private func restore(_ dose: UpcomingDose) async {
        inFlight.remove(dose.id)
        let current = store.load() ?? WatchSnapshot(doses: [])
        await apply(current.inserting(dose))
    }
}
