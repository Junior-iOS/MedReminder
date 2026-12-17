//
//  WatchSnapshotTests.swift
//  CoreTests
//
//  Created by NJ Development on 16/12/26.
//

@testable import Core
import Foundation
import Testing

struct WatchSnapshotTests {
    private func dose(_ date: Date, medicationID: UUID = UUID()) -> UpcomingDose {
        UpcomingDose(medicationID: medicationID, medicationName: "A", dosage: "1", scheduledDate: date)
    }

    @Test
    func init_sortsDosesByDate() throws {
        let late = try dose(TestCalendar.date(2026, 12, 10, 20))
        let early = try dose(TestCalendar.date(2026, 12, 10, 8))

        let snapshot = WatchSnapshot(doses: [late, early])

        #expect(snapshot.doses == [early, late])
    }

    @Test
    func todayDoses_keepsOnlyTheDayOfNow() throws {
        let yesterday = try dose(TestCalendar.date(2026, 12, 9, 20))
        let morning = try dose(TestCalendar.date(2026, 12, 10, 8))
        let tomorrow = try dose(TestCalendar.date(2026, 12, 11, 8))
        let snapshot = WatchSnapshot(doses: [yesterday, morning, tomorrow])

        let today = try snapshot.todayDoses(at: TestCalendar.date(2026, 12, 10, 12), calendar: TestCalendar.gmt)

        #expect(today == [morning])
    }

    @Test
    func nextDose_skipsYesterday_andFallsBackToTomorrow() throws {
        let yesterday = try dose(TestCalendar.date(2026, 12, 9, 20))
        let tomorrow = try dose(TestCalendar.date(2026, 12, 11, 8))
        let snapshot = WatchSnapshot(doses: [yesterday, tomorrow])

        let next = try snapshot.nextDose(at: TestCalendar.date(2026, 12, 10, 23), calendar: TestCalendar.gmt)

        #expect(next == tomorrow)
    }

    @Test
    func nextDose_keepsTodaysOverdueFirst() throws {
        let overdue = try dose(TestCalendar.date(2026, 12, 10, 8))
        let later = try dose(TestCalendar.date(2026, 12, 10, 20))
        let snapshot = WatchSnapshot(doses: [later, overdue])

        let next = try snapshot.nextDose(at: TestCalendar.date(2026, 12, 10, 12), calendar: TestCalendar.gmt)

        #expect(next == overdue)
    }

    @Test
    func removingAndInserting_roundTrip() throws {
        let first = try dose(TestCalendar.date(2026, 12, 10, 8))
        let second = try dose(TestCalendar.date(2026, 12, 10, 20))
        let snapshot = WatchSnapshot(doses: [first, second])

        let removed = snapshot.removing(doseID: first.id)
        let restored = removed.inserting(first)

        #expect(removed.doses == [second])
        #expect(restored.doses == [first, second])
        #expect(restored.inserting(first).doses.count == 2)
    }
}

// MARK: - WatchPayload

struct WatchPayloadTests {
    @Test
    func message_roundTripsThroughDictionary_keepingTheDoseID() throws {
        let dose = UpcomingDose(medicationID: UUID(), medicationName: "A", dosage: "1", scheduledDate: Date(timeIntervalSinceReferenceDate: 787_654_321.123_456))
        let message = WatchMessage.log(dose, as: .taken)

        let dictionary = try WatchPayload.dictionary(message)
        let decoded = try WatchPayload.decode(WatchMessage.self, from: dictionary)

        #expect(decoded == message)
        guard case let .log(medicationID, scheduledDate, _) = decoded else {
            Issue.record("Expected a log message")
            return
        }
        #expect(UpcomingDose.id(medicationID: medicationID, scheduledDate: scheduledDate) == dose.id)
    }

    @Test
    func decode_withoutPayloadKey_throwsDecodingFailed() {
        #expect(throws: WatchSyncError.decodingFailed) {
            try WatchPayload.decode(WatchMessage.self, from: ["other": Data()])
        }
    }

    @Test
    func decode_garbage_throwsDecodingFailed() {
        #expect(throws: WatchSyncError.decodingFailed) {
            try WatchPayload.decode(WatchSnapshot.self, from: Data("garbage".utf8))
        }
    }
}

// MARK: - UserDefaultsWatchSnapshotStore

struct UserDefaultsWatchSnapshotStoreTests {
    @Test
    func saveThenLoad_returnsTheSnapshot() {
        let suiteName = "WatchSnapshotStoreTests.\(UUID().uuidString)"
        defer { UserDefaults.standard.removePersistentDomain(forName: suiteName) }
        let store = UserDefaultsWatchSnapshotStore(suiteName: suiteName)
        let snapshot = WatchSnapshot(doses: UpcomingDose.mocks, createdAt: Date(timeIntervalSinceReferenceDate: 1000))

        #expect(store.load() == nil)
        store.save(snapshot)

        #expect(UserDefaultsWatchSnapshotStore(suiteName: suiteName).load() == snapshot)
    }
}

// MARK: - CompositeWidgetReloader

struct CompositeWidgetReloaderTests {
    @Test
    func reloadAll_reloadsEveryReloader() async {
        let first = WidgetReloaderMock()
        let second = WidgetReloaderMock()

        await CompositeWidgetReloader([first, second]).reloadAll()

        #expect(await first.reloadCount == 1)
        #expect(await second.reloadCount == 1)
    }
}
