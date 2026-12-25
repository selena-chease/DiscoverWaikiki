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
                ? NSColor(calibratedRed: 0.03, green: 0.16, blue: 0.28, alpha: 1)
                : NSColor(calibratedRed: 0.07, green: 0.43, blue: 0.57, alpha: 1)
            ctx.setFillColor(deep.cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))

            // Layered organic ocean caustic arcs
            var seed: UInt64 = 424242
            for _ in 0..<180 {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let x = CGFloat((seed >> 24) & 0x1FF)
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let y = CGFloat((seed >> 24) & 0x1FF)
                let w: CGFloat = 42 + CGFloat((seed >> 10) & 0x3F)
                let col = night
                    ? NSColor(calibratedRed: 0.10, green: 0.44, blue: 0.58, alpha: 0.16)
                    : NSColor(calibratedRed: 0.32, green: 0.80, blue: 0.88, alpha: 0.22)
                ctx.setStrokeColor(col.cgColor)
                ctx.setLineWidth(2.2)
                ctx.beginPath()
                ctx.move(to: CGPoint(x: x - w * 0.5, y: y))
                ctx.addQuadCurve(to: CGPoint(x: x + w * 0.5, y: y), control: CGPoint(x: x, y: y + 9))
                ctx.strokePath()
            }
        }
    }

    static func terrainCanopy(key: String, base: NSColor, highlight: NSColor) -> NSImage {
        return makeImage(key: "terrain_\(key)", width: 256, height: 256) { ctx, sz in
            ctx.setFillColor(base.cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))
            var seed: UInt64 = 998877 &+ UInt64(key.hashValue & 0xFFFF)
            for _ in 0..<360 {
                seed = seed &* 6364136223846793005 &+ 1
                let x = CGFloat((seed >> 20) & 0xFF)
                seed = seed &* 6364136223846793005 &+ 1
                let y = CGFloat((seed >> 20) & 0xFF)
                let r: CGFloat = 4 + CGFloat((seed >> 8) & 0xF)
                let roll = (seed >> 16) & 0x3
                if roll == 0 {
                    ctx.setFillColor(NSColor.black.withAlphaComponent(0.10).cgColor)
                } else {
                    ctx.setFillColor(highlight.withAlphaComponent(0.24).cgColor)
                }
                ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
            }
        }
    }

    static func biomeWetland() -> NSImage {
        return makeImage(key: "biome_wetland", width: 256, height: 256) { ctx, sz in
            ctx.setFillColor(NSColor(calibratedRed: 0.16, green: 0.42, blue: 0.29, alpha: 1).cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))
            var seed: UInt64 = 445566
            for _ in 0..<180 {
                seed = seed &* 6364136223846793005 &+ 1
                let x = CGFloat((seed >> 20) & 0xFF)
                seed = seed &* 6364136223846793005 &+ 1
                let y = CGFloat((seed >> 20) & 0xFF)
                let rx: CGFloat = 7 + CGFloat((seed >> 10) & 0x13)
                let ry: CGFloat = 4 + CGFloat((seed >> 6) & 0xB)
                let isPool = ((seed >> 16) & 0x3) == 0
                if isPool {
                    ctx.setFillColor(NSColor(calibratedRed: 0.12, green: 0.56, blue: 0.66, alpha: 0.48).cgColor)
                } else {
                    ctx.setFillColor(NSColor(calibratedRed: 0.30, green: 0.58, blue: 0.36, alpha: 0.28).cgColor)
                }
                ctx.fillEllipse(in: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2))
            }
        }
    }

    static func biomeSavanna(golden: Bool) -> NSImage {
        return makeImage(key: "biome_savanna_\(golden)", width: 256, height: 256) { ctx, sz in
            let base = golden
                ? NSColor(calibratedRed: 0.46, green: 0.50, blue: 0.24, alpha: 1)
                : NSColor(calibratedRed: 0.36, green: 0.48, blue: 0.24, alpha: 1)
            ctx.setFillColor(base.cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))
            var seed: UInt64 = 778899
            for _ in 0..<320 {
                seed = seed &* 6364136223846793005 &+ 1
                let x = CGFloat((seed >> 20) & 0xFF)
                seed = seed &* 6364136223846793005 &+ 1
                let y = CGFloat((seed >> 20) & 0xFF)
                let r: CGFloat = 4 + CGFloat((seed >> 8) & 0xE)
                let roll = (seed >> 14) & 0x7
                if roll == 0 {
                    ctx.setFillColor(NSColor(calibratedRed: 0.90, green: 0.74, blue: 0.28, alpha: golden ? 0.38 : 0.22).cgColor)
                } else if roll < 4 {
                    ctx.setFillColor(NSColor(calibratedRed: 0.56, green: 0.62, blue: 0.30, alpha: 0.25).cgColor)
                } else {
                    ctx.setFillColor(NSColor(calibratedRed: 0.24, green: 0.38, blue: 0.20, alpha: 0.24).cgColor)
                }
                ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
            }
        }
    }

    static func biomeCaatingaDunes() -> NSImage {
        return makeImage(key: "biome_caatinga", width: 256, height: 256) { ctx, sz in
            ctx.setFillColor(NSColor(calibratedRed: 0.62, green: 0.54, blue: 0.34, alpha: 1).cgColor)
            ctx.fill(CGRect(origin: .zero, size: sz))
            var seed: UInt64 = 223344
            for _ in 0..<280 {
                seed = seed &* 6364136223846793005 &+ 1
                let x = CGFloat((seed >> 20) & 0xFF)
                seed = seed &* 6364136223846793005 &+ 1
                let y = CGFloat((seed >> 20) & 0xFF)
                let r: CGFloat = 5 + CGFloat((seed >> 8) & 0x11)
                let roll = (seed >> 15) & 0x3
                if roll == 0 {
                    ctx.setFillColor(NSColor(calibratedRed: 0.86, green: 0.78, blue: 0.58, alpha: 0.30).cgColor)
                } else if roll == 1 {
                    ctx.setFillColor(NSColor(calibratedRed: 0.44, green: 0.48, blue: 0.28, alpha: 0.25).cgColor)
                } else {
                    ctx.setFillColor(NSColor(calibratedRed: 0.72, green: 0.56, blue: 0.36, alpha: 0.24).cgColor)
                }
                ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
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
