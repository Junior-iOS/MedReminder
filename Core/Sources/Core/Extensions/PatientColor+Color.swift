//
//  PatientColor+Color.swift
//  Core
//
//  Created by NJ Development on 15/12/26.
//

import SwiftUI

// Lives in Core so the app and the widget paint patients alike.
public extension PatientColor {
    var color: Color {
        switch self {
        case .blue: .blue
        case .teal: .teal
        case .green: .green
        case .yellow: .yellow
        case .orange: .orange
        case .red: .red
        case .pink: .pink
        case .purple: .purple
        }
    }
}
