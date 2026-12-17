//
//  NotificationMocks.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

#if DEBUG
    import Foundation

    /// In-memory `NotificationCenterClient` for tests.
    public actor NotificationCenterClientMock: NotificationCenterClient {
        public struct AddError: Error {}

        public private(set) var pending: [String: ReminderRequest] = [:]
        /// Every request passed to `add`, in order.
        public private(set) var added: [ReminderRequest] = []
        public private(set) var removedIDs: [String] = []
        public private(set) var delivered: [String: ReminderRequest] = [:]
        /// Last value passed to `setBadgeCount`; `nil` if never called.
        public private(set) var badgeCount: Int?
        public var status: NotificationAuthorizationStatus
        public var grantsAuthorization: Bool
        public var failsToAdd = false

        public init(
            pending: [ReminderRequest] = [],
            status: NotificationAuthorizationStatus = .authorized,
            grantsAuthorization: Bool = true
        ) {
            self.pending = Dictionary(pending.map { ($0.id, $0) }, uniquingKeysWith: { _, latest in latest })
            self.status = status
            self.grantsAuthorization = grantsAuthorization
        }

        public func setFailsToAdd(_ fails: Bool) {
            failsToAdd = fails
        }

        /// Moves a pending request to Notification Center, as when it fires.
        public func deliver(_ request: ReminderRequest) {
            pending.removeValue(forKey: request.id)
            delivered[request.id] = request
        }

        // MARK: - NotificationCenterClient

        public func authorizationStatus() async -> NotificationAuthorizationStatus {
            status
        }

        public func requestAuthorization() async throws -> Bool {
            status = grantsAuthorization ? .authorized : .denied
            return grantsAuthorization
        }

        public func pendingReminders() async -> [ReminderRequest] {
            pending.values.sorted { $0.fireDate < $1.fireDate }
        }

        public func add(_ request: ReminderRequest) async throws {
            if failsToAdd { throw AddError() }
            added.append(request)
            pending[request.id] = request
        }

        public func removePending(ids: [String]) async {
            removedIDs += ids
            ids.forEach { pending.removeValue(forKey: $0) }
        }

        public func deliveredReminders() async -> [ReminderRequest] {
            delivered.values.sorted { $0.fireDate < $1.fireDate }
        }

        public func removeDelivered(ids: [String]) async {
            ids.forEach { delivered.removeValue(forKey: $0) }
        }

        public func setBadgeCount(_ count: Int) async throws {
            badgeCount = count
        }
    }

    /// No-op `DoseReminderScheduling` for previews and ViewModel tests.
    public actor DoseReminderSchedulerMock: DoseReminderScheduling {
        public private(set) var reconcileCount = 0
        public private(set) var handled: [(ReminderAction, ReminderRequest)] = []
        public var status: NotificationAuthorizationStatus
        public var error: ReminderError?

        public init(status: NotificationAuthorizationStatus = .authorized, error: ReminderError? = nil) {
            self.status = status
            self.error = error
        }

        public func authorizationStatus() async -> NotificationAuthorizationStatus {
            status
        }

        public func requestAuthorization() async -> Bool {
            status = .authorized
            return true
        }

        public func reconcile() async throws(ReminderError) {
            reconcileCount += 1
            if let error { throw error }
        }

        public func handle(_ action: ReminderAction, for reminder: ReminderRequest) async throws(ReminderError) {
            handled.append((action, reminder))
            if let error { throw error }
        }
    }
#endif
