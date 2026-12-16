//
//  LocalizedStringResource+Verbatim.swift
//  MedReminder
//
//  Created by NJ Development on 15/12/26.
//

import Foundation

extension LocalizedStringResource {
    /// Text already localized through Core, shown as is. An interpolated
    /// literal would instead add a `%@` key to the target's catalog.
    static func verbatim(_ text: String) -> LocalizedStringResource {
        LocalizedStringResource(stringLiteral: text)
    }
}
