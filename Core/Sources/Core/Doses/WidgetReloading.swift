//
//  WidgetReloading.swift
//  Core
//
//  Created by NJ Development on 15/12/26.
//

import Foundation

/// Asks the system to redraw the widgets after the data they show changed.
/// The WidgetKit implementation lives with the targets that ship widgets.
public protocol WidgetReloading: Sendable {
    func reloadAll() async
}

/// For targets without widgets, previews and tests that don't care.
public struct NoOpWidgetReloader: WidgetReloading {
    public init() {}

    public func reloadAll() async {}
}
