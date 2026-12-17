//
//  WatchDependencies.swift
//  MedReminderWatch
//
//  Created by NJ Development on 16/12/26.
//

import Core

/// Composition root of the Watch app: builds the live implementations once, at launch.
@MainActor
final class WatchDependencies {
    let sync: WatchDoseSync
    private let transport = WatchSessionTransport()

    init() {
        sync = WatchDoseSync(transport: transport, store: WatchShared.snapshotStore, complications: ComplicationReloader())
        transport.activate()
        Task { [sync] in await sync.start() }
    }
}
