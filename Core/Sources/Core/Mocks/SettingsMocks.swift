//
//  SettingsMocks.swift
//  Core
//
//  Created by NJ Development on 14/12/26.
//

#if DEBUG
    import Foundation

    public extension Profile {
        static let mock = Profile(name: "Maria")
    }

    public actor ProfileRepositoryMock: ProfileRepository {
        public private(set) var profile: Profile
        public var error: PersistenceError?

        public init(profile: Profile = .mock, error: PersistenceError? = nil) {
            self.profile = profile
            self.error = error
        }

        public func fetch() async throws(PersistenceError) -> Profile {
            if let error { throw error }
            return profile
        }

        public func save(_ profile: Profile) async throws(PersistenceError) {
            if let error { throw error }
            self.profile = profile
        }
    }

    public actor BiometricAuthenticatorMock: BiometricAuthenticating {
        public private(set) var authenticationCount = 0
        public var biometry: BiometryKind
        public var error: BiometricError?

        public init(biometry: BiometryKind = .faceID, error: BiometricError? = nil) {
            self.biometry = biometry
            self.error = error
        }

        public func setError(_ error: BiometricError?) {
            self.error = error
        }

        public func availableBiometry() async -> BiometryKind {
            biometry
        }

        public func canAuthenticate() async -> Bool {
            error != .unavailable
        }

        public func authenticate(reason _: String) async throws(BiometricError) {
            authenticationCount += 1
            if let error { throw error }
        }
    }
#endif
