import AppKit
import CoreGraphics

enum TextureFactory {
    private static var cache: [String: NSImage] = [:]

    private static func makeImage(key: String, width: Int, height: Int, draw: (CGContext, CGSize) -> Void) -> NSImage {
        if let existing = cache[key] { return existing }
        let size = NSSize(width: width, height: height)
        let img = NSImage(size: size)
        img.lockFocus()
        if let ctx = NSGraphicsContext.current?.cgContext {
            draw(ctx, CGSize(width: width, height: height))
        }
        img.unlockFocus()
        cache[key] = img
        return img
    }

    static func softRadialParticle() -> NSImage {
        if let existing = cache["soft_particle"] { return existing }
        let dim = 64
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: dim,
            pixelsHigh: dim,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        if let ctx = NSGraphicsContext.current?.cgContext {
            let rect = CGRect(x: 0, y: 0, width: dim, height: dim)
            ctx.clear(rect)
            let colors = [
                NSColor(calibratedWhite: 1.0, alpha: 0.95).cgColor,
                NSColor(calibratedWhite: 1.0, alpha: 0.45).cgColor,
                NSColor(calibratedWhite: 1.0, alpha: 0.0).cgColor
            ] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0.0, 0.45, 1.0]) {
                let c = CGPoint(x: CGFloat(dim) * 0.5, y: CGFloat(dim) * 0.5)
                ctx.drawRadialGradient(grad, startCenter: c, startRadius: 0, endCenter: c, endRadius: CGFloat(dim) * 0.48, options: [])
            }
        }
        NSGraphicsContext.restoreGraphicsState()
        let img = NSImage(size: NSSize(width: dim, height: dim))
        img.addRepresentation(rep)
        cache["soft_particle"] = img
        return img
    }

    static func skyscraperFacade(night: Bool, goldAccent: Bool = false) -> NSImage {
        let key = "facade_\(night)_\(goldAccent)"
        return makeImage(key: key, width: 256, height: 512) { ctx, sz in
            let bg = night
                ? NSColor(calibratedRed: 0.05, green: 0.13, blue: 0.24, alpha: 1)
                : NSColor(calibratedRed: 0.34, green: 0.62, blue: 0.78, alpha: 1)
            ctx.setFillColor(bg.cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))

            // Vertical reflection gradient
            let gradColors = night
                ? [NSColor(calibratedRed: 0.08, green: 0.22, blue: 0.36, alpha: 0.5).cgColor, NSColor(calibratedRed: 0.02, green: 0.06, blue: 0.12, alpha: 0.6).cgColor]
                : [NSColor(calibratedRed: 0.68, green: 0.88, blue: 0.98, alpha: 0.45).cgColor, NSColor(calibratedRed: 0.18, green: 0.40, blue: 0.58, alpha: 0.45).cgColor]
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: gradColors as CFArray, locations: [0, 1]) {
                ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: sz.height), end: CGPoint(x: sz.width, y: 0), options: [])
            }

            // Lit architectural window grid
            let cols = 10
            let rows = 28
            let cw = sz.width / CGFloat(cols)
            let rh = sz.height / CGFloat(rows)
            var seed: UInt64 = goldAccent ? 918273 : 123457

            for r in 0..<rows {
                for c in 0..<cols {
                    seed = seed &* 6364136223846793005 &+ 1442695040888963407
                    let roll = Double((seed >> 33) & 0xFF) / 255.0
                    let rect = CGRect(x: CGFloat(c) * cw + 3, y: CGFloat(r) * rh + 4, width: cw - 6, height: rh - 7)
                    if night {
                        if roll > 0.38 {
                            let col = (goldAccent || roll > 0.76)
                                ? NSColor(calibratedRed: 0.98, green: 0.84, blue: 0.52, alpha: CGFloat(0.45 + roll * 0.5))
                                : NSColor(calibratedRed: 0.52, green: 0.88, blue: 0.98, alpha: CGFloat(0.35 + roll * 0.5))
                            ctx.setFillColor(col.cgColor)
                            ctx.fill(rect)
                        } else {
                            ctx.setFillColor(NSColor(calibratedRed: 0.03, green: 0.08, blue: 0.16, alpha: 0.85).cgColor)
                            ctx.fill(rect)
                        }
                    } else {
                        let sheen = roll > 0.65 ? 0.55 : 0.25
                        ctx.setFillColor(NSColor(calibratedRed: 0.85, green: 0.96, blue: 1.0, alpha: sheen).cgColor)
                        ctx.fill(rect)
                    }
                }
            }

            // Structural horizontal spandrels & vertical mullions
            ctx.setStrokeColor(NSColor(calibratedWhite: night ? 0.18 : 0.92, alpha: 0.45).cgColor)
            ctx.setLineWidth(1.5)
            for c in 0...cols {
                let x = CGFloat(c) * cw
                ctx.move(to: CGPoint(x: x, y: 0))
                ctx.addLine(to: CGPoint(x: x, y: sz.height))
            }
            for r in 0...rows {
                let y = CGFloat(r) * rh
                ctx.move(to: CGPoint(x: 0, y: y))
                ctx.addLine(to: CGPoint(x: sz.width, y: y))
            }
            ctx.strokePath()
        }
    }

    static func pyramidSolarGlass(night: Bool) -> NSImage {
        let key = "pyr_glass_\(night)"
        return makeImage(key: key, width: 256, height: 256) { ctx, sz in
            let base = night
                ? NSColor(calibratedRed: 0.09, green: 0.22, blue: 0.36, alpha: 1)
                : NSColor(calibratedRed: 0.18, green: 0.44, blue: 0.62, alpha: 1)
            ctx.setFillColor(base.cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))

            // Golden solar lattice lines
            ctx.setStrokeColor(NSColor(calibratedRed: 0.96, green: 0.77, blue: 0.43, alpha: night ? 0.75 : 0.55).cgColor)
            ctx.setLineWidth(2.0)
            let step: CGFloat = 32
            for x in stride(from: -sz.height, through: sz.width + sz.height, by: step) {
                ctx.move(to: CGPoint(x: x, y: 0))
                ctx.addLine(to: CGPoint(x: x + sz.height, y: sz.height))
                ctx.move(to: CGPoint(x: x, y: sz.height))
                ctx.addLine(to: CGPoint(x: x + sz.height, y: 0))
            }
            ctx.strokePath()
        }
    }

    static func limestoneAshlar(warmth: CGFloat = 1.0) -> NSImage {
        let key = "limestone_\(Int(warmth * 10))"
        return makeImage(key: key, width: 256, height: 256) { ctx, sz in
            ctx.setFillColor(NSColor(calibratedRed: 0.88 * warmth, green: 0.81 * warmth, blue: 0.69 * warmth, alpha: 1).cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))

            let rows = 12
            let rh = sz.height / CGFloat(rows)
            var seed: UInt64 = 771122
            for r in 0..<rows {
                let cols = 6
                let cw = sz.width / CGFloat(cols)
                let offset = (r % 2 == 0) ? 0 : cw * 0.5
                for c in -1...cols {
                    seed = seed &* 6364136223846793005 &+ 1
                    let delta = (CGFloat((seed >> 33) & 0x3F) / 64.0 - 0.5) * 0.08
                    let rect = CGRect(x: CGFloat(c) * cw + offset + 1, y: CGFloat(r) * rh + 1, width: cw - 2, height: rh - 2)
                    ctx.setFillColor(NSColor(calibratedRed: min(1, (0.88 + delta) * warmth), green: min(1, (0.81 + delta) * warmth), blue: min(1, (0.69 + delta) * warmth), alpha: 1).cgColor)
                    ctx.fill(rect)
                }
            }
            ctx.setStrokeColor(NSColor(calibratedRed: 0.52, green: 0.45, blue: 0.36, alpha: 0.45).cgColor)
            ctx.setLineWidth(1.2)
            for r in 0...rows {
                let y = CGFloat(r) * rh
                ctx.move(to: CGPoint(x: 0, y: y))
                ctx.addLine(to: CGPoint(x: sz.width, y: y))
            }
            ctx.strokePath()
        }
    }

    static func oceanWaves(night: Bool) -> NSImage {
        let key = "ocean_\(night)"
        return makeImage(key: key, width: 512, height: 512) { ctx, sz in
            let deep = night
                ? NSColor(calibratedRed: 0.035, green: 0.17, blue: 0.30, alpha: 1)
                : NSColor(calibratedRed: 0.06, green: 0.38, blue: 0.56, alpha: 1)
            ctx.setFillColor(deep.cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))

            // Subtle deep ocean swell bands (seamless wrap)
            var seed: UInt64 = 424242
            for _ in 0..<260 {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let x = CGFloat((seed >> 24) & 0x1FF)
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let y = CGFloat((seed >> 24) & 0x1FF)
                let w: CGFloat = 34 + CGFloat((seed >> 10) & 0x3F)
                let col = night
                    ? NSColor(calibratedRed: 0.12, green: 0.48, blue: 0.64, alpha: 0.15)
                    : NSColor(calibratedRed: 0.28, green: 0.78, blue: 0.88, alpha: 0.22)
                ctx.setStrokeColor(col.cgColor)
                ctx.setLineWidth(1.8)
                for ox in [-sz.width, 0, sz.width] where (x + ox + w) >= 0 && (x + ox - w) <= sz.width {
                    ctx.beginPath()
                    ctx.move(to: CGPoint(x: x + ox - w * 0.5, y: y))
                    ctx.addQuadCurve(to: CGPoint(x: x + ox + w * 0.5, y: y), control: CGPoint(x: x + ox, y: y + 7))
                    ctx.strokePath()
                }
            }
        }
    }

    static func oceanNormalMap() -> NSImage {
        return makeImage(key: "ocean_normal", width: 256, height: 256) { ctx, sz in
            // Neutral tangent-space normal (0.5, 0.5, 1.0)
            ctx.setFillColor(NSColor(calibratedRed: 0.50, green: 0.50, blue: 1.0, alpha: 1).cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))

            var seed: UInt64 = 1357911
            for _ in 0..<420 {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let x = CGFloat((seed >> 24) & 0xFF)
                seed = seed &* 6364136223846793005 &+ 1
                let y = CGFloat((seed >> 24) & 0xFF)
                let rx: CGFloat = 10 + CGFloat((seed >> 10) & 0x17)
                let ry: CGFloat = 3 + CGFloat((seed >> 6) & 0x5)
                for ox in [-sz.width, 0, sz.width] where (x + ox + rx) >= 0 && (x + ox - rx) <= sz.width {
                    ctx.setFillColor(NSColor(calibratedRed: 0.58, green: 0.63, blue: 0.96, alpha: 0.28).cgColor)
                    ctx.fillEllipse(in: CGRect(x: x + ox - rx, y: y, width: rx * 2, height: ry))
                    ctx.setFillColor(NSColor(calibratedRed: 0.42, green: 0.37, blue: 0.96, alpha: 0.28).cgColor)
                    ctx.fillEllipse(in: CGRect(x: x + ox - rx, y: y - ry, width: rx * 2, height: ry))
                }
            }
        }
    }

    static func terrainNormalMap() -> NSImage {
        return makeImage(key: "terrain_normal", width: 256, height: 256) { ctx, sz in
            ctx.setFillColor(NSColor(calibratedRed: 0.50, green: 0.50, blue: 1.0, alpha: 1).cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))

            var seed: UInt64 = 8642097
            for _ in 0..<520 {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let x = CGFloat((seed >> 24) & 0xFF)
                seed = seed &* 6364136223846793005 &+ 1
                let y = CGFloat((seed >> 24) & 0xFF)
                let r: CGFloat = 4 + CGFloat((seed >> 10) & 0xB)
                for ox in [-sz.width, 0, sz.width] where (x + ox + r) >= 0 && (x + ox - r) <= sz.width {
                    for oy in [-sz.height, 0, sz.height] where (y + oy + r) >= 0 && (y + oy - r) <= sz.height {
                        ctx.setFillColor(NSColor(calibratedRed: 0.62, green: 0.60, blue: 0.95, alpha: 0.26).cgColor)
                        ctx.fillEllipse(in: CGRect(x: x + ox - r, y: y + oy - r * 0.5, width: r * 1.4, height: r * 1.2))
                        ctx.setFillColor(NSColor(calibratedRed: 0.38, green: 0.40, blue: 0.95, alpha: 0.26).cgColor)
                        ctx.fillEllipse(in: CGRect(x: x + ox - r * 0.4, y: y + oy - r, width: r * 1.4, height: r * 1.2))
                    }
                }
            }
        }
    }

    static func cityStreetGrid() -> NSImage {
        return makeImage(key: "city_street_grid", width: 256, height: 256) { ctx, sz in
            // Warm stone/asphalt urban plaza base
            ctx.setFillColor(NSColor(calibratedRed: 0.20, green: 0.22, blue: 0.25, alpha: 1).cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))

            let step: CGFloat = 64
            // Inner landscaped courtyards & plazas inside blocks
            for bx in stride(from: 0.0, to: sz.width, by: step) {
                for by in stride(from: 0.0, to: sz.height, by: step) {
                    ctx.setFillColor(NSColor(calibratedRed: 0.27, green: 0.29, blue: 0.31, alpha: 1).cgColor)
                    ctx.fill(CGRect(x: bx + 8, y: by + 8, width: step - 16, height: step - 16))
                    if Int(bx + by) % 128 == 0 {
                        ctx.setFillColor(NSColor(calibratedRed: 0.18, green: 0.46, blue: 0.30, alpha: 0.85).cgColor)
                        ctx.fill(CGRect(x: bx + 15, y: by + 15, width: step - 30, height: step - 30))
                    }
                }
            }

            // Illuminated avenue lane markings & warm streetlamp intersections
            ctx.setStrokeColor(NSColor(calibratedRed: 0.96, green: 0.78, blue: 0.35, alpha: 0.65).cgColor)
            ctx.setLineWidth(1.4)
            for p in stride(from: 0.0, through: sz.width, by: step) {
                ctx.move(to: CGPoint(x: p, y: 0))
                ctx.addLine(to: CGPoint(x: p, y: sz.height))
                ctx.move(to: CGPoint(x: 0, y: p))
                ctx.addLine(to: CGPoint(x: sz.width, y: p))
            }
            ctx.strokePath()

            for bx in stride(from: 0.0, through: sz.width, by: step) {
                for by in stride(from: 0.0, through: sz.height, by: step) {
                    ctx.setFillColor(NSColor(calibratedRed: 1.0, green: 0.84, blue: 0.46, alpha: 0.55).cgColor)
                    ctx.fillEllipse(in: CGRect(x: bx - 4, y: by - 4, width: 8, height: 8))
                }
            }
        }
    }

    static func colonialFacade() -> NSImage {
        return makeImage(key: "colonial_facade", width: 128, height: 128) { ctx, sz in
            ctx.setFillColor(NSColor(calibratedRed: 0.92, green: 0.84, blue: 0.70, alpha: 1).cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))

            // Terracotta cornice & arched shuttered windows
            ctx.setFillColor(NSColor(calibratedRed: 0.72, green: 0.34, blue: 0.24, alpha: 1).cgColor)
            ctx.fill(CGRect(x: 0, y: sz.height - 12, width: sz.width, height: 12))

            let cols = 4
            let rows = 3
            let cw = sz.width / CGFloat(cols)
            let rh = (sz.height - 16) / CGFloat(rows)
            for r in 0..<rows {
                for c in 0..<cols {
                    let wx = CGFloat(c) * cw + 7
                    let wy = CGFloat(r) * rh + 6
                    ctx.setFillColor(NSColor(calibratedRed: 0.98, green: 0.82, blue: 0.46, alpha: 0.88).cgColor)
                    ctx.fill(CGRect(x: wx, y: wy, width: cw - 14, height: rh - 12))
                }
            }
        }
    }

    static func terrainCanopy(
        key: String,
        base: NSColor,
        highlight: NSColor,
        accent: NSColor? = nil,
        accentMod: UInt64 = 7
    ) -> NSImage {
        return makeImage(key: "terrain_\(key)", width: 512, height: 512) { ctx, sz in
            ctx.setFillColor(base.cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))
            var seed: UInt64 = 998877 &+ UInt64(abs(key.hashValue) & 0xFFFF)
            for _ in 0..<820 {
                seed = seed &* 6364136223846793005 &+ 1
                let x = CGFloat((seed >> 20) & 0x1FF)
                seed = seed &* 6364136223846793005 &+ 1
                let y = CGFloat((seed >> 20) & 0x1FF)
                let r: CGFloat = 4 + CGFloat((seed >> 8) & 0x11)
                let roll = (seed >> 16) & 0xF
                let col: NSColor
                if let acc = accent, roll < accentMod {
                    col = acc.withAlphaComponent(0.36)
                } else if roll == 14 {
                    col = NSColor.black.withAlphaComponent(0.13)
                } else if roll == 13 {
                    col = highlight.blended(withFraction: 0.35, of: .white)?.withAlphaComponent(0.20) ?? highlight.withAlphaComponent(0.20)
                } else {
                    col = highlight.withAlphaComponent(0.25)
                }
                ctx.setFillColor(col.cgColor)
                for ox in [-sz.width, 0, sz.width] where (x + ox + r) >= 0 && (x + ox - r) <= sz.width {
                    for oy in [-sz.height, 0, sz.height] where (y + oy + r) >= 0 && (y + oy - r) <= sz.height {
                        ctx.fillEllipse(in: CGRect(x: x + ox - r, y: y + oy - r, width: r * 2, height: r * 2))
                    }
                }
            }
        }
    }

    static func biomeWetland(season: String) -> NSImage {
        return makeImage(key: "biome_wetland_\(season)", width: 256, height: 256) { ctx, sz in
            let base: NSColor
            let poolThreshold: UInt64
            let landPatch: NSColor
            switch season {
            case "Winter": // Peak Southern Rainy Flood Season
                base = NSColor(calibratedRed: 0.11, green: 0.44, blue: 0.38, alpha: 1)
                poolThreshold = 5 // ~62% flooded lagoons
                landPatch = NSColor(calibratedRed: 0.18, green: 0.56, blue: 0.36, alpha: 0.32)
            case "Spring": // High-water lush bloom
                base = NSColor(calibratedRed: 0.14, green: 0.46, blue: 0.34, alpha: 1)
                poolThreshold = 4
                landPatch = NSColor(calibratedRed: 0.28, green: 0.64, blue: 0.38, alpha: 0.32)
            case "Autumn": // Dry golden-reed marsh & concentrated mirror oases
                base = NSColor(calibratedRed: 0.42, green: 0.48, blue: 0.24, alpha: 1)
                poolThreshold = 2
                landPatch = NSColor(calibratedRed: 0.78, green: 0.66, blue: 0.32, alpha: 0.34)
            default: // Summer receding emerald marsh
                base = NSColor(calibratedRed: 0.20, green: 0.46, blue: 0.30, alpha: 1)
                poolThreshold = 3
                landPatch = NSColor(calibratedRed: 0.36, green: 0.58, blue: 0.34, alpha: 0.30)
            }
            ctx.setFillColor(base.cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))
            var seed: UInt64 = 445566
            for _ in 0..<220 {
                seed = seed &* 6364136223846793005 &+ 1
                let x = CGFloat((seed >> 20) & 0xFF)
                seed = seed &* 6364136223846793005 &+ 1
                let y = CGFloat((seed >> 20) & 0xFF)
                let rx: CGFloat = 7 + CGFloat((seed >> 10) & 0x13)
                let ry: CGFloat = 4 + CGFloat((seed >> 6) & 0xB)
                let isPool = ((seed >> 16) & 0x7) < poolThreshold
                if isPool {
                    ctx.setFillColor(NSColor(calibratedRed: 0.12, green: 0.62, blue: 0.74, alpha: 0.55).cgColor)
                } else {
                    ctx.setFillColor(landPatch.cgColor)
                }
                ctx.fillEllipse(in: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2))
            }
        }
    }

    static func biomeSavanna(season: String) -> NSImage {
        return makeImage(key: "biome_savanna_\(season)", width: 256, height: 256) { ctx, sz in
            let base: NSColor
            let primary: NSColor
            let blossom: NSColor
            switch season {
            case "Winter": // Lush green wet-season Cerrado
                base = NSColor(calibratedRed: 0.20, green: 0.48, blue: 0.24, alpha: 1)
                primary = NSColor(calibratedRed: 0.34, green: 0.64, blue: 0.32, alpha: 0.28)
                blossom = NSColor(calibratedRed: 0.46, green: 0.74, blue: 0.38, alpha: 0.24)
            case "Spring": // Flowering green grassland with pink/magenta & yellow Ipê blooms
                base = NSColor(calibratedRed: 0.26, green: 0.52, blue: 0.25, alpha: 1)
                primary = NSColor(calibratedRed: 0.46, green: 0.68, blue: 0.32, alpha: 0.28)
                blossom = NSColor(calibratedRed: 0.94, green: 0.46, blue: 0.72, alpha: 0.42)
            case "Autumn": // Blazing Golden Savanna & Amber Ipê Peak!
                base = NSColor(calibratedRed: 0.62, green: 0.50, blue: 0.20, alpha: 1)
                primary = NSColor(calibratedRed: 0.86, green: 0.68, blue: 0.24, alpha: 0.36)
                blossom = NSColor(calibratedRed: 0.98, green: 0.80, blue: 0.24, alpha: 0.48)
            default: // Summer dry sage & straw plateau
                base = NSColor(calibratedRed: 0.44, green: 0.50, blue: 0.26, alpha: 1)
                primary = NSColor(calibratedRed: 0.64, green: 0.64, blue: 0.34, alpha: 0.28)
                blossom = NSColor(calibratedRed: 0.82, green: 0.72, blue: 0.36, alpha: 0.28)
            }
            ctx.setFillColor(base.cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))
            var seed: UInt64 = 778899
            for _ in 0..<340 {
                seed = seed &* 6364136223846793005 &+ 1
                let x = CGFloat((seed >> 20) & 0xFF)
                seed = seed &* 6364136223846793005 &+ 1
                let y = CGFloat((seed >> 20) & 0xFF)
                let r: CGFloat = 4 + CGFloat((seed >> 8) & 0xE)
                let roll = (seed >> 14) & 0x7
                if roll <= 1 {
                    ctx.setFillColor(blossom.cgColor)
                } else if roll < 5 {
                    ctx.setFillColor(primary.cgColor)
                } else {
                    ctx.setFillColor(NSColor(calibratedRed: 0.22, green: 0.34, blue: 0.18, alpha: 0.22).cgColor)
                }
                ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
            }
        }
    }

    static func biomeCaatingaDunes(season: String) -> NSImage {
        return makeImage(key: "biome_caatinga_\(season)", width: 256, height: 256) { ctx, sz in
            let base: NSColor
            let sandCol: NSColor
            let scrubCol: NSColor
            switch season {
            case "Winter", "Spring": // Rainy-season greening of Northeast Caatinga
                base = NSColor(calibratedRed: 0.42, green: 0.54, blue: 0.29, alpha: 1)
                sandCol = NSColor(calibratedRed: 0.78, green: 0.74, blue: 0.54, alpha: 0.28)
                scrubCol = NSColor(calibratedRed: 0.28, green: 0.58, blue: 0.30, alpha: 0.32)
            case "Autumn": // Sun-baked copper-ochre & blazing white-gold dunes
                base = NSColor(calibratedRed: 0.72, green: 0.54, blue: 0.30, alpha: 1)
                sandCol = NSColor(calibratedRed: 0.95, green: 0.86, blue: 0.62, alpha: 0.38)
                scrubCol = NSColor(calibratedRed: 0.82, green: 0.58, blue: 0.28, alpha: 0.30)
            default: // Summer dry sandstone & turquoise rainwater pockets
                base = NSColor(calibratedRed: 0.58, green: 0.52, blue: 0.34, alpha: 1)
                sandCol = NSColor(calibratedRed: 0.90, green: 0.84, blue: 0.66, alpha: 0.34)
                scrubCol = NSColor(calibratedRed: 0.44, green: 0.50, blue: 0.30, alpha: 0.26)
            }
            ctx.setFillColor(base.cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))
            var seed: UInt64 = 223344
            for _ in 0..<300 {
                seed = seed &* 6364136223846793005 &+ 1
                let x = CGFloat((seed >> 20) & 0xFF)
                seed = seed &* 6364136223846793005 &+ 1
                let y = CGFloat((seed >> 20) & 0xFF)
                let r: CGFloat = 5 + CGFloat((seed >> 8) & 0x11)
                let roll = (seed >> 15) & 0x3
                if roll == 0 {
                    ctx.setFillColor(sandCol.cgColor)
                } else if roll == 1 {
                    ctx.setFillColor(scrubCol.cgColor)
                } else {
                    ctx.setFillColor(NSColor(calibratedRed: 0.68, green: 0.52, blue: 0.32, alpha: 0.22).cgColor)
                }
                ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
            }
        }
    }

    static func biomeAlpineSouth(season: String) -> NSImage {
        return makeImage(key: "biome_alpine_south_\(season)", width: 256, height: 256) { ctx, sz in
            switch season {
            case "Summer": // Austral Winter: Frosted slate-pine highlands & crisp white snowfields!
                ctx.setFillColor(NSColor(calibratedRed: 0.32, green: 0.46, blue: 0.48, alpha: 1).cgColor)
                ctx.fill(CGRect(origin: .zero, size: sz))
                var seed: UInt64 = 616263
                for _ in 0..<300 {
                    seed = seed &* 6364136223846793005 &+ 1
                    let x = CGFloat((seed >> 20) & 0xFF)
                    seed = seed &* 6364136223846793005 &+ 1
                    let y = CGFloat((seed >> 20) & 0xFF)
                    let r: CGFloat = 5 + CGFloat((seed >> 8) & 0x10)
                    let isSnow = ((seed >> 15) & 0x3) <= 1
                    let col = isSnow
                        ? NSColor(calibratedRed: 0.88, green: 0.94, blue: 0.99, alpha: 0.46)
                        : NSColor(calibratedRed: 0.18, green: 0.34, blue: 0.32, alpha: 0.32)
                    ctx.setFillColor(col.cgColor)
                    ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
                }
            case "Spring": // Austral Autumn onset: emerald pines + warm russet/violet jacaranda accents
                let img = terrainCanopy(
                    key: "south_spr",
                    base: NSColor(calibratedRed: 0.20, green: 0.44, blue: 0.30, alpha: 1),
                    highlight: NSColor(calibratedRed: 0.38, green: 0.64, blue: 0.42, alpha: 1),
                    accent: NSColor(calibratedRed: 0.76, green: 0.44, blue: 0.78, alpha: 1),
                    accentMod: 3
                )
                img.draw(in: CGRect(origin: .zero, size: sz))
            case "Autumn": // Austral Spring: fresh highland emerald & golden araucaria bloom
                let img = terrainCanopy(
                    key: "south_aut",
                    base: NSColor(calibratedRed: 0.26, green: 0.48, blue: 0.28, alpha: 1),
                    highlight: NSColor(calibratedRed: 0.56, green: 0.72, blue: 0.36, alpha: 1),
                    accent: NSColor(calibratedRed: 0.92, green: 0.76, blue: 0.28, alpha: 1),
                    accentMod: 3
                )
                img.draw(in: CGRect(origin: .zero, size: sz))
            default: // Winter (Austral Summer): lush deep montane evergreen
                let img = terrainCanopy(
                    key: "south_win",
                    base: NSColor(calibratedRed: 0.14, green: 0.42, blue: 0.28, alpha: 1),
                    highlight: NSColor(calibratedRed: 0.32, green: 0.66, blue: 0.42, alpha: 1)
                )
                img.draw(in: CGRect(origin: .zero, size: sz))
            }
        }
    }

    static func runwayAsphalt() -> NSImage {
        return makeImage(key: "runway", width: 512, height: 128) { ctx, sz in
            ctx.setFillColor(NSColor(calibratedRed: 0.15, green: 0.18, blue: 0.22, alpha: 1).cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))
            ctx.setFillColor(NSColor.white.withAlphaComponent(0.9).cgColor)
            // Centerline dashes
            for x in stride(from: 48.0, through: 444.0, by: 40.0) {
                ctx.fill(CGRect(x: x, y: sz.height / 2 - 2.5, width: 22, height: 5))
            }
            // Threshold piano keys
            for y in stride(from: 16.0, through: 102.0, by: 16.0) {
                ctx.fill(CGRect(x: 10, y: y, width: 26, height: 8))
                ctx.fill(CGRect(x: sz.width - 36, y: y, width: 26, height: 8))
            }
            // Golden taxiway edge strips
            ctx.setFillColor(NSColor(calibratedRed: 0.96, green: 0.77, blue: 0.43, alpha: 0.85).cgColor)
            ctx.fill(CGRect(x: 0, y: 4, width: sz.width, height: 3))
            ctx.fill(CGRect(x: 0, y: sz.height - 7, width: sz.width, height: 3))
        }
    }

    static func highwayAsphalt() -> NSImage {
        return makeImage(key: "highway_asphalt", width: 128, height: 256) { ctx, sz in
            // Dark charcoal asphalt base
            ctx.setFillColor(NSColor(calibratedRed: 0.16, green: 0.17, blue: 0.19, alpha: 1).cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))

            // Subtle asphalt aggregate texture
            var seed: UInt64 = 314159
            for _ in 0..<420 {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let x = CGFloat((seed >> 24) & 0x7F)
                seed = seed &* 6364136223846793005 &+ 1
                let y = CGFloat((seed >> 24) & 0xFF)
                let shade = 0.12 + CGFloat((seed >> 12) & 0x1F) / 255.0
                ctx.setFillColor(NSColor(calibratedWhite: shade, alpha: 0.55).cgColor)
                ctx.fill(CGRect(x: x, y: y, width: 2, height: 2))
            }

            // Concrete shoulder curbs on left & right edges
            ctx.setFillColor(NSColor(calibratedRed: 0.42, green: 0.44, blue: 0.46, alpha: 1).cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: 8, height: sz.height))
            ctx.fill(CGRect(x: sz.width - 8, y: 0, width: 8, height: sz.height))

            // Crisp white outer lane lines
            ctx.setFillColor(NSColor(calibratedWhite: 0.92, alpha: 0.9).cgColor)
            ctx.fill(CGRect(x: 13, y: 0, width: 4, height: sz.height))
            ctx.fill(CGRect(x: sz.width - 17, y: 0, width: 4, height: sz.height))

            // Dashed golden-yellow highway centerline
            ctx.setFillColor(NSColor(calibratedRed: 0.96, green: 0.78, blue: 0.25, alpha: 0.95).cgColor)
            for y in stride(from: 8.0, through: sz.height - 12.0, by: 42.0) {
                ctx.fill(CGRect(x: sz.width / 2 - 2.5, y: y, width: 5, height: 22))
            }
        }
    }

    static func railTrackBed() -> NSImage {
        return makeImage(key: "rail_track_bed", width: 128, height: 256) { ctx, sz in
            // Crushed stone ballast base
            ctx.setFillColor(NSColor(calibratedRed: 0.30, green: 0.28, blue: 0.26, alpha: 1).cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))

            // Subtle gravel speckle
            var seed: UInt64 = 556677
            for _ in 0..<450 {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let x = CGFloat((seed >> 24) & 0x7F)
                seed = seed &* 6364136223846793005 &+ 1
                let y = CGFloat((seed >> 24) & 0xFF)
                let v = 0.22 + CGFloat((seed >> 10) & 0x3F) / 255.0
                ctx.setFillColor(NSColor(calibratedRed: v, green: v * 0.96, blue: v * 0.90, alpha: 0.6).cgColor)
                ctx.fill(CGRect(x: x, y: y, width: 2.5, height: 2.5))
            }

            // Wooden / concrete sleepers (crossties)
            ctx.setFillColor(NSColor(calibratedRed: 0.22, green: 0.16, blue: 0.12, alpha: 0.95).cgColor)
            for y in stride(from: 4.0, through: sz.height - 4.0, by: 16.0) {
                ctx.fill(CGRect(x: 14, y: y, width: sz.width - 28, height: 6))
            }

            // Parallel gleaming steel rails
            ctx.setFillColor(NSColor(calibratedRed: 0.78, green: 0.83, blue: 0.88, alpha: 1).cgColor)
            ctx.fill(CGRect(x: 32, y: 0, width: 8, height: sz.height))
            ctx.fill(CGRect(x: sz.width - 40, y: 0, width: 8, height: sz.height))

            // Bright specular rail crown highlights
            ctx.setFillColor(NSColor(calibratedWhite: 0.96, alpha: 0.9).cgColor)
            ctx.fill(CGRect(x: 35, y: 0, width: 2.5, height: sz.height))
            ctx.fill(CGRect(x: sz.width - 37.5, y: 0, width: 2.5, height: sz.height))
        }
    }

    static func maglevGuideway() -> NSImage {
        return makeImage(key: "maglev_guideway", width: 128, height: 256) { ctx, sz in
            // Sleek light-concrete elevated guideway slab
            ctx.setFillColor(NSColor(calibratedRed: 0.42, green: 0.46, blue: 0.50, alpha: 1).cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))

            // Concrete deck expansion joints
            ctx.setFillColor(NSColor(calibratedWhite: 0.25, alpha: 0.55).cgColor)
            for y in stride(from: 0.0, through: sz.height, by: 32.0) {
                ctx.fill(CGRect(x: 0, y: y, width: sz.width, height: 2))
            }

            // Side safety parapets
            ctx.setFillColor(NSColor(calibratedRed: 0.62, green: 0.67, blue: 0.72, alpha: 1).cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: 10, height: sz.height))
            ctx.fill(CGRect(x: sz.width - 10, y: 0, width: 10, height: sz.height))

            // Twin metallic induction rails
            ctx.setFillColor(NSColor(calibratedRed: 0.82, green: 0.88, blue: 0.94, alpha: 1).cgColor)
            ctx.fill(CGRect(x: 28, y: 0, width: 9, height: sz.height))
            ctx.fill(CGRect(x: sz.width - 37, y: 0, width: 9, height: sz.height))

            // Center electromagnetic coil strip
            ctx.setFillColor(NSColor(calibratedRed: 0.14, green: 0.72, blue: 0.88, alpha: 0.85).cgColor)
            ctx.fill(CGRect(x: sz.width / 2 - 4, y: 0, width: 8, height: sz.height))
        }
    }
}
