//
//  MedReminderWidgetsBundle.swift
//  MedReminderWidgets
//
//  Created by NJ Development on 15/12/26.
//

import SwiftUI
import WidgetKit

@main
struct MedReminderWidgetsBundle: WidgetBundle {
    init() {
        WidgetDependencies.live.registerForIntents()
    }

    var body: some Widget {
        NextDoseWidget()
    }
}
