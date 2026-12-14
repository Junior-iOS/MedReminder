//
//  Profile.swift
//  Core
//
//  Created by NJ Development on 14/12/26.
//

import Foundation

/// The person using the app. Stays on the device, like everything else.
public struct Profile: Codable, Equatable, Sendable {
    public var name: String
    /// JPEG, already downscaled by the app.
    public var photoData: Data?

    public init(name: String = "", photoData: Data? = nil) {
        self.name = name
        self.photoData = photoData
    }
}
