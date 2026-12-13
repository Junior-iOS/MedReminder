//
//  ProcessInfo+Preview.swift
//  Core
//
//  Created by NJ Development on 13/12/26.
//

import Foundation

public extension ProcessInfo {
    var isRunningPreview: Bool {
        #if DEBUG
            environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
        #else
            false
        #endif
    }
}
