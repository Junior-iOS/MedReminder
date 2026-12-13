//
//  ViewState.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

import Foundation

public enum ViewState<T: Equatable>: Equatable {
    case idle
    case loading
    case loaded(T)
    case error(Error)

    public var isLoaded: Bool {
        if case .loaded = self {
            return true
        }
        return false
    }

    public var hasError: Bool {
        if case .error = self {
            return true
        }
        return false
    }

    public static func == (lhs: ViewState<T>, rhs: ViewState<T>) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle):
            return true
        case (.loading, .loading):
            return true
        case let (.loaded(loadedA), .loaded(loadedB)):
            return loadedA == loadedB
        case let (.error(leftError), .error(rightError)):
            let left = leftError as NSError
            let right = rightError as NSError
            return left.domain == right.domain
                && left.code == right.code
                && left.localizedDescription == right.localizedDescription
        default:
            return false
        }
    }
}
