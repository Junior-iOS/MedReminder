//
//  ViewStateTests.swift
//  CoreTests
//
//  Created by NJ Development on 13/12/26.
//

@testable import Core
import Foundation
import Testing

struct ViewStateTests {
    private enum SampleError: Error {
        case first
        case second
    }

    @Test
    func loaded_withSameValue_isEqual() {
        // Given
        let lhs = ViewState<Int>.loaded(1)
        let rhs = ViewState<Int>.loaded(1)

        // Then
        #expect(lhs == rhs)
        #expect(lhs.isLoaded)
    }

    @Test
    func loaded_withDifferentValue_isNotEqual() {
        #expect(ViewState<Int>.loaded(1) != ViewState<Int>.loaded(2))
    }

    @Test
    func error_withDifferentCases_isNotEqual() {
        // Given
        let lhs = ViewState<Int>.error(SampleError.first)
        let rhs = ViewState<Int>.error(SampleError.second)

        // Then
        #expect(lhs != rhs)
        #expect(lhs.hasError)
    }

    @Test
    func differentStates_areNotEqual() {
        #expect(ViewState<Int>.idle != ViewState<Int>.loading)
    }
}
