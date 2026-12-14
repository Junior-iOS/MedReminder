//
//  View+ErrorAlert.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import SwiftUI

extension View {
    /// Shows `message` in an alert while it isn't `nil`, and clears it on dismiss.
    func errorAlert(_ message: Binding<String?>) -> some View {
        alert(
            Localizable.string("errorTitle"),
            isPresented: Binding(
                get: { message.wrappedValue != nil },
                set: { isPresented in
                    if !isPresented { message.wrappedValue = nil }
                }
            )
        ) {
            Button(Localizable.string("ok"), role: .cancel) {}
        } message: {
            Text(message.wrappedValue ?? "")
        }
    }
}
