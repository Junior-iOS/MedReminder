//
//  WatchDoseSyncTests.swift
//  CoreTests
//
//  Created by NJ Development on 16/12/26.
//

@testable import Core
import Foundation
import Testing

struct WatchDoseSyncTests {
    // MARK: - Fixtures

    private static let first = UpcomingDose(medicationID: UUID(), medicationName: "A", dosage: "1", scheduledDate: Date(timeIntervalSinceReferenceDate: 1000))
    private static let second = UpcomingDose(medicationID: UUID(), medicationName: "B", dosage: "2", scheduledDate: Date(timeIntervalSinceReferenceDate: 2000))
    private static let cached = WatchSnapshot(doses: [first, second], createdAt: Date(timeIntervalSinceReferenceDate: 0))

    private static func replyData(_ reply: WatchReply) throws -> Data {
        try WatchPayload.encode(reply)
    }

    // MARK: - refresh

    @Test
    func refresh_savesThePhonesSnapshot_andReloadsComplications() async throws {
        let fresh = WatchSnapshot(doses: [Self.second], createdAt: Date(timeIntervalSinceReferenceDate: 50))
        let transport = try WatchTransportMock(reply: .success(Self.replyData(.snapshot(fresh))))
        let store = WatchSnapshotStoreMock(snapshot: Self.cached)
        let complications = WidgetReloaderMock()
        let sync = WatchDoseSync(transport: transport, store: store, complications: complications)

        let snapshot = try await sync.refresh()

        #expect(snapshot == fresh)
        #expect(store.load() == fresh)
        #expect(await complications.reloadCount == 1)
        let sent = try #require(await transport.sent.first)
        #expect(try WatchPayload.decode(WatchMessage.self, from: sent) == .requestSnapshot)
    }

    @Test
    func refresh_whenPhoneUnreachable_throwsAndKeepsTheCache() async {
        let transport = WatchTransportMock(reply: .failure(.sendFailed))
        let store = WatchSnapshotStoreMock(snapshot: Self.cached)
        let sync = WatchDoseSync(transport: transport, store: store, complications: WidgetReloaderMock())

        await #expect(throws: WatchSyncError.sendFailed) {
            try await sync.refresh()
        }
        #expect(store.load() == Self.cached)
    }

    // MARK: - log

    @Test
    func log_appliesThePhonesReply() async throws {
        let fresh = WatchSnapshot(doses: [Self.second])
        let transport = try WatchTransportMock(reply: .success(Self.replyData(.snapshot(fresh))))
        let store = WatchSnapshotStoreMock(snapshot: Self.cached)
        let sync = WatchDoseSync(transport: transport, store: store, complications: WidgetReloaderMock())

        let snapshot = try await sync.log(Self.first, as: .taken)

        #expect(snapshot == fresh)
        let sent = try #require(await transport.sent.first)
        #expect(try WatchPayload.decode(WatchMessage.self, from: sent) == .log(Self.first, as: .taken))
    }

    @Test
    func log_whenPhoneUnreachable_queuesAndDropsTheDose() async throws {
        let transport = WatchTransportMock(reply: .failure(.sendFailed))
        let store = WatchSnapshotStoreMock(snapshot: Self.cached)
        let sync = WatchDoseSync(transport: transport, store: store, complications: WidgetReloaderMock())

        let snapshot = try await sync.log(Self.first, as: .skipped)

        #expect(snapshot.doses == [Self.second])
        #expect(store.load()?.doses == [Self.second])
        let queued = try #require(await transport.queued.first)
        #expect(try WatchPayload.decode(WatchMessage.self, from: queued) == .log(Self.first, as: .skipped))
    }

    @Test
    func log_whenQueueFails_restoresTheDose() async {
        let transport = WatchTransportMock(reply: .failure(.sendFailed), queueError: .sendFailed)
        let store = WatchSnapshotStoreMock(snapshot: Self.cached)
        let sync = WatchDoseSync(transport: transport, store: store, complications: WidgetReloaderMock())

        await #expect(throws: WatchSyncError.sendFailed) {
            try await sync.log(Self.first, as: .taken)
        }
        #expect(store.load()?.doses == [Self.first, Self.second])
    }

    @Test
    func log_whenPhoneFailsToSave_restoresTheDose() async throws {
        let transport = try WatchTransportMock(reply: .success(Self.replyData(.logFailed)))
        let store = WatchSnapshotStoreMock(snapshot: Self.cached)
        let sync = WatchDoseSync(transport: transport, store: store, complications: WidgetReloaderMock())

        await #expect(throws: WatchSyncError.phoneFailed) {
            try await sync.log(Self.first, as: .taken)
        }
        #expect(store.load()?.doses == [Self.first, Self.second])
    }

    @Test
    func log_whenPhoneSavesButCantReload_keepsTheDoseOff() async throws {
        let transport = try WatchTransportMock(reply: .success(Self.replyData(.loadFailed)))
        let store = WatchSnapshotStoreMock(snapshot: Self.cached)
        let sync = WatchDoseSync(transport: transport, store: store, complications: WidgetReloaderMock())

        let snapshot = try await sync.log(Self.first, as: .taken)

        #expect(snapshot.doses == [Self.second])
    }

    // MARK: - Pushed snapshots

    @Test
    func receive_savesAndPublishesThePushedSnapshot() async throws {
        let transport = WatchTransportMock(reply: .failure(.sendFailed))
        let store = WatchSnapshotStoreMock()
        let sync = WatchDoseSync(transport: transport, store: store, complications: WidgetReloaderMock())
        let updates = await sync.updates()

        try await sync.receive(WatchPayload.encode(Self.cached))

        var iterator = updates.makeAsyncIterator()
        #expect(await iterator.next() == Self.cached)
        #expect(store.load() == Self.cached)
    }
}

// MARK: - WatchRequestHandler

struct WatchRequestHandlerTests {
    private static let now = Date(timeIntervalSinceReferenceDate: 5000)

    @Test
    func requestSnapshot_repliesWithEveryPendingDose() async {
        let handler = WatchRequestHandler(doseActions: DoseActionMock(), now: { Self.now })

        let reply = await handler.reply(to: .requestSnapshot)

        #expect(reply == .snapshot(WatchSnapshot(doses: UpcomingDose.mocks, createdAt: Self.now)))
    }

    @Test
    func log_savesTheAnswer_andRepliesWithoutTheDose() async {
        let doseActions = DoseActionMock()
        let handler = WatchRequestHandler(doseActions: doseActions, now: { Self.now })
        let dose = UpcomingDose.mock

        let reply = await handler.reply(to: .log(dose, as: .taken))

        let logged = await doseActions.logged
        #expect(logged.count == 1)
        #expect(logged.first?.medicationID == dose.medicationID)
        #expect(logged.first?.status == .taken)
        #expect(reply == .snapshot(WatchSnapshot(doses: [.mock2, .mock3], createdAt: Self.now)))
    }

    @Test
    func log_whenSaveFails_repliesLogFailed() async {
        let handler = WatchRequestHandler(doseActions: DoseActionMock(logError: .logFailed))

        let reply = await handler.reply(to: .log(.mock, as: .taken))

        #expect(reply == .logFailed)
    }

    @Test
    func requestSnapshot_whenLoadFails_repliesLoadFailed() async {
        let handler = WatchRequestHandler(doseActions: DoseActionMock(loadError: .loadFailed))

        let reply = await handler.reply(to: .requestSnapshot)

        #expect(reply == .loadFailed)
    }
}
