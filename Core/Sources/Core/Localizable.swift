//
//  Localizable.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

import Foundation

public enum Localizable {
    public static func string(_ key: String) -> String {
        String(localized: String.LocalizationValue(key), bundle: .module)
    }
}
