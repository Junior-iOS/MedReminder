//
//  FootNoteView.swift
//  DesignSystem
//
//  Created by NJ Development on 14/12/26.
//

import Core
import SwiftUI

/// Signature at the bottom of Settings: platforms, studio and year.
public struct FootNoteView: View {
    private var footNoteIcons: [Icon] {
        [.iphone, .ipad, .applewatch]
    }

    public init() {}

    public var body: some View {
        VStack(alignment: .center, spacing: Spacing.xxs) {
            Text(Localizable.string("medReminderOn"))

            HStack {
                ForEach(footNoteIcons, id: \.self) { icon in
                    Image(icon: icon)
                        .font(.system(size: Spacing.md))
                }
            }
            .foregroundStyle(.primary)
            .padding(.bottom, Spacing.md)

            // Brand name: not translated.
            Text(verbatim: "NJ Development®")
            Text(Date.now, format: .dateTime.year())
        }
        .font(.system(.footnote, design: .monospaced))
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
        .frame(maxWidth: .infinity)
    }
}

#if DEBUG
    #Preview("Light mode") {
        FootNoteView()
    }

    #Preview("Dark mode") {
        FootNoteView()
            .preferredColorScheme(.dark)
    }
#endif
