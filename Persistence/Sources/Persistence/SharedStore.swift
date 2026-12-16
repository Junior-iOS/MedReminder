//
//  SharedStore.swift
//  Persistence
//
//  Created by NJ Development on 15/12/26.
//

import Core
import Foundation

/// Where the store lives: the App Group, so the widget and Siri read and
/// write the same data as the app.
public enum SharedStore {
    public static let appGroupIdentifier = "group.com.njdevelopment.MedReminder"

    /// SwiftData's default name, kept so the legacy file is found by it.
    static let fileName = "default.store"

    /// Where builds before the App Group kept the store.
    static var legacyURL: URL {
        URL.applicationSupportDirectory.appending(path: fileName)
    }

    /// `nil` when the target lacks the App Group entitlement.
    static func url(fileManager: FileManager = .default) -> URL? {
        fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)?
            .appending(path: "Library/Application Support", directoryHint: .isDirectory)
            .appending(path: fileName)
    }
}

// MARK: - StoreMigrator

/// Moves a SQLite store, with its side files, to a new location.
enum StoreMigrator {
    /// SQLite keeps recent writes in `-wal`; leaving it behind loses them.
    static let fileSuffixes = ["", "-shm", "-wal"]

    /// Moves the store at `source` over `destination`, if there is one.
    ///
    /// The source wins over an existing destination: while it exists, the
    /// app hasn't migrated yet, so whatever sits at the destination was only
    /// created by the widget or Siri opening an empty store.
    /// - Returns: whether a store was moved.
    @discardableResult
    static func migrate(from source: URL, to destination: URL, fileManager: FileManager = .default) throws -> Bool {
        guard fileManager.fileExists(atPath: source.path(percentEncoded: false)) else { return false }

        try fileManager.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)

        for suffix in fileSuffixes {
            let target = sibling(of: destination, suffix: suffix)
            if fileManager.fileExists(atPath: target.path(percentEncoded: false)) {
                try fileManager.removeItem(at: target)
            }
        }

        for suffix in fileSuffixes {
            let file = sibling(of: source, suffix: suffix)
            guard fileManager.fileExists(atPath: file.path(percentEncoded: false)) else { continue }
            try fileManager.moveItem(at: file, to: sibling(of: destination, suffix: suffix))
        }
        return true
    }

    static func sibling(of url: URL, suffix: String) -> URL {
        url.deletingLastPathComponent().appending(path: url.lastPathComponent + suffix)
    }
}
