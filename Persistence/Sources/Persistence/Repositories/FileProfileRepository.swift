//
//  FileProfileRepository.swift
//  Persistence
//
//  Created by NJ Development on 14/12/26.
//

import Core
import Foundation

/// Keeps the profile in a JSON file: a single small record doesn't need SwiftData.
public actor FileProfileRepository: ProfileRepository {
    private let fileURL: URL

    /// `directory` defaults to Application Support; tests pass a temporary one.
    public init(directory: URL? = nil) {
        let base = directory ?? URL.applicationSupportDirectory
        fileURL = base.appending(path: "profile.json")
    }

    public func fetch() async throws(PersistenceError) -> Profile {
        guard FileManager.default.fileExists(atPath: fileURL.path()) else { return Profile() }

        do {
            let data = try Data(contentsOf: fileURL)
            return try JSONDecoder().decode(Profile.self, from: data)
        } catch {
            Log.persistence.error("Profile fetch failed: \(error.localizedDescription, privacy: .public)")
            throw .fetchFailed
        }
    }

    public func save(_ profile: Profile) async throws(PersistenceError) {
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder().encode(profile)
            try data.write(to: fileURL, options: [.atomic, .completeFileProtection])
        } catch {
            Log.persistence.error("Profile save failed: \(error.localizedDescription, privacy: .public)")
            throw .saveFailed
        }
    }
}
