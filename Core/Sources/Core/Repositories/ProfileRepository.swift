//
//  ProfileRepository.swift
//  Core
//
//  Created by NJ Development on 14/12/26.
//

import Foundation

public protocol ProfileRepository: Sendable {
    /// An empty profile when nothing was saved yet.
    func fetch() async throws(PersistenceError) -> Profile
    func save(_ profile: Profile) async throws(PersistenceError)
}
