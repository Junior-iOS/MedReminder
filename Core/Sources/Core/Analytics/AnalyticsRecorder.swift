//
//  AnalyticsRecorder.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

#if DEBUG
    import Foundation

    public struct RecordedAnalyticsEvent: Identifiable, Sendable {
        public let id: UUID
        public let date: Date
        public let name: String
        public let parameters: [String: String]
    }

    /// Local copy of every tracked event, for the debug menu.
    ///
    /// A singleton on purpose, as in CineNow: it exists only in DEBUG, and the
    /// alternative is threading an instance through every `AnalyticsTracking`
    /// default, changing production signatures for a debug screen.
    public final class AnalyticsRecorder: @unchecked Sendable {
        public static let shared = AnalyticsRecorder()

        /// Enough for a test session without growing unbounded.
        private let limit = 300
        private let lock = NSLock()
        private var storage: [RecordedAnalyticsEvent] = []

        private init() {}

        public var events: [RecordedAnalyticsEvent] {
            lock.withLock { storage }
        }

        /// Called from `track`, on any thread.
        public func record(_ event: AnalyticsEvent) {
            let recorded = RecordedAnalyticsEvent(
                id: UUID(),
                date: .now,
                name: event.name,
                parameters: event.parameters.mapValues(\.debugDescription)
            )
            lock.withLock {
                storage.append(recorded)
                if storage.count > limit {
                    storage.removeFirst(storage.count - limit)
                }
            }
        }

        public func clear() {
            lock.withLock { storage.removeAll() }
        }
    }

    private extension AnalyticsValue {
        var debugDescription: String {
            switch self {
            case let .string(value): value
            case let .bool(value): value ? "true" : "false"
            }
        }
    }
#endif
