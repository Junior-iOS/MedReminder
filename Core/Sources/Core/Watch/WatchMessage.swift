//
//  WatchMessage.swift
//  Core
//
//  Created by NJ Development on 16/12/26.
//

import Foundation

/// What the Watch asks of the phone. The phone answers each with a `WatchSnapshot`.
public enum WatchMessage: Codable, Hashable, Sendable {
    case requestSnapshot
    case log(medicationID: UUID, scheduledDate: Date, status: DoseStatus)

    public static func log(_ dose: UpcomingDose, as status: DoseStatus) -> WatchMessage {
        .log(medicationID: dose.medicationID, scheduledDate: dose.scheduledDate, status: status)
    }
}

// MARK: - WatchPayload

/// WatchConnectivity carries property lists only, so every value travels as
/// encoded `Data`, under one key when a dictionary is required.
public enum WatchPayload {
    /// The dictionary key, for the transports that hand over raw `Data`.
    public static let key = "payload"

    public static func encode(_ value: some Encodable) throws(WatchSyncError) -> Data {
        do {
            return try PropertyListEncoder().encode(value)
        } catch {
            Log.watch.error("Watch payload encoding failed: \(error.localizedDescription, privacy: .public)")
            throw .encodingFailed
        }
    }

    public static func decode<T: Decodable>(_ type: T.Type, from data: Data) throws(WatchSyncError) -> T {
        do {
            return try PropertyListDecoder().decode(type, from: data)
        } catch {
            Log.watch.error("Watch payload decoding failed: \(error.localizedDescription, privacy: .public)")
            throw .decodingFailed
        }
    }

    public static func dictionary(_ value: some Encodable) throws(WatchSyncError) -> [String: Any] {
        try [key: encode(value)]
    }

    public static func decode<T: Decodable>(_ type: T.Type, from dictionary: [String: Any]) throws(WatchSyncError) -> T {
        guard let data = dictionary[key] as? Data else {
            Log.watch.error("Watch payload missing from dictionary")
            throw .decodingFailed
        }
        return try decode(type, from: data)
    }
}

// MARK: - WatchSyncError

public enum WatchSyncError: LocalizedError, Equatable {
    case encodingFailed
    case decodingFailed
    /// The phone couldn't be reached and the message couldn't be queued.
    case sendFailed
    /// The phone got the message but couldn't answer it.
    case phoneFailed

    public var errorDescription: String? {
        switch self {
        case .encodingFailed, .decodingFailed: Localizable.string("watchSyncFailed")
        case .sendFailed: Localizable.string("watchSendFailed")
        case .phoneFailed: Localizable.string("doseActionLogFailed")
        }
    }
}
