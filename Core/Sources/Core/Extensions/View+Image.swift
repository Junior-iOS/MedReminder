//
//  View+Image.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

import SwiftUI

/// Every SF Symbol the app uses. A new symbol is a new case.
public enum Icon: String, Sendable {
    case applewatch
    case arrowUturnBackward = "arrow.uturn.backward"
    case bellBadge = "bell.badge"
    case bellSlash = "bell.slash"
    case calendar
    case checkmarkCircleFill = "checkmark.circle.fill"
    case chartBar = "chart.bar"
    case checkmark
    case circle
    case clock
    case exclamationmarkCircleFill = "exclamationmark.circle.fill"
    case faceid
    case gearshape
    case infoCircle = "info.circle"
    case ipad
    case iphone
    case listBullet = "list.bullet"
    case lockFill = "lock.fill"
    case opticid
    case pauseCircle = "pause.circle"
    case pencil
    case person2 = "person.2"
    case personCropCircleBadgePlus = "person.crop.circle.badge.plus"
    case personCropCircleFill = "person.crop.circle.fill"
    case pillsFill = "pills.fill"
    case playCircle = "play.circle"
    case plus
    case touchid
    case trash
    case xmarkCircleFill = "xmark.circle.fill"
}

public extension Image {
    init(icon: Icon) {
        self.init(systemName: icon.rawValue)
    }
}

public extension Label where Title == Text, Icon == Image {
    init(_ title: String, icon: Core.Icon) {
        self.init {
            Text(title)
        } icon: {
            Image(icon: icon)
        }
    }
}

public extension ContentUnavailableView where Label == SwiftUI.Label<Text, Image>, Description == Text?, Actions == EmptyView {
    init(_ title: String, icon: Icon, description: String? = nil) {
        self.init {
            SwiftUI.Label(title, icon: icon)
        } description: {
            description.map { Text($0) }
        }
    }
}
