#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

guard CommandLine.arguments.count >= 3 else {
    fputs("Usage: generate_icon.swift <source_logo.png> <output.iconset>\n", stderr)
    exit(1)
}

let sourcePath = CommandLine.arguments[1]
let iconsetPath = CommandLine.arguments[2]

// Build Apple's exact G2 continuous-curvature squircle path inside `rect` with corner radius `r`
func appleSquirclePath(in rect: CGRect, radius r: CGFloat) -> CGPath {
    let minSide = min(rect.width, rect.height)
    let pLimit = minSide * 0.5
    let p = min(pLimit, 1.52866483 * r)
    // Scale normalized coefficients smoothly if radius is large
    let effR = p / 1.52866483

    let c1 = 1.08849323 * effR
    let c2 = 0.86840689 * effR
    let k1 = 0.07491139 * effR
    let k2 = 0.63149399 * effR
    let a1 = 0.16905956 * effR
    let a2 = 0.37282383 * effR

    let l = rect.minX
    let t = rect.minY
    let ri = rect.maxX
    let b = rect.maxY

    let path = CGMutablePath()
    // Start on top edge after top-left corner
    path.move(to: CGPoint(x: l + p, y: t))

    // Top edge -> Top-Right corner
    path.addLine(to: CGPoint(x: ri - p, y: t))
    path.addCurve(
        to: CGPoint(x: ri - k2, y: t + k1),
        control1: CGPoint(x: ri - c1, y: t),
        control2: CGPoint(x: ri - c2, y: t)
    )
    path.addCurve(
        to: CGPoint(x: ri - k1, y: t + k2),
        control1: CGPoint(x: ri - a2, y: t + a1),
        control2: CGPoint(x: ri - a1, y: t + a2)
    )
    path.addCurve(
        to: CGPoint(x: ri, y: t + p),
        control1: CGPoint(x: ri, y: t + c2),
        control2: CGPoint(x: ri, y: t + c1)
    )

    // Right edge -> Bottom-Right corner
    path.addLine(to: CGPoint(x: ri, y: b - p))
    path.addCurve(
        to: CGPoint(x: ri - k1, y: b - k2),
        control1: CGPoint(x: ri, y: b - c1),
        control2: CGPoint(x: ri, y: b - c2)
    )
    path.addCurve(
        to: CGPoint(x: ri - k2, y: b - k1),
        control1: CGPoint(x: ri - a1, y: b - a2),
        control2: CGPoint(x: ri - a2, y: b - a1)
    )
    path.addCurve(
        to: CGPoint(x: ri - p, y: b),
        control1: CGPoint(x: ri - c2, y: b),
        control2: CGPoint(x: ri - c1, y: b)
    )

    // Bottom edge -> Bottom-Left corner
    path.addLine(to: CGPoint(x: l + p, y: b))
    path.addCurve(
        to: CGPoint(x: l + k2, y: b - k1),
        control1: CGPoint(x: l + c1, y: b),
        control2: CGPoint(x: l + c2, y: b)
    )
    path.addCurve(
        to: CGPoint(x: l + k1, y: b - k2),
        control1: CGPoint(x: l + a2, y: b - a1),
        control2: CGPoint(x: l + a1, y: b - a2)
    )
    path.addCurve(
        to: CGPoint(x: l, y: b - p),
        control1: CGPoint(x: l, y: b - c2),
        control2: CGPoint(x: l, y: b - c1)
    )

    // Left edge -> Top-Left corner
    path.addLine(to: CGPoint(x: l, y: t + p))
    path.addCurve(
        to: CGPoint(x: l + k1, y: t + k2),
        control1: CGPoint(x: l, y: t + c1),
        control2: CGPoint(x: l, y: t + c2)
    )
    path.addCurve(
        to: CGPoint(x: l + k2, y: t + k1),
        control1: CGPoint(x: l + a1, y: t + a2),
        control2: CGPoint(x: l + a2, y: t + a1)
    )
    path.addCurve(
        to: CGPoint(x: l + p, y: t),
        control1: CGPoint(x: l + c2, y: t),
        control2: CGPoint(x: l + c1, y: t)
    )

    path.closeSubpath()
    return path
}

// Extract clean anti-aliased transparent foreground emblem from flat-background logo-blue.png
func extractForegroundEmblem(from path: String) -> CGImage? {
    guard let nsImg = NSImage(contentsOfFile: path),
          let srcCG = nsImg.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
        return nil
    }
    let w = srcCG.width
    let h = srcCG.height
    let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    var pixels = [UInt8](repeating: 0, count: w * h * 4)

    guard let ctx = CGContext(
        data: &pixels,
        width: w,
        height: h,
        bitsPerComponent: 8,
        bytesPerRow: w * 4,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }

    ctx.draw(srcCG, in: CGRect(x: 0, y: 0, width: w, height: h))

    // Sample corner pixel (0, 0) as reference background color
    let bgR = Double(pixels[0])
    let bgG = Double(pixels[1])
    let bgB = Double(pixels[2])

    for i in stride(from: 0, to: pixels.count, by: 4) {
        let r = Double(pixels[i])
        let g = Double(pixels[i + 1])
        let b = Double(pixels[i + 2])

        let dr = r - bgR
        let dg = g - bgG
        let db = b - bgB
        let dist = sqrt(dr * dr + dg * dg + db * db)

        // Smooth color-unmixing ramp so anti-aliased edges have zero halo
        let low: Double = 14.0
        let high: Double = 72.0
        if dist <= low {
            pixels[i] = 0
            pixels[i + 1] = 0
            pixels[i + 2] = 0
            pixels[i + 3] = 0
        } else if dist < high {
            let alpha = (dist - low) / (high - low)
            // Unmix foreground color from background and premultiply by alpha
            let fgR = min(255.0, max(0.0, (r - bgR * (1.0 - alpha)) / max(0.05, alpha)))
            let fgG = min(255.0, max(0.0, (g - bgG * (1.0 - alpha)) / max(0.05, alpha)))
            let fgB = min(255.0, max(0.0, (b - bgB * (1.0 - alpha)) / max(0.05, alpha)))
            pixels[i]     = UInt8(min(255.0, fgR * alpha))
            pixels[i + 1] = UInt8(min(255.0, fgG * alpha))
            pixels[i + 2] = UInt8(min(255.0, fgB * alpha))
            pixels[i + 3] = UInt8(min(255.0, alpha * 255.0))
        }
    }

    return ctx.makeImage()
}

// Render master 1024x1024 macOS HIG App Icon
func renderMasterIcon(emblem: CGImage) -> CGImage {
    let size = 1024
    let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: size * 4,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!

    ctx.interpolationQuality = .high
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)

    // Apple HIG body grid: 824 x 824 centered in 1024 x 1024 (100px transparent margin on all 4 sides)
    let bodyRect = CGRect(x: 100, y: 100, width: 824, height: 824)
    // Exact macOS Dock continuous squircle proportion (244px tangent reach on 824px body)
    let squircle = appleSquirclePath(in: bodyRect, radius: 160.0)

    // Render entire clipped squircle inside a transparency layer so the macOS drop shadow
    // casts cleanly from the anti-aliased silhouette with zero dark border fringe.
    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: 0, height: -11),
        blur: 26,
        color: CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.32)
    )
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)

    ctx.saveGState()
    ctx.addPath(squircle)
    ctx.clip()

    // Rich vertical Royal Ocean-Navy gradient (top brighter lagoon-royal, bottom deep abyss navy)
    let bgColors = [
        CGColor(srgbRed: 0.035, green: 0.295, blue: 0.545, alpha: 1.0), // Top (#094B8B)
        CGColor(srgbRed: 0.004, green: 0.205, blue: 0.415, alpha: 1.0), // Mid (#01346A)
        CGColor(srgbRed: 0.008, green: 0.105, blue: 0.235, alpha: 1.0)  // Bottom (#021B3C)
    ] as CFArray
    let bgLocs: [CGFloat] = [0.0, 0.52, 1.0]
    let bgGrad = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: bgLocs)!
    ctx.drawLinearGradient(
        bgGrad,
        start: CGPoint(x: 512, y: 924),
        end: CGPoint(x: 512, y: 100),
        options: []
    )

    // Soft radial Caribbean turquoise glow behind the emblem center
    let glowColors = [
        CGColor(srgbRed: 0.04, green: 0.66, blue: 0.78, alpha: 0.22),
        CGColor(srgbRed: 0.02, green: 0.45, blue: 0.64, alpha: 0.08),
        CGColor(srgbRed: 0.0, green: 0.20, blue: 0.40, alpha: 0.0)
    ] as CFArray
    let glowGrad = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0.0, 0.55, 1.0])!
    ctx.drawRadialGradient(
        glowGrad,
        startCenter: CGPoint(x: 512, y: 540),
        startRadius: 0,
        endCenter: CGPoint(x: 512, y: 520),
        endRadius: 430,
        options: [.drawsBeforeStartLocation]
    )

    // Subtle cartographic globe arcs & compass rings (evoking the 3D travel atlas)
    ctx.saveGState()
    ctx.setStrokeColor(CGColor(srgbRed: 0.45, green: 0.85, blue: 0.96, alpha: 0.085))
    ctx.setLineWidth(2.0)
    for rad in [295.0, 365.0] as [CGFloat] {
        ctx.strokeEllipse(in: CGRect(x: 512 - rad, y: 512 - rad, width: rad * 2, height: rad * 2))
    }
    // Faint latitude/meridian ellipses
    ctx.strokeEllipse(in: CGRect(x: 512 - 175, y: 512 - 365, width: 350, height: 730))
    ctx.strokeEllipse(in: CGRect(x: 512 - 365, y: 512 - 165, width: 730, height: 330))
    ctx.restoreGState()

    // Soft top glass sheen across upper half
    let sheenColors = [
        CGColor(srgbRed: 1.0, green: 1.0, blue: 1.0, alpha: 0.11),
        CGColor(srgbRed: 1.0, green: 1.0, blue: 1.0, alpha: 0.0)
    ] as CFArray
    let sheenGrad = CGGradient(colorsSpace: colorSpace, colors: sheenColors, locations: [0.0, 1.0])!
    ctx.drawLinearGradient(
        sheenGrad,
        start: CGPoint(x: 512, y: 924),
        end: CGPoint(x: 512, y: 540),
        options: []
    )

    // 3. Draw official Waikiki emblem safely inset (628 x 628 inside 824 x 824 -> ~98px inner margin)
    let emblemSize: CGFloat = 628
    let emblemRect = CGRect(
        x: 512 - emblemSize * 0.5,
        y: 512 - emblemSize * 0.5 - 4,
        width: emblemSize,
        height: emblemSize
    )
    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: 0, height: -6),
        blur: 16,
        color: CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.36)
    )
    ctx.draw(emblem, in: emblemRect)
    ctx.restoreGState()

    // 4. Subtle macOS specular glass rim highlight (inset 1.25px so outer silhouette is ultra-clean)
    let innerRimRect = bodyRect.insetBy(dx: 1.25, dy: 1.25)
    let innerSquircle = appleSquirclePath(in: innerRimRect, radius: 158.8)
    ctx.saveGState()
    ctx.setLineWidth(2.5)
    ctx.addPath(innerSquircle)
    ctx.replacePathWithStrokedPath()
    ctx.clip()

    let rimColors = [
        CGColor(srgbRed: 1.0, green: 1.0, blue: 1.0, alpha: 0.34),
        CGColor(srgbRed: 0.35, green: 0.85, blue: 0.95, alpha: 0.12),
        CGColor(srgbRed: 0.0, green: 0.04, blue: 0.10, alpha: 0.32)
    ] as CFArray
    let rimGrad = CGGradient(colorsSpace: colorSpace, colors: rimColors, locations: [0.0, 0.50, 1.0])!
    ctx.drawLinearGradient(
        rimGrad,
        start: CGPoint(x: 512, y: 924),
        end: CGPoint(x: 512, y: 100),
        options: []
    )
    ctx.restoreGState()

    ctx.restoreGState() // End squircle clip
    ctx.endTransparencyLayer()
    ctx.restoreGState() // End shadow state

    return ctx.makeImage()!
}

func savePNG(_ image: CGImage, pixelSize: Int, to url: URL) throws {
    let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    guard let ctx = CGContext(
        data: nil,
        width: pixelSize,
        height: pixelSize,
        bitsPerComponent: 8,
        bytesPerRow: pixelSize * 4,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        throw NSError(domain: "IconGen", code: 2)
    }
    ctx.interpolationQuality = .high
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: pixelSize, height: pixelSize))
    guard let scaled = ctx.makeImage() else {
        throw NSError(domain: "IconGen", code: 3)
    }
    let rep = NSBitmapImageRep(cgImage: scaled)
    rep.size = NSSize(width: pixelSize, height: pixelSize)
    guard let data = rep.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "IconGen", code: 4)
    }
    try data.write(to: url)
}

guard let emblem = extractForegroundEmblem(from: sourcePath) else {
    fputs("Failed to load source logo at \(sourcePath)\n", stderr)
    exit(1)
}

let master = renderMasterIcon(emblem: emblem)
let outDir = URL(fileURLWithPath: iconsetPath)
try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

let specs: [(name: String, px: Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for spec in specs {
    // Set logical DPI (72 for 1x, 144 for @2x) so iconutil validates every representation cleanly
    let isRetina = spec.name.contains("@2x")
    let ptSize = isRetina ? spec.px / 2 : spec.px
    let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(
        data: nil,
        width: spec.px,
        height: spec.px,
        bitsPerComponent: 8,
        bytesPerRow: spec.px * 4,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    ctx.interpolationQuality = .high
    ctx.draw(master, in: CGRect(x: 0, y: 0, width: spec.px, height: spec.px))
    let scaled = ctx.makeImage()!
    let rep = NSBitmapImageRep(cgImage: scaled)
    rep.size = NSSize(width: ptSize, height: ptSize)
    let data = rep.representation(using: .png, properties: [:])!
    try data.write(to: outDir.appendingPathComponent(spec.name))
}
