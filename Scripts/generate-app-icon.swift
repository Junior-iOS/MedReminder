//
//  generate-app-icon.swift
//  MedReminder
//
//  Created by NJ Development on 14/12/26.
//

// Renders the app icon (light, dark and tinted) as opaque 1024 px PNGs.
// Usage: swift Scripts/generate-app-icon.swift MedReminder/App/Assets.xcassets/AppIcon.appiconset

import AppKit
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Geometry

private enum Metrics {
    static let canvas: CGFloat = 1024
    static let tabletSize: CGFloat = 540
    static let tabletCenter = CGPoint(x: 512, y: 497)
    static let rimOffset: CGFloat = 30
    static let badgeSize: CGFloat = 236
    static let badgeCenter = CGPoint(x: 712, y: 297)
    static let badgeRimOffset: CGFloat = 14
    static let cutoutSize: CGFloat = 300
}

// MARK: - Variant

private enum Variant: String, CaseIterable {
    case light
    case dark
    case tinted

    var fileName: String {
        "icon-1024-\(rawValue).png"
    }
}

private extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

// MARK: - Background

private struct Background: View {
    let variant: Variant

    var body: some View {
        switch variant {
        case .light:
            gradient(from: 0x1FC8B2, to: 0x0A6C78, highlight: 0.35)
        case .dark:
            gradient(from: 0x0F3E42, to: 0x03191C, highlight: 0.10)
        case .tinted:
            Color.black
        }
    }

    private func gradient(from start: UInt32, to end: UInt32, highlight: Double) -> some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: start), Color(hex: end)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            RadialGradient(
                colors: [.white.opacity(highlight), .clear],
                center: UnitPoint(x: 0.18, y: 0.12),
                startRadius: 0,
                endRadius: 720
            )
        }
    }
}

// MARK: - Tablet

private struct Tablet: View {
    var body: some View {
        ZStack {
            // Rim: the tablet's side, seen below the face.
            Circle()
                .fill(LinearGradient(
                    colors: [Color(hex: 0xC9D6D9), Color(hex: 0x8FA3A8)],
                    startPoint: .top,
                    endPoint: .bottom
                ))
                .frame(width: Metrics.tabletSize, height: Metrics.tabletSize)
                .position(x: Metrics.tabletCenter.x, y: Metrics.tabletCenter.y + Metrics.rimOffset)

            // Domed face: bright top-left, shading toward the edge.
            Circle()
                .fill(RadialGradient(
                    colors: [.white, Color(hex: 0xF2F6F7), Color(hex: 0xD5E0E2)],
                    center: UnitPoint(x: 0.35, y: 0.30),
                    startRadius: 0,
                    endRadius: Metrics.tabletSize * 0.75
                ))
                .frame(width: Metrics.tabletSize, height: Metrics.tabletSize)
                .position(Metrics.tabletCenter)

            scoreLine
        }
        .frame(width: Metrics.canvas, height: Metrics.canvas)
        // Cut-out around the badge, through face and rim alike.
        .mask {
            ZStack {
                Rectangle()
                Circle()
                    .frame(width: Metrics.cutoutSize, height: Metrics.cutoutSize)
                    .position(Metrics.badgeCenter)
                    .blendMode(.destinationOut)
            }
            .compositingGroup()
        }
        .shadow(color: .black.opacity(0.35), radius: 28, x: 0, y: 22)
    }

    /// Engraved: a dark groove with a light lower lip, perpendicular to the badge.
    private var scoreLine: some View {
        let length = Metrics.tabletSize * 0.78
        return ZStack {
            Capsule()
                .fill(Color.white.opacity(0.9))
                .frame(width: length, height: 16)
                .offset(y: 5)
            Capsule()
                .fill(LinearGradient(
                    colors: [Color(hex: 0x9FB2B6), Color(hex: 0xC4D2D5)],
                    startPoint: .top,
                    endPoint: .bottom
                ))
                .frame(width: length, height: 16)
        }
        .rotationEffect(.degrees(45))
        .position(Metrics.tabletCenter)
    }
}

// MARK: - Badge

private struct Badge: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(Color(hex: 0xA8130C))
                .frame(width: Metrics.badgeSize, height: Metrics.badgeSize)
                .position(x: Metrics.badgeCenter.x, y: Metrics.badgeCenter.y + Metrics.badgeRimOffset)

            Circle()
                .fill(LinearGradient(
                    colors: [Color(hex: 0xFF5147), Color(hex: 0xE0241B)],
                    startPoint: .top,
                    endPoint: .bottom
                ))
                .overlay {
                    // Soft dome highlight.
                    Circle()
                        .fill(RadialGradient(
                            colors: [.white.opacity(0.22), .clear],
                            center: UnitPoint(x: 0.3, y: 0.2),
                            startRadius: 0,
                            endRadius: Metrics.badgeSize * 0.45
                        ))
                }
                .frame(width: Metrics.badgeSize, height: Metrics.badgeSize)
                .position(Metrics.badgeCenter)
        }
        .frame(width: Metrics.canvas, height: Metrics.canvas)
        .shadow(color: .black.opacity(0.35), radius: 18, x: 0, y: 14)
    }
}

// MARK: - Icon

private struct AppIcon: View {
    let variant: Variant

    var body: some View {
        ZStack {
            Background(variant: variant)
            ZStack {
                Tablet()
                Badge()
            }
            .grayscale(variant == .tinted ? 1 : 0)
        }
        .frame(width: Metrics.canvas, height: Metrics.canvas)
        // Without it the canvas grows to fit the shadows and the art shifts.
        .clipped()
    }
}

// MARK: - Rendering

@MainActor
private func render(_ variant: Variant) -> CGImage? {
    let renderer = ImageRenderer(content: AppIcon(variant: variant))
    renderer.scale = 1
    renderer.proposedSize = ProposedViewSize(width: Metrics.canvas, height: Metrics.canvas)
    guard let image = renderer.cgImage else { return nil }

    // App Store icons can't have alpha: redraw into an opaque RGB context.
    let size = Int(Metrics.canvas)
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
          let context = CGContext(
              data: nil,
              width: size,
              height: size,
              bitsPerComponent: 8,
              bytesPerRow: 0,
              space: space,
              bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
          ) else { return nil }
    context.draw(image, in: CGRect(x: 0, y: 0, width: size, height: size))
    return context.makeImage()
}

private func write(_ image: CGImage, to url: URL) -> Bool {
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        return false
    }
    CGImageDestinationAddImage(destination, image, nil)
    return CGImageDestinationFinalize(destination)
}

// MARK: - Main

let arguments = CommandLine.arguments
guard arguments.count == 2 else {
    FileHandle.standardError.write(Data("usage: swift generate-app-icon.swift <output-dir>\n".utf8))
    exit(1)
}
let outputDirectory = URL(fileURLWithPath: arguments[1], isDirectory: true)

let succeeded = MainActor.assumeIsolated {
    Variant.allCases.allSatisfy { variant in
        let url = outputDirectory.appendingPathComponent(variant.fileName)
        guard let image = render(variant), write(image, to: url) else {
            FileHandle.standardError.write(Data("failed: \(variant.fileName)\n".utf8))
            return false
        }
        FileHandle.standardOutput.write(Data("wrote \(url.path)\n".utf8))
        return true
    }
}
exit(succeeded ? 0 : 1)
