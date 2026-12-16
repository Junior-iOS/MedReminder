//
//  WidgetCenterReloader.swift
//  MedReminder
//
//  Created by NJ Development on 15/12/26.
//

import Core
import WidgetKit

/// Widget kinds, shared by the widget that declares them and the app that reloads them.
enum WidgetKind {
    static let nextDose = "NextDoseWidget"
}

struct WidgetCenterReloader: WidgetReloading {
    func reloadAll() async {
        WidgetCenter.shared.reloadAllTimelines()
    }
}
