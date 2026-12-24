#!/usr/bin/env swift
import AppKit

/// Converts ShadowTracker's master artwork into a transparent, Apple HIG-proportioned
/// macOS squircle .iconset (and optional 1024px preview PNG).
let args = CommandLine.arguments
guard args.count >= 3 else {
    fputs("Usage: render-icon.swift <source-image> <output.iconset> [preview.png]\n", stderr)
    exit(1)
}

let sourceURL = URL(fileURLWithPath: args[1])
let iconsetURL = URL(fileURLWithPath: args[2], isDirectory: true)
let previewURL: URL? = args.count >= 4 ? URL(fileURLWithPath: args[3]) : nil

guard let sourceImage = NSImage(contentsOf: sourceURL),
      let cgSource = sourceImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
    fputs("Error: could not load source image at \(sourceURL.path)\n", stderr)
    exit(1)
}

try FileManager.default.createDirectory(at: iconsetURL, withIntermediateDirectories: true)

/// Detect the tight bounding box of the dark squircle inside the light studio backdrop.
func detectSquircleBounds(in cgImage: CGImage) -> CGRect {
    let w = cgImage.width
    let h = cgImage.height
    let bytesPerPixel = 4
    let bytesPerRow = w * bytesPerPixel
    var pixels = [UInt8](repeating: 0, count: h * bytesPerRow)

    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: &pixels,
        width: w,
        height: h,
        bitsPerComponent: 8,
        bytesPerRow: bytesPerRow,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        return CGRect(x: 0, y: 0, width: w, height: h)
    }
    ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: w, height: h))

    // Sample the center vertical & horizontal strips to find exact edges of the dark squircle
    let midX = w / 2
    let midY = h / 2
    let threshold = 160 // Dark squircle pixels are well below 160 luminance; background is ~240

    func luminance(_ x: Int, _ y: Int) -> Int {
        let offset = y * bytesPerRow + x * bytesPerPixel
        let r = Int(pixels[offset])
        let g = Int(pixels[offset + 1])
        let b = Int(pixels[offset + 2])
        return (r * 299 + g * 587 + b * 114) / 1000
    }

    var left = 0
    while left < w && luminance(left, midY) > threshold { left += 1 }
    var right = w - 1
    while right > left && luminance(right, midY) > threshold { right -= 1 }
    var top = 0
    while top < h && luminance(midX, top) > threshold { top += 1 }
    var bottom = h - 1
    while bottom > top && luminance(midX, bottom) > threshold { bottom -= 1 }

    // Inset by 3px to completely trim any anti-aliased light background fringe
    let trim = 3
    let x = min(max(left + trim, 0), w - 1)
    let y = min(max(top + trim, 0), h - 1)
    let rectW = max(right - left - trim * 2, 1)
    let rectH = max(bottom - top - trim * 2, 1)
    let side = min(rectW, rectH)
    let cx = x + rectW / 2
    let cy = y + rectH / 2
    return CGRect(x: cx - side / 2, y: cy - side / 2, width: side, height: side)
}

let cropRect = detectSquircleBounds(in: cgSource)
guard let croppedCG = cgSource.cropping(to: cropRect) else {
    fputs("Error: could not crop source artwork\n", stderr)
    exit(1)
}
let croppedImage = NSImage(cgImage: croppedCG, size: NSSize(width: croppedCG.width, height: croppedCG.height))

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

func renderIcon(pixelSize: CGFloat) -> Data? {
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
    let nsCtx = NSGraphicsContext(bitmapImageRep: rep)
    nsCtx?.imageInterpolation = .high
    NSGraphicsContext.current = nsCtx

    // Apple macOS App Icon HIG proportions: ~824/1024 (80.5%) squircle centered on transparent canvas
    let margin = pixelSize * 0.09765625
    let cardRect = NSRect(
        x: margin,
        y: margin,
        width: pixelSize - margin * 2,
        height: pixelSize - margin * 2
    )
    let cornerRadius = cardRect.width * 0.2237
    let squirclePath = NSBezierPath(roundedRect: cardRect, xRadius: cornerRadius, yRadius: cornerRadius)

    // Subtle Apple Dock elevation shadow
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.32)
    shadow.shadowOffset = NSSize(width: 0, height: -pixelSize * 0.014)
    shadow.shadowBlurRadius = pixelSize * 0.024
    shadow.set()
    NSColor.black.setFill()
    squirclePath.fill()
    NSGraphicsContext.restoreGraphicsState()

    // Clip to crisp macOS squircle and draw cropped artwork
    NSGraphicsContext.saveGraphicsState()
    squirclePath.addClip()
    croppedImage.draw(
        in: cardRect,
        from: NSRect(origin: .zero, size: croppedImage.size),
        operation: .sourceOver,
        fraction: 1.0
    )
    NSGraphicsContext.restoreGraphicsState()

    // Subtle 1px specular rim highlight for native Apple glass depth
    NSColor.white.withAlphaComponent(0.14).setStroke()
    squirclePath.lineWidth = max(0.75, pixelSize * 0.0025)
    squirclePath.stroke()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

for (filename, size) in specs {
    if let data = renderIcon(pixelSize: size) {
        try data.write(to: iconsetURL.appendingPathComponent(filename))
        if size == 1024, let previewURL {
            try data.write(to: previewURL)
        }
    }
}
