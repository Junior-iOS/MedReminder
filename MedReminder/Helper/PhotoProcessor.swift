//
//  PhotoProcessor.swift
//  MedReminder
//
//  Created by NJ Development on 14/12/26.
//

import UIKit

enum PhotoProcessor {
    /// Enough for a profile avatar; keeps the stored JSON small.
    static let maxDimension: CGFloat = 512

    /// Downscaled JPEG of `data`, or `nil` if it isn't an image.
    static func avatarJPEG(from data: Data) -> Data? {
        guard let image = UIImage(data: data) else { return nil }

        let scale = min(1, maxDimension / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return resized.jpegData(compressionQuality: 0.8)
    }
}
