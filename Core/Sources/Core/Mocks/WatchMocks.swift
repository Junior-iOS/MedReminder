//
//  WatchMocks.swift
//  Core
//
//  Created by NJ Development on 16/12/26.
//

#if DEBUG
    import Foundation

    public extension WatchSnapshot {
        static let mock = WatchSnapshot(doses: UpcomingDose.mocks)
        static let empty = WatchSnapshot(doses: [])
    }

    /// Answers like the phone, from a fixed list of doses.
    public actor WatchDoseSyncMock: WatchDoseSyncing {
        public private(set) var snapshot: WatchSnapshot?
        public private(set) var logged: [(dose: UpcomingDose, status: DoseStatus)] = []
        private let refreshError: WatchSyncError?
        private let logError: WatchSyncError?

        public init(snapshot: WatchSnapshot? = .mock, refreshError: WatchSyncError? = nil, logError: WatchSyncError? = nil) {
            self.snapshot = snapshot
            self.refreshError = refreshError
            self.logError = logError
        }

        public func cachedSnapshot() -> WatchSnapshot? {
            snapshot
        }

        public func refresh() throws(WatchSyncError) -> WatchSnapshot {
            if let refreshError { throw refreshError }
            return snapshot ?? .empty
        }

        public func log(_ dose: UpcomingDose, as status: DoseStatus) throws(WatchSyncError) -> WatchSnapshot {
            if let logError { throw logError }
            logged.append((dose, status))
            let updated = (snapshot ?? .empty).removing(doseID: dose.id)
            snapshot = updated
            return updated
        }

        public func updates() -> AsyncStream<WatchSnapshot> {
            AsyncStream { $0.finish() }
        }
    }

    /// Replies with canned payloads and records what was sent and queued.
    public actor WatchTransportMock: WatchTransport {
        public nonisolated let incoming: AsyncStream<Data>
        public nonisolated let incomingContinuation: AsyncStream<Data>.Continuation
        public private(set) var sent: [Data] = []
        public private(set) var queued: [Data] = []
        private var reply: Result<Data, WatchSyncError>
        private let queueError: WatchSyncError?

        public init(reply: Result<Data, WatchSyncError>, queueError: WatchSyncError? = nil) {
            (incoming, incomingContinuation) = AsyncStream<Data>.makeStream()
            self.reply = reply
            self.queueError = queueError
        }

        public func setReply(_ reply: Result<Data, WatchSyncError>) {
            self.reply = reply
        }

        public func send(_ data: Data) throws(WatchSyncError) -> Data {
            sent.append(data)
            return try reply.get()
        }

        public func queue(_ data: Data) throws(WatchSyncError) {
            if let queueError { throw queueError }
            queued.append(data)
        }
    }

    /// Keeps the snapshot in memory.
    public final class WatchSnapshotStoreMock: WatchSnapshotStoring, @unchecked Sendable {
        // Tests drive it from one task at a time.
        private var snapshot: WatchSnapshot?

        public init(snapshot: WatchSnapshot? = nil) {
            self.snapshot = snapshot
        }

        public func load() -> WatchSnapshot? {
            snapshot
        }

        public func save(_ snapshot: WatchSnapshot) {
            self.snapshot = snapshot
        }
    }

    /// Serves fixed pending doses and records answers.
    public actor DoseActionMock: DoseActing {
        public private(set) var doses: [UpcomingDose]
        public private(set) var logged: [DoseLog] = []
        private let loadError: DoseActionError?
        private let logError: DoseActionError?

        public init(doses: [UpcomingDose] = UpcomingDose.mocks, loadError: DoseActionError? = nil, logError: DoseActionError? = nil) {
            self.doses = doses
            self.loadError = loadError
            self.logError = logError
        }

        public func pendingDoses(limit: Int?) throws(DoseActionError) -> [UpcomingDose] {
            if let loadError { throw loadError }
            return limit.map { Array(doses.prefix($0)) } ?? doses
        }

        public func log(medicationID: UUID, scheduledDate: Date, as status: DoseStatus) throws(DoseActionError) {
            if let logError { throw logError }
            logged.append(DoseLog(medicationID: medicationID, scheduledDate: scheduledDate, status: status))
            doses.removeAll { $0.medicationID == medicationID && $0.scheduledDate == scheduledDate }
        }
    }
#endif
