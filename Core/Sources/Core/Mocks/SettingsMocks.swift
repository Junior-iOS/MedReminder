//
//  SettingsMocks.swift
//  Core
//
//  Created by NJ Development on 14/12/26.
//

#if DEBUG
    import Foundation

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
