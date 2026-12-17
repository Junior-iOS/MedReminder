//
//  WatchTodayViewModel.swift
//  MedReminderWatch
//
//  Created by NJ Development on 16/12/26.
//

import Core
import Foundation

@MainActor
@Observable
final class WatchTodayViewModel {
    private(set) var snapshot: WatchSnapshot?
    private(set) var isRefreshing = false
    /// Grows with each confirmed answer, for the haptic.
    private(set) var answeredCount = 0
    var errorMessage: String?

    private let sync: any WatchDoseSyncing
    private let calendar: Calendar
    private let now: () -> Date

    init(sync: any WatchDoseSyncing, calendar: Calendar = .current, now: @escaping () -> Date = { .now }) {
        self.sync = sync
        self.calendar = calendar
        self.now = now
    }

    // MARK: - State

    /// `false` until the phone sent its first snapshot.
    var hasSynced: Bool {
        snapshot != nil
    }

    /// Today's unanswered doses, overdue first.
    var doses: [UpcomingDose] {
        snapshot?.todayDoses(at: now(), calendar: calendar) ?? []
    }

    var lastSynced: Date? {
        snapshot?.createdAt
    }

    var isShowingError: Bool {
        get { errorMessage != nil }
        set { if !newValue { errorMessage = nil } }
    }

    func isOverdue(_ dose: UpcomingDose) -> Bool {
        dose.isOverdue(at: now())
    }

    // MARK: - Loading

    /// Shows the cache at once, then asks the phone for fresh doses.
    func load() async {
        if snapshot == nil {
            snapshot = await sync.cachedSnapshot()
        }
        await refresh()
    }

    func refresh() async {
        isRefreshing = true
        defer { isRefreshing = false }
        do {
            snapshot = try await sync.refresh()
        } catch {
            // Offline is normal on the Watch: the cached doses stay on screen.
            Log.watch.info("Refresh kept the cache: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Applies what the phone pushes while the app is open.
    func observeUpdates() async {
        for await snapshot in await sync.updates() {
            self.snapshot = snapshot
        }
    }

    // MARK: - Answering

    func log(_ dose: UpcomingDose, as status: DoseStatus) async {
        snapshot = snapshot?.removing(doseID: dose.id)
        do {
            snapshot = try await sync.log(dose, as: status)
            answeredCount += 1
        } catch {
            errorMessage = error.localizedDescription
            snapshot = await sync.cachedSnapshot()
        }
    }
}
