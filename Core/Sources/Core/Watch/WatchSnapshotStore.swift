//
//  WatchSnapshotStore.swift
//  Core
//
//  Created by NJ Development on 16/12/26.
//

import Foundation

/// The last snapshot on the Watch, so the app and the complication work offline.
public protocol WatchSnapshotStoring: Sendable {
    func load() -> WatchSnapshot?
    func save(_ snapshot: WatchSnapshot)
}

/// Keeps the snapshot in a `UserDefaults` suite: the Watch's App Group, shared
/// by the app and its complication.
public struct UserDefaultsWatchSnapshotStore: WatchSnapshotStoring {
    static let key = "watchSnapshot"

    // The suite name, not the instance, which isn't `Sendable`.
    private let suiteName: String?

    /// `nil` uses the standard defaults.
    public init(suiteName: String?) {
        self.suiteName = suiteName
    }

    public func load() -> WatchSnapshot? {
        guard let data = defaults.data(forKey: Self.key) else { return nil }
        return try? WatchPayload.decode(WatchSnapshot.self, from: data)
    }

    public func save(_ snapshot: WatchSnapshot) {
        // A failed encode is logged by `WatchPayload`; the previous snapshot stays.
        guard let data = try? WatchPayload.encode(snapshot) else { return }
        defaults.set(data, forKey: Self.key)
    }

    private var defaults: UserDefaults {
        suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
    }
}
