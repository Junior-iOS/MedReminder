//
//  PersistenceError.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

import Foundation

/// Errors thrown by repository implementations.
///
/// Lives in Core so ViewModels can react to it without importing the
/// persistence layer.
public enum PersistenceError: LocalizedError, Equatable {
    case containerFailed
    case saveFailed
    case fetchFailed
    case deleteFailed
    case notFound

    public var errorDescription: String? {
        switch self {
        case .containerFailed, .fetchFailed:
            Localizable.string("persistenceFetchFailed")
        case .saveFailed:
            Localizable.string("persistenceSaveFailed")
        case .deleteFailed:
            Localizable.string("persistenceDeleteFailed")
        case .notFound:
            Localizable.string("persistenceNotFound")
        }
    }
}
