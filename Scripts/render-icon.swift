#!/usr/bin/env swift
import AppKit

/// Generates a crisp Apple-style macOS squircle AppIcon (.iconset) for ShadowTracker.
let args = CommandLine.arguments
guard args.count >= 2 else {
    fputs("Usage: render-icon.swift <output.iconset>\n", stderr)
    exit(1)
}

let iconsetURL = URL(fileURLWithPath: args[1], isDirectory: true)
try FileManager.default.createDirectory(at: iconsetURL, withIntermediateDirectories: true)

let specs: [(String, CGFloat)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024),
]

func drawIcon(pixelSize: CGFloat) -> Data? {
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: Int(pixelSize),
        pixelsHigh: Int(pixelSize),
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else { return nil }

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let rect = NSRect(x: 0, y: 0, width: pixelSize, height: pixelSize)
    let inset = pixelSize * 0.08
    let cardRect = rect.insetBy(dx: inset, dy: inset)
    let cornerRadius = cardRect.width * 0.225

    // Apple-style deep obsidian metallic gradient squircle
    let squircle = NSBezierPath(roundedRect: cardRect, xRadius: cornerRadius, yRadius: cornerRadius)
    let bgGradient = NSGradient(colors: [
        NSColor(calibratedRed: 0.16, green: 0.18, blue: 0.23, alpha: 1.0),
        NSColor(calibratedRed: 0.07, green: 0.08, blue: 0.11, alpha: 1.0),
    ])
    bgGradient?.draw(in: squircle, angle: -90)

    // Subtle specular top rim
    NSColor.white.withAlphaComponent(0.14).setStroke()
    squircle.lineWidth = max(1, pixelSize * 0.012)
    squircle.stroke()

    let center = NSPoint(x: rect.midX, y: rect.midY)
    let radius = cardRect.width * 0.30
    let strokeWidth = cardRect.width * 0.085

    // Background gauge track
    let track = NSBezierPath()
    track.appendArc(withCenter: center, radius: radius, startAngle: 225, endAngle: -45, clockwise: true)
    track.lineWidth = strokeWidth
    track.lineCapStyle = .round
    NSColor.white.withAlphaComponent(0.16).setStroke()
    track.stroke()

    // Active gauge arc (mint/cyan Apple accent)
    let active = NSBezierPath()
    active.appendArc(withCenter: center, radius: radius, startAngle: 225, endAngle: 25, clockwise: true)
    active.lineWidth = strokeWidth
    active.lineCapStyle = .round
    NSColor(calibratedRed: 0.24, green: 0.84, blue: 0.66, alpha: 1.0).setStroke()
    active.stroke()

    // Center needle hub
    let dotRadius = cardRect.width * 0.075
    let dotRect = NSRect(
        x: center.x - dotRadius,
        y: center.y - dotRadius,
        width: dotRadius * 2,
        height: dotRadius * 2
    )
    NSColor.white.setFill()
    NSBezierPath(ovalIn: dotRect).fill()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

for (filename, size) in specs {
    if let data = drawIcon(pixelSize: size) {
        try data.write(to: iconsetURL.appendingPathComponent(filename))
    }
}
