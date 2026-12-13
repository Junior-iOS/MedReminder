//
//  AnalyticsEventTests.swift
//  CoreTests
//
//  Created by NJ Development on 13/12/26.
//

@testable import Core
import Testing

struct AnalyticsEventTests {
    @Test(arguments: AnalyticsScreen.allCases)
    func screenViewed_carriesScreenParameter(screen: AnalyticsScreen) {
        // When
        let event = AnalyticsEvent.screenViewed(screen)

        // Then
        #expect(event.name == "screen_viewed")
        #expect(event.parameters == ["screen": .string(screen.rawValue)])
    }

    @Test
    func notificationPermission_carriesGrantedParameter() {
        // When
        let event = AnalyticsEvent.notificationPermission(granted: true)

        // Then
        #expect(event.name == "notification_permission")
        #expect(event.parameters == ["granted": .bool(true)])
    }
}
