import SceneKit
import AppKit

enum WaikikiSceneBuilder {
    static func buildUnifiedWorld(season: SeasonKind, isNight: Bool) -> SCNScene {
        let scene = SCNScene()
        setupLights(in: scene)

        let root = SCNNode()
        root.name = "worldRoot"
        scene.rootNode.addChildNode(root)

        buildOcean(in: root)
        buildExtrudedGeography(in: root, season: season)
        buildCoastalDetails(in: root, season: season)
        buildTerrainElevationAndBiomes(in: root, season: season)
        buildRivers(in: root, season: season)
        buildRoadNetworks(in: root)
        buildUrbanDistricts(in: root)
        buildNovaAureliaMetropolis(in: root)
        buildCaribbeanLandmarks(in: root, season: season)
        buildSouthAmericaLandmarks(in: root, season: season)
        buildTransitNetworks(in: root)
        buildSightBeacons(in: root)

        let userRoute = SCNNode()
        userRoute.name = "userRouteGroup"
        root.addChildNode(userRoute)

        applyTimeOfDay(to: scene, hour: isNight ? 21.5 : 12.0)
        return scene
    }

    // MARK: - Dynamic 24-Hour Lighting Engine (No Scene Rebuild Required!)
    static func setupLights(in scene: SCNScene) {
        let sunNode = SCNNode()
        sunNode.name = "light_sun"
        let sun = SCNLight()
        sun.type = .directional
        sun.castsShadow = true
        sun.shadowRadius = 4.0
        sun.shadowSampleCount = 8
        sun.shadowMode = .deferred
        sun.shadowColor = NSColor(calibratedWhite: 0, alpha: 0.42)
        sun.orthographicScale = 95
        sun.zNear = 10
        sun.zFar = 360
        sunNode.light = sun
        scene.rootNode.addChildNode(sunNode)

        let ambNode = SCNNode()
        ambNode.name = "light_ambient"
        let amb = SCNLight()
        amb.type = .ambient
        ambNode.light = amb
        scene.rootNode.addChildNode(ambNode)

        let rimNode = SCNNode()
        rimNode.name = "light_rim"
        let rim = SCNLight()
        rim.type = .omni
        rimNode.light = rim
        rimNode.position = SCNVector3(-55, 48, -65)
        scene.rootNode.addChildNode(rimNode)
    }

    static func applyTimeOfDay(to scene: SCNScene, hour: Double) {
        // Compute solar elevation: noon (13.0) = +1.0, midnight (1.0) = -1.0
        let phase = ((hour - 13.0) / 24.0) * (.pi * 2.0)
        let sunElev = cos(phase) // -1..+1
        let dayFactor = CGFloat(max(0.0, min(1.0, (sunElev + 0.22) / 0.65)))
        let sunsetFactor = CGFloat(max(0.0, 1.0 - abs(sunElev + 0.02) * 3.2))
        let nightFactor = 1.0 - dayFactor

        let skyNight = NSColor(calibratedRed: 0.018, green: 0.050, blue: 0.110, alpha: 1)
        let skyDay = NSColor(calibratedRed: 0.08, green: 0.30, blue: 0.46, alpha: 1)
        let skySunset = NSColor(calibratedRed: 0.18, green: 0.14, blue: 0.26, alpha: 1)

        var bg = blend(skyNight, skyDay, t: dayFactor)
        bg = blend(bg, skySunset, t: sunsetFactor * 0.7)
        scene.background.contents = bg
        scene.fogColor = bg
        scene.fogStartDistance = 165
        scene.fogEndDistance = 330

        if let sunNode = scene.rootNode.childNode(withName: "light_sun", recursively: false),
           let sun = sunNode.light {
            let az = CGFloat(sin(phase)) * 120.0
            let alt = CGFloat(max(28.0, 32.0 + max(0, sunElev) * 95.0))
            sunNode.position = SCNVector3(az, alt, 58)
            sunNode.look(at: SCNVector3(0, 0, -10))

            let colNight = NSColor(calibratedRed: 0.46, green: 0.72, blue: 1.0, alpha: 1)
            let colDay = NSColor(calibratedRed: 1.0, green: 0.97, blue: 0.90, alpha: 1)
            let colSet = NSColor(calibratedRed: 1.0, green: 0.60, blue: 0.28, alpha: 1)
            var sCol = blend(colNight, colDay, t: dayFactor)
            sCol = blend(sCol, colSet, t: sunsetFactor * 0.85)
            sun.color = sCol
            sun.intensity = 680 + dayFactor * 880
        }

        if let amb = scene.rootNode.childNode(withName: "light_ambient", recursively: false)?.light {
            let aNight = NSColor(calibratedRed: 0.18, green: 0.32, blue: 0.52, alpha: 1)
            let aDay = NSColor(calibratedRed: 0.60, green: 0.76, blue: 0.90, alpha: 1)
            amb.color = blend(aNight, aDay, t: dayFactor)
            amb.intensity = 340 + dayFactor * 260
        }

        if let rim = scene.rootNode.childNode(withName: "light_rim", recursively: false)?.light {
            rim.color = nightFactor > 0.5 ? hex("#f5c46e") : hex("#20a4c8")
            rim.intensity = 320 + nightFactor * 380
        }

        // Modulate ocean daylight turquoise vs moonlit sapphire & city night window glow
        if let sea = scene.rootNode.childNode(withName: "oceanSurface", recursively: true)?.geometry?.firstMaterial {
            let daySea = NSColor(calibratedRed: 0.06, green: 0.42, blue: 0.60, alpha: 1)
            let nightSea = NSColor(calibratedRed: 0.02, green: 0.11, blue: 0.22, alpha: 1)
            let setSea = NSColor(calibratedRed: 0.16, green: 0.26, blue: 0.40, alpha: 1)
            var em = blend( hex("#04192e"), hex("#0d4f6b"), t: dayFactor)
            em = blend(em, hex("#3b2838"), t: sunsetFactor * 0.55)
            sea.emission.contents = em
            sea.multiply.contents = blend(blend(nightSea, daySea, t: dayFactor), setSea, t: sunsetFactor * 0.4)
        }

        scene.rootNode.enumerateChildNodes { node, _ in
            if node.name?.hasPrefix("nightLit") == true, let g = node.geometry {
                for m in g.materials {
                    m.emission.intensity = 0.08 + nightFactor * 0.92
                }
            }
        }
    }

    private static func blend(_ a: NSColor, _ b: NSColor, t: CGFloat) -> NSColor {
        let clamped = max(0, min(1, t))
        return a.blended(withFraction: clamped, of: b) ?? a
    }

    // MARK: - Helpers
    private static func hex(_ s: String, alpha: CGFloat = 1.0) -> NSColor {
        let cleaned = s.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = CGFloat((int >> 16) & 0xFF) / 255.0
        let g = CGFloat((int >> 8) & 0xFF) / 255.0
        let b = CGFloat(int & 0xFF) / 255.0
        return NSColor(calibratedRed: r, green: g, blue: b, alpha: alpha)
    }

    private static func mat(
        _ color: Any,
        roughness: CGFloat = 0.48,
        metalness: CGFloat = 0.08,
        emission: Any? = nil,
        transparency: CGFloat = 1.0,
        wrap: Bool = false
    ) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = color
        m.roughness.contents = roughness
        m.metalness.contents = metalness
        if let em = emission { m.emission.contents = em }
        m.transparency = transparency
        if wrap {
            m.diffuse.wrapS = .repeat
            m.diffuse.wrapT = .repeat
            if emission != nil {
                m.emission.wrapS = .repeat
                m.emission.wrapT = .repeat
            }
        }
        return m
    }

    private static func tag(_ node: SCNNode, sightID: String) {
        if node.name == "nightLit" {
            node.name = "nightLit:\(sightID)"
        } else if node.name == nil {
            node.name = "sight:\(sightID)"
        }
        for c in node.childNodes {
            tag(c, sightID: sightID)
        }
    }

    // MARK: - Vast Animated Normal-Mapped Ocean
    private static func buildOcean(in root: SCNNode) {
        let waveTex = TextureFactory.oceanWaves(night: false)
        let normTex = TextureFactory.oceanNormalMap()
        let oceanMat = mat(waveTex, roughness: 0.11, metalness: 0.32, emission: hex("#072a42"), wrap: true)
        oceanMat.diffuse.contentsTransform = SCNMatrix4MakeScale(42, 42, 1)
        oceanMat.normal.contents = normTex
        oceanMat.normal.intensity = 0.65
        oceanMat.normal.wrapS = .repeat
        oceanMat.normal.wrapT = .repeat
        oceanMat.normal.contentsTransform = SCNMatrix4MakeScale(68, 68, 1)

        let anim = CABasicAnimation(keyPath: "contentsTransform")
        anim.fromValue = NSValue(caTransform3D: CATransform3DMakeScale(42, 42, 1))
        var dst = CATransform3DMakeScale(42, 42, 1)
        dst = CATransform3DTranslate(dst, 1.0, 0.5, 0)
        anim.toValue = NSValue(caTransform3D: dst)
        anim.duration = 34
        anim.repeatCount = .infinity
        oceanMat.diffuse.addAnimation(anim, forKey: "waveScroll")

        let normAnim = CABasicAnimation(keyPath: "contentsTransform")
        normAnim.fromValue = NSValue(caTransform3D: CATransform3DMakeScale(68, 68, 1))
        var nDst = CATransform3DMakeScale(68, 68, 1)
        nDst = CATransform3DTranslate(nDst, -1.0, 0.75, 0)
        normAnim.toValue = NSValue(caTransform3D: nDst)
        normAnim.duration = 24
        normAnim.repeatCount = .infinity
        oceanMat.normal.addAnimation(normAnim, forKey: "rippleScroll")

        let sea = SCNBox(width: 440, height: 0.5, length: 440, chamferRadius: 0)
        sea.materials = [oceanMat]
        let seaNode = SCNNode(geometry: sea)
        seaNode.name = "oceanSurface"
        seaNode.position = SCNVector3(0, -0.26, 0)
        root.addChildNode(seaNode)
    }

    private static func applyTerrainRelief(_ material: SCNMaterial, scale: CGFloat = 0.22, intensity: CGFloat = 0.52) {
        let xf = SCNMatrix4MakeScale(scale, scale, 1)
        material.diffuse.contentsTransform = xf
        let norm = TextureFactory.terrainNormalMap()
        material.normal.contents = norm
        material.normal.intensity = intensity
        material.normal.wrapS = .repeat
        material.normal.wrapT = .repeat
        material.normal.contentsTransform = SCNMatrix4MakeScale(scale * 1.8, scale * 1.8, 1)
    }

    // MARK: - Real-Scale Extruded Coastlines, Biomes & Layered Coasts (128 Polygons across 32 Regions!)
    private static func buildExtrudedGeography(in root: SCNNode, season: SeasonKind) {
        let geoGroup = SCNNode()
        geoGroup.name = "geographyGroup"
        let sk = season.rawValue

        // Seasonally responsive procedural biome surfaces with fine-grained 3D normal relief
        let caribTex: NSImage = {
            switch season {
            case .winter:
                return TextureFactory.terrainCanopy(key: "carib_win", base: hex("#2b7d4c"), highlight: hex("#66cc82"))
            case .spring:
                return TextureFactory.terrainCanopy(key: "carib_spr", base: hex("#248248"), highlight: hex("#5cd478"), accent: hex("#f26b8a"), accentMod: 3)
            case .summer:
                return TextureFactory.terrainCanopy(key: "carib_sum", base: hex("#1a6339"), highlight: hex("#3fa65e"))
            case .autumn:
                return TextureFactory.terrainCanopy(key: "carib_aut", base: hex("#3e753d"), highlight: hex("#8cb856"), accent: hex("#e09f3e"), accentMod: 3)
            }
        }()
        let amazonTex: NSImage = {
            switch season {
            case .winter: // Flooded wet-season deep jungle
                return TextureFactory.terrainCanopy(key: "amz_win", base: hex("#11472c"), highlight: hex("#24784a"), accent: hex("#1a758a"), accentMod: 3)
            case .spring: // Lush high-water bloom
                return TextureFactory.terrainCanopy(key: "amz_spr", base: hex("#165732"), highlight: hex("#369454"), accent: hex("#d96690"), accentMod: 2)
            case .summer: // Dry-season sun-dappled rainforest
                return TextureFactory.terrainCanopy(key: "amz_sum", base: hex("#205c33"), highlight: hex("#4d944c"))
            case .autumn: // Late dry-season olive-bronze rainforest
                return TextureFactory.terrainCanopy(key: "amz_aut", base: hex("#2c5e30"), highlight: hex("#6e9944"), accent: hex("#c9963b"), accentMod: 2)
            }
        }()
        let atlanticTex: NSImage = {
            switch season {
            case .winter:
                return TextureFactory.terrainCanopy(key: "atl_win", base: hex("#1e5e3d"), highlight: hex("#4a9660"))
            case .spring:
                return TextureFactory.terrainCanopy(key: "atl_spr", base: hex("#226340"), highlight: hex("#529e64"), accent: hex("#b565d9"), accentMod: 3)
            case .summer:
                return TextureFactory.terrainCanopy(key: "atl_sum", base: hex("#245242"), highlight: hex("#5d877a"))
            case .autumn:
                return TextureFactory.terrainCanopy(key: "atl_aut", base: hex("#3c6338"), highlight: hex("#809e4b"), accent: hex("#e8b838"), accentMod: 3)
            }
        }()
        let floridaTex: NSImage = {
            switch season {
            case .winter:
                return TextureFactory.terrainCanopy(key: "fla_win", base: hex("#425c54"), highlight: hex("#6c8a80"))
            case .spring:
                return TextureFactory.terrainCanopy(key: "fla_spr", base: hex("#386e4e"), highlight: hex("#6bb07c"), accent: hex("#f28599"), accentMod: 2)
            case .summer:
                return TextureFactory.terrainCanopy(key: "fla_sum", base: hex("#2c6344"), highlight: hex("#569968"))
            case .autumn:
                return TextureFactory.terrainCanopy(key: "fla_aut", base: hex("#6e5836"), highlight: hex("#b57c3c"), accent: hex("#d95d39"), accentMod: 4)
            }
        }()

        let caribTop = mat(caribTex, roughness: 0.76, wrap: true)
        let amazonTop = mat(amazonTex, roughness: 0.84, wrap: true)
        let wetlandTop = mat(TextureFactory.biomeWetland(season: sk), roughness: 0.56, metalness: 0.16, wrap: true)
        let cerradoTop = mat(TextureFactory.biomeSavanna(season: sk), roughness: 0.80, wrap: true)
        let caatingaTop = mat(TextureFactory.biomeCaatingaDunes(season: sk), roughness: 0.84, wrap: true)
        let atlanticTop = mat(atlanticTex, roughness: 0.78, wrap: true)
        let southAlpineTop = mat(TextureFactory.biomeAlpineSouth(season: sk), roughness: season == .summer ? 0.55 : 0.78, wrap: true)
        let floridaTop = mat(floridaTex, roughness: 0.80, wrap: true)

        for m in [caribTop, amazonTop, wetlandTop, cerradoTop, caatingaTop, atlanticTop, southAlpineTop, floridaTop] {
            applyTerrainRelief(m, scale: 4.5, intensity: 0.48)
        }

        // Coastal cliff, sandy beach, surf foam, and seasonal shallow turquoise lagoon shelf materials
        let beachSand = mat(NSColor(calibratedRed: 0.90, green: 0.82, blue: 0.66, alpha: 1), roughness: 0.84)
        let highlandCliff = mat(
            season == .summer ? NSColor(calibratedRed: 0.58, green: 0.60, blue: 0.64, alpha: 1) : NSColor(calibratedRed: 0.56, green: 0.49, blue: 0.42, alpha: 1),
            roughness: 0.86
        )
        let surfFoamMat = mat(NSColor(calibratedRed: 0.82, green: 0.96, blue: 0.99, alpha: 1), roughness: 0.30, emission: hex("#2d8ca6"), transparency: 0.48)
        let caribShelfCol = season == .winter ? hex("#24dce8") : (season == .autumn ? hex("#1ab8c9") : hex("#1ec4d6"))
        let caribShelfMat = mat(caribShelfCol, roughness: 0.14, metalness: 0.22, emission: hex("#0e6273"), transparency: season == .winter ? 0.54 : 0.45)
        let atlanticShelfMat = mat(hex("#1489a6"), roughness: 0.16, metalness: 0.24, emission: hex("#084152"), transparency: 0.38)

        let wetlandIDs: Set<String> = ["br-mt", "br-ms"]
        let cerradoIDs: Set<String> = ["br-go", "br-df", "br-to", "br-mg"]
        let caatingaIDs: Set<String> = ["br-ma", "br-pi", "br-ce", "br-rn", "br-pb", "br-pe", "br-al", "br-se", "br-ba"]
        let southAlpineIDs: Set<String> = ["br-pr", "br-sc", "br-rs"]
        let atlanticIDs: Set<String> = ["br-es", "br-rj", "br-sp"]

        for reg in GeographyData.regions {
            let topMat: SCNMaterial
            if reg.provinceKey == "waikiki" {
                topMat = caribTop
            } else if reg.provinceKey == "external" {
                topMat = floridaTop
            } else if wetlandIDs.contains(reg.id) {
                topMat = wetlandTop
            } else if cerradoIDs.contains(reg.id) {
                topMat = cerradoTop
            } else if caatingaIDs.contains(reg.id) {
                topMat = caatingaTop
            } else if southAlpineIDs.contains(reg.id) {
                topMat = southAlpineTop
            } else if atlanticIDs.contains(reg.id) {
                topMat = atlanticTop
            } else {
                topMat = amazonTop
            }

            let path = NSBezierPath()
            var minX: CGFloat = .greatestFiniteMagnitude
            var maxX: CGFloat = -.greatestFiniteMagnitude
            var minZ: CGFloat = .greatestFiniteMagnitude
            var maxZ: CGFloat = -.greatestFiniteMagnitude

            for loop in reg.loops where loop.count >= 3 {
                path.move(to: NSPoint(x: loop[0].0, y: -loop[0].1))
                for pt in loop {
                    minX = min(minX, pt.0)
                    maxX = max(maxX, pt.0)
                    minZ = min(minZ, pt.1)
                    maxZ = max(maxZ, pt.1)
                }
                for pt in loop.dropFirst() {
                    path.line(to: NSPoint(x: pt.0, y: -pt.1))
                }
                path.close()
            }

            let h = reg.elevation
            let sideMat = h >= 0.72 ? highlandCliff : beachSand
            let shape = SCNShape(path: path, extrusionDepth: h)
            shape.chamferRadius = min(0.11, h * 0.24)
            // SCNShape materials: [front(top), back(bottom), side, chamfer]
            shape.materials = [topMat, beachSand, sideMat, beachSand]

            let node = SCNNode(geometry: shape)
            node.eulerAngles.x = -.pi / 2
            node.position = SCNVector3(0, h / 2.0, 0)
            geoGroup.addChildNode(node)

            // Layered Coastal Beach Terrace + Shallow Turquoise Shelf around coastlines
            let cx = (minX + maxX) * 0.5
            let cz = (minZ + maxZ) * 0.5
            let span = max(4.0, max(maxX - minX, maxZ - minZ))
            let isIsland = reg.provinceKey == "waikiki" || reg.id == "florida"
            let beachScale = 1.0 + min(0.06, (isIsland ? 0.45 : 0.30) / span)
            let shelfScale = 1.0 + min(0.16, (isIsland ? 1.45 : 1.05) / span)

            // Golden sandy beach apron hugging the shoreline
            let beachShape = SCNShape(path: path, extrusionDepth: 0.14)
            beachShape.chamferRadius = 0.04
            beachShape.materials = [beachSand]
            let bNode = SCNNode(geometry: beachShape)
            bNode.eulerAngles.x = -.pi / 2
            bNode.scale = SCNVector3(beachScale, beachScale, 1.0)
            bNode.position = SCNVector3(cx * (1.0 - beachScale), 0.07, cz * (1.0 - beachScale))
            geoGroup.addChildNode(bNode)

            // Soft white surf foam edge & turquoise shallow continental shelf
            let shelfShape = SCNShape(path: path, extrusionDepth: 0.06)
            shelfShape.materials = [isIsland ? caribShelfMat : atlanticShelfMat]
            let sNode = SCNNode(geometry: shelfShape)
            sNode.eulerAngles.x = -.pi / 2
            sNode.scale = SCNVector3(shelfScale, shelfScale, 1.0)
            sNode.position = SCNVector3(cx * (1.0 - shelfScale), 0.015, cz * (1.0 - shelfScale))
            geoGroup.addChildNode(sNode)

            if isIsland {
                let foamScale = 1.0 + min(0.09, 0.72 / span)
                let foamShape = SCNShape(path: path, extrusionDepth: 0.04)
                foamShape.materials = [surfFoamMat]
                let fNode = SCNNode(geometry: foamShape)
                fNode.eulerAngles.x = -.pi / 2
                fNode.scale = SCNVector3(foamScale, foamScale, 1.0)
                fNode.position = SCNVector3(cx * (1.0 - foamScale), 0.032, cz * (1.0 - foamScale))
                geoGroup.addChildNode(fNode)
            }
        }

        root.addChildNode(geoGroup)
    }

    // MARK: - Coral Atolls, Island Cays, Working Seaports, Marinas & Rotating Lighthouses
    private static func buildCoastalDetails(in root: SCNNode, season: SeasonKind) {
        let coast = SCNNode()
        coast.name = "coastalDetailsGroup"

        let sandMat = mat(NSColor(calibratedRed: 0.94, green: 0.88, blue: 0.74, alpha: 1), roughness: 0.82)
        let reefGlow = mat(hex(season == .winter ? "#28e5f5" : "#22d3e6"), roughness: 0.14, metalness: 0.25, emission: hex("#0e6b7d"), transparency: season == .winter ? 0.58 : 0.48)
        let cayLushHex: String = {
            switch season {
            case .winter: return "#389e5a"
            case .spring: return "#46b065"
            case .summer: return "#287a46"
            case .autumn: return "#6e9644"
            }
        }()
        let cayLush = mat(hex(cayLushHex), roughness: 0.78)
        let concretePier = mat(NSColor(calibratedRed: 0.66, green: 0.69, blue: 0.73, alpha: 1), roughness: 0.68)
        let craneRed = mat(hex("#d94e3b"), roughness: 0.35, metalness: 0.55)
        let yachtWhite = mat(NSColor.white, roughness: 0.20)
        let sailMat = mat(NSColor(calibratedRed: 0.98, green: 0.96, blue: 0.92, alpha: 1), roughness: 0.35)

        // 1. Coral Cays, Barrier Reefs & Offshore Atolls (Florida Keys, Bahamas Exumas, Jardines del Rey, Abrolhos, Noronha)
        let atolls: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
            // Florida Keys stepping stones
            (-27.8, -73.0, 0.55, 0.28), (-29.0, -72.2, 0.62, 0.30), (-30.4, -71.5, 0.52, 0.26),
            // Bahamas & Turks turquoise cays
            (-19.5, -67.5, 0.95, 0.45), (-12.5, -66.0, 1.15, 0.52), (-4.5, -63.5, 0.88, 0.44),
            (4.0, -58.5, 1.05, 0.48), (14.5, -52.5, 0.92, 0.45), (22.5, -48.5, 0.85, 0.42),
            // Jardines del Rey & Canarreos barrier cays around Cuba
            (-18.5, -59.8, 1.10, 0.34), (-14.2, -59.4, 0.95, 0.30), (-38.5, -53.2, 0.85, 0.36),
            // Marajó Delta barrier isles
            (18.5, -6.2, 1.65, 0.95), (21.2, -5.0, 0.95, 0.55),
            // Fernando de Noronha & Abrolhos Atlantic reefs
            (54.5, -6.5, 0.90, 0.48), (44.8, 39.5, 1.10, 0.58)
        ]
        for (ax, az, aw, al) in atolls {
            let lagoon = SCNCylinder(radius: max(aw, al) * 1.25, height: 0.04)
            lagoon.materials = [reefGlow]
            let ln = SCNNode(geometry: lagoon)
            ln.scale = SCNVector3(1.1, 1.0, 0.72)
            ln.position = SCNVector3(ax, 0.02, az)
            coast.addChildNode(ln)

            let cay = SCNBox(width: aw, height: 0.14, length: al, chamferRadius: min(aw, al) * 0.35)
            cay.materials = [sandMat]
            let cn = SCNNode(geometry: cay)
            cn.position = SCNVector3(ax, 0.07, az)
            coast.addChildNode(cn)

            let veg = SCNBox(width: aw * 0.65, height: 0.12, length: al * 0.62, chamferRadius: min(aw, al) * 0.25)
            veg.materials = [cayLush]
            let vn = SCNNode(geometry: veg)
            vn.position = SCNVector3(ax, 0.16, az)
            coast.addChildNode(vn)
        }

        // 2. Working Seaports, Marina Piers, Container Cranes & Moored Sailboats
        let harbors: [(CGFloat, CGFloat, CGFloat, Bool)] = [
            (-28.4, -55.1, 0.15, true),   // Nova Aurelia Marina & Port
            (-31.5, -63.8, -2.8, false),  // Havana Bay Port
            (8.6, -32.1, 0.1, true),      // Kingston Cruise & Container Pier
            (5.6, -40.2, 0.2, false),     // Santiago Harbor
            (17.5, -5.8, -2.6, false),    // Belém Delta Port
            (32.3, 56.8, 1.4, true),      // Rio Guanabara Harbor & Marina
            (-25.6, -75.6, 1.5, true)     // PortMiami
        ]
        for (hx, hz, yaw, hasYachts) in harbors {
            let port = SCNNode()
            port.position = SCNVector3(hx, 0.10, hz)
            port.eulerAngles.y = yaw

            for px: CGFloat in [-0.36, 0.36] {
                let pier = SCNBox(width: 0.16, height: 0.12, length: 1.35, chamferRadius: 0.02)
                pier.materials = [concretePier]
                let pn = SCNNode(geometry: pier)
                pn.position = SCNVector3(px, 0.04, 0.55)
                port.addChildNode(pn)
            }

            // Port gantry crane
            let craneLeg = SCNBox(width: 0.14, height: 0.58, length: 0.14, chamferRadius: 0.01)
            craneLeg.materials = [craneRed]
            let clN = SCNNode(geometry: craneLeg)
            clN.position = SCNVector3(-0.36, 0.34, 0.45)
            port.addChildNode(clN)
            let boom = SCNBox(width: 0.06, height: 0.06, length: 0.85, chamferRadius: 0.01)
            boom.materials = [craneRed]
            let bmN = SCNNode(geometry: boom)
            bmN.position = SCNVector3(-0.36, 0.62, 0.72)
            bmN.eulerAngles.x = -0.18
            port.addChildNode(bmN)

            // Moored luxury yachts & sailboats in marina
            if hasYachts {
                for (yx, yz): (CGFloat, CGFloat) in [(0.62, 0.55), (0.68, 0.95), (0.12, 0.85)] {
                    let yNode = SCNNode()
                    yNode.position = SCNVector3(yx, -0.02, yz)
                    let hull = SCNBox(width: 0.11, height: 0.07, length: 0.34, chamferRadius: 0.03)
                    hull.materials = [yachtWhite]
                    yNode.addChildNode(SCNNode(geometry: hull))
                    let sail = prismRoof(width: 0.02, height: 0.30, length: 0.20, material: sailMat)
                    sail.eulerAngles.y = 0
                    sail.position = SCNVector3(0, 0.04, 0)
                    yNode.addChildNode(sail)
                    port.addChildNode(yNode)
                }
            }
            coast.addChildNode(port)
        }

        // 3. Coastal Headland Lighthouses with Rotating Night Searchlight Beams
        let lighthouses: [(CGFloat, CGFloat, CGFloat)] = [
            (-31.9, 0.56, -63.7),  // Morro Castle Havana
            (18.5, 0.56, -41.4),   // Punta Maisí Eastern Cuba
            (48.8, 0.62, -38.4),   // Cabo Engaño / Punta Cana
            (20.4, 0.54, -5.2),    // Belém Atlantic Entrance
            (33.4, 0.68, 56.2),    // Rio Guanabara Headland
            (-25.3, 0.42, -75.4)   // Miami Cape Florida
        ]
        let whiteStone = mat(NSColor.white, roughness: 0.35)
        let redBand = mat(hex("#d63a2f"), roughness: 0.35)
        let lanternGlow = mat(hex("#fff3b0"), roughness: 0.1, emission: hex("#ffd166"))
        let beamMat = mat(hex("#ffe999"), roughness: 0.2, emission: hex("#ffd166"), transparency: 0.22)

        for (idx, lh) in lighthouses.enumerated() {
            let lNode = SCNNode()
            lNode.position = SCNVector3(lh.0, lh.1, lh.2)

            let base = SCNCone(topRadius: 0.08, bottomRadius: 0.15, height: 0.72)
            base.materials = [whiteStone]
            let bN = SCNNode(geometry: base)
            bN.position = SCNVector3(0, 0.36, 0)
            lNode.addChildNode(bN)

            let stripe = SCNCylinder(radius: 0.118, height: 0.18)
            stripe.materials = [redBand]
            let sN = SCNNode(geometry: stripe)
            sN.position = SCNVector3(0, 0.42, 0)
            lNode.addChildNode(sN)

            let lantern = SCNCylinder(radius: 0.085, height: 0.14)
            lantern.materials = [lanternGlow]
            let lnN = SCNNode(geometry: lantern)
            lnN.name = "nightLit"
            lnN.position = SCNVector3(0, 0.78, 0)
            lNode.addChildNode(lnN)

            // Rotating light cone
            let pivot = SCNNode()
            pivot.position = SCNVector3(0, 0.78, 0)
            let cone = SCNCone(topRadius: 0.04, bottomRadius: 0.42, height: 2.4)
            cone.materials = [beamMat]
            let cN = SCNNode(geometry: cone)
            cN.name = "nightLit"
            cN.eulerAngles.x = -.pi / 2 - 0.08
            cN.position = SCNVector3(0, -0.09, 1.25)
            pivot.addChildNode(cN)
            pivot.runAction(SCNAction.repeatForever(SCNAction.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 6.5 + Double(idx) * 0.6)))
            lNode.addChildNode(pivot)

            coast.addChildNode(lNode)
        }

        root.addChildNode(coast)
    }

    // MARK: - Sculpted 3D Terrain Elevation, Mountain Ranges & Biome Vegetation
    private static func buildTerrainElevationAndBiomes(in root: SCNNode, season: SeasonKind) {
        let terrain = SCNNode()
        terrain.name = "terrainReliefGroup"

        let rockDark = mat(hex(season == .summer ? "#536273" : "#4b5563"), roughness: 0.86)
        let rockWarm = mat(hex(season == .autumn ? "#9c6c44" : (season == .winter ? "#636b48" : "#7b5b47")), roughness: 0.84)
        let rockLush = mat(hex(season == .autumn ? "#4f6b3e" : "#355c42"), roughness: 0.82)
        let rockAlpine = mat(hex("#505c6b"), roughness: 0.80)
        let snowMat = mat(NSColor.white, roughness: 0.26, emission: hex("#264366"))

        let savannaPlateauHex: String = {
            switch season {
            case .winter: return "#347039"
            case .spring: return "#467d3b"
            case .summer: return "#5e6e3e"
            case .autumn: return "#9e7b2f"
            }
        }()
        let southPlateauHex: String = {
            switch season {
            case .summer: return "#b8d0de" // Frosted winter snow-dusted southern plateau!
            case .autumn: return "#5d7a3e"
            case .spring: return "#486b4a"
            case .winter: return "#2c633e"
            }
        }()
        let plateauSavanna = mat(hex(savannaPlateauHex), roughness: 0.84)
        let plateauRainforest = mat(hex(season == .autumn ? "#2f6134" : "#1f5936"), roughness: 0.86)
        let plateauSouth = mat(hex(southPlateauHex), roughness: season == .summer ? 0.45 : 0.82)

        // Distinct northern (Caribbean) vs southern (Andean/Austral) seasonal snowpacks
        let haitiSnowRatio: CGFloat = {
            switch season {
            case .summer: return 0.72 // Peak Haiti + Andes Ski Season
            case .winter: return 0.62 // Crisp Northern Winter Snowpack
            case .spring: return 0.44
            case .autumn: return 0.32
            }
        }()
        let andesSnowRatio: CGFloat = {
            switch season {
            case .summer: return 0.76 // Deep Austral Winter Powder Blanket!
            case .spring: return 0.48
            case .winter: return 0.38 // Austral Summer High Glaciers
            case .autumn: return 0.34
            }
        }()

        // 1. Stepped Interior Highland Plateaus (seasonally tinted relief)
        let plateaus: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, SCNMaterial)] = [
            // Guiana Highlands foothills
            (-21.5, -13.5, 5.2, 0.45, 3.6, plateauRainforest),
            (-11.0, -14.0, 4.4, 0.40, 3.2, plateauRainforest),
            // Central Brazilian Plateau (Planalto Central)
            (13.5, 29.0, 6.4, 0.34, 4.8, plateauSavanna),
            (25.0, 26.0, 5.8, 0.36, 4.6, plateauSavanna),
            // Serra do Espinhaço tableland
            (31.5, 39.5, 4.6, 0.42, 6.2, rockWarm),
            // Southern Highlands (Paraná / Santa Catarina / Rio Grande do Sul)
            (11.0, 66.5, 5.4, 0.38, 4.2, plateauSouth)
        ]
        for (px, pz, pw, ph, pl, pm) in plateaus {
            let mesa = SCNBox(width: pw, height: ph, length: pl, chamferRadius: ph * 0.45)
            mesa.materials = [pm]
            let mn = SCNNode(geometry: mesa)
            mn.position = SCNVector3(px, 0.62 + ph * 0.45, pz)
            terrain.addChildNode(mn)
        }

        // 2. Major 3D Mountain Ranges across the Islands & Continent
        // Sierra de los Órganos (Western Cuba)
        addMountainRange(in: terrain, baseY: 0.55, peaks: [
            (-50.5, -56.5, 1.4, 1.65), (-48.2, -57.8, 1.2, 1.35), (-43.2, -60.5, 1.3, 1.50)
        ], rock: rockLush, snow: nil)

        // Escambray & Sierra Maestra (Central & Eastern Cuba)
        addMountainRange(in: terrain, baseY: 0.55, peaks: [
            (-16.8, -53.2, 1.4, 1.75), (-12.5, -52.8, 1.2, 1.45),
            (-3.2, -45.5, 1.5, 1.95), (1.8, -44.2, 1.6, 2.25),
            (7.8, -42.5, 1.7, 2.55), (11.2, -41.6, 1.5, 2.10), (14.4, -41.2, 1.3, 1.70)
        ], rock: rockLush, snow: season == .winter ? snowMat : nil, snowThreshold: 2.45, snowRatio: 0.28)

        // Blue Mountains (Jamaica)
        addMountainRange(in: terrain, baseY: 0.53, peaks: [
            (5.2, -33.8, 1.15, 1.55), (7.2, -33.6, 1.35, 1.95), (9.6, -33.3, 1.05, 1.40)
        ], rock: rockLush, snow: nil)

        // Cordillera Central & Massif de la Selle (Hispaniola framing Haiti Glacier)
        addMountainRange(
            in: terrain,
            baseY: 0.61,
            peaks: [
                (28.5, -38.8, 1.5, 2.15), (31.2, -40.2, 1.7, 2.65),
                (37.6, -41.6, 1.9, 3.15), (40.5, -42.2, 1.6, 2.65), (43.2, -40.2, 1.4, 2.05)
            ],
            rock: rockAlpine,
            snow: snowMat,
            snowThreshold: (season == .summer || season == .winter) ? 1.95 : 2.50,
            snowRatio: haitiSnowRatio
        )

        // Guiana Highlands & Sandstone Tepuis (Northern Amazonia)
        addMountainRange(in: terrain, baseY: 0.84, peaks: [
            (-23.2, -13.2, 1.9, 2.60), (-20.4, -14.8, 1.7, 2.40),
            (-12.2, -14.8, 1.8, 2.55), (-9.0, -13.0, 1.6, 2.10)
        ], rock: rockWarm, snow: nil)

        // Serra do Espinhaço & Chapada Ridges (Eastern Brazilia)
        addMountainRange(in: terrain, baseY: 0.72, peaks: [
            (33.2, 23.0, 1.8, 2.15), (35.4, 26.2, 1.6, 1.95),
            (31.2, 34.0, 1.9, 2.25), (28.8, 39.2, 1.7, 2.10), (26.6, 44.5, 1.8, 2.30)
        ], rock: rockWarm, snow: nil)

        // Serra da Mantiqueira & Serra do Mar (Southeastern Coastal Mountains — frosted summits in Austral Winter / Summer!)
        addMountainRange(
            in: terrain,
            baseY: 0.72,
            peaks: [
                (23.5, 51.8, 1.7, 2.45), (26.8, 52.4, 1.9, 2.75),
                (29.8, 52.2, 1.6, 2.35), (34.4, 51.0, 1.5, 2.10),
                (15.2, 60.4, 1.6, 2.20), (19.4, 60.8, 1.5, 2.05)
            ],
            rock: rockDark,
            snow: season == .summer ? snowMat : nil,
            snowThreshold: 2.30,
            snowRatio: 0.38
        )

        // Southern Alpine & Andean Cordillera (Sweeping around Val d'Aurelia)
        addMountainRange(
            in: terrain,
            baseY: 0.68,
            peaks: [
                (1.2, 70.5, 2.1, 3.25), (3.8, 73.2, 2.4, 4.10),
                (12.8, 72.5, 2.3, 3.85), (14.6, 76.2, 2.5, 4.30),
                (5.6, 79.4, 2.2, 3.65), (11.2, 80.5, 2.0, 3.40)
            ],
            rock: rockAlpine,
            snow: snowMat,
            snowThreshold: season == .summer ? 1.85 : 2.95,
            snowRatio: andesSnowRatio
        )

        // Live Gentle Alpine Snowfall Flurries during Peak Powder Seasons!
        if season == .summer {
            let andesSnowEmitter = SCNNode()
            andesSnowEmitter.position = SCNVector3(8.5, 6.8, 75.0)
            andesSnowEmitter.addParticleSystem(makeSnowfall(radius: 7.5, rate: 48))
            terrain.addChildNode(andesSnowEmitter)

            let haitiSnowEmitter = SCNNode()
            haitiSnowEmitter.position = SCNVector3(35.5, 5.8, -41.8)
            haitiSnowEmitter.addParticleSystem(makeSnowfall(radius: 5.2, rate: 34))
            terrain.addChildNode(haitiSnowEmitter)
        } else if season == .winter {
            let haitiSnowEmitter = SCNNode()
            haitiSnowEmitter.position = SCNVector3(35.5, 5.8, -41.8)
            haitiSnowEmitter.addParticleSystem(makeSnowfall(radius: 4.5, rate: 26))
            terrain.addChildNode(haitiSnowEmitter)
        }

        // 3. 3D Seasonal Biome Vegetation Groves (Blossoms in Spring, Frosted Pines in Summer, Golden/Amber Foliage in Autumn!)
        buildBiomeGroves(in: terrain, season: season)

        root.addChildNode(terrain)
    }

    private static func addMountainRange(
        in parent: SCNNode,
        baseY: CGFloat,
        peaks: [(CGFloat, CGFloat, CGFloat, CGFloat)],
        rock: SCNMaterial,
        snow: SCNMaterial?,
        snowThreshold: CGFloat = 2.6,
        snowRatio: CGFloat = 0.45
    ) {
        for (idx, p) in peaks.enumerated() {
            let (px, pz, r, h) = p
            let peakNode = SCNNode()
            peakNode.position = SCNVector3(px, baseY, pz)

            // Main sculpted peak (low-segment cone gives natural faceted craggy mountain rock look)
            let cone = SCNCone(topRadius: r * 0.08, bottomRadius: r, height: h)
            cone.radialSegmentCount = 7
            cone.materials = [rock]
            let mainN = SCNNode(geometry: cone)
            mainN.position = SCNVector3(0, h * 0.48, 0)
            mainN.eulerAngles.y = CGFloat(idx) * 0.72
            peakNode.addChildNode(mainN)

            // Secondary flank ridge for organic mountain silhouette
            let subR = r * 0.68
            let subH = h * 0.64
            let subCone = SCNCone(topRadius: subR * 0.1, bottomRadius: subR, height: subH)
            subCone.radialSegmentCount = 6
            subCone.materials = [rock]
            let subN = SCNNode(geometry: subCone)
            let ang = CGFloat(idx) * 1.45
            subN.position = SCNVector3(cos(ang) * r * 0.52, subH * 0.46, sin(ang) * r * 0.52)
            peakNode.addChildNode(subN)

            // Snow cap on high-elevation alpine peaks (matched to cone taper so snow wraps outside rock slope)
            if let snowMat = snow, h >= snowThreshold {
                let capH = h * snowRatio
                let capR = (0.08 + 0.92 * snowRatio) * r * 1.05
                let cap = SCNCone(topRadius: r * 0.095, bottomRadius: capR, height: capH)
                cap.radialSegmentCount = 7
                cap.materials = [snowMat]
                let capN = SCNNode(geometry: cap)
                capN.position = SCNVector3(0, h * 0.98 - capH * 0.50 + 0.03, 0)
                capN.eulerAngles.y = CGFloat(idx) * 0.72
                peakNode.addChildNode(capN)

                // Snow dusting on secondary flank ridge for high peaks
                if snowRatio > 0.55 {
                    let sCapH = subH * (snowRatio * 0.78)
                    let sCapR = (0.10 + 0.90 * snowRatio * 0.78) * subR * 1.05
                    let sCap = SCNCone(topRadius: subR * 0.115, bottomRadius: sCapR, height: sCapH)
                    sCap.radialSegmentCount = 6
                    sCap.materials = [snowMat]
                    let scN = SCNNode(geometry: sCap)
                    scN.position = SCNVector3(cos(ang) * r * 0.52, subH * 0.96 - sCapH * 0.50 + 0.02, sin(ang) * r * 0.52)
                    peakNode.addChildNode(scN)
                }
            }

            parent.addChildNode(peakNode)
        }
    }

    private static func buildBiomeGroves(in parent: SCNNode, season: SeasonKind) {
        let trunkMat = mat(hex("#4a3525"), roughness: 0.90)
        let rainLeaf = mat(hex(season == .autumn ? "#2b6e35" : "#196936"), roughness: 0.82)
        let rainLeafBright = mat(hex(season == .winter ? "#2a8f52" : (season == .autumn ? "#618f3d" : "#2f8a4c")), roughness: 0.80)
        let springPinkBloom = mat(hex("#eb5e94"), roughness: 0.72)
        let springVioletBloom = mat(hex("#a85ee0"), roughness: 0.74)
        let autumnGold = mat(hex("#f0b82d"), roughness: 0.75)
        let autumnCopper = mat(hex("#d4622a"), roughness: 0.78)
        let frostedPine = mat(hex("#cfe6f2"), roughness: 0.42, emission: hex("#233e54"))
        let pineLeaf = mat(hex("#1c4d3a"), roughness: 0.84)

        let palmHex: String = {
            switch season {
            case .winter: return "#389c56"
            case .spring: return "#3eb55f"
            case .summer: return "#267d43"
            case .autumn: return "#6e9e42"
            }
        }()
        let palmLeaf = mat(hex(palmHex), roughness: 0.78)

        // Amazon Rainforest Dense Canopy Clusters (bloom orchids/kapok in Spring, warm bronze accents in Autumn, taller lush domes in Winter)
        let amazonSpots: [(CGFloat, CGFloat)] = [
            (-30.0, -3.5), (-24.0, -2.5), (-22.0, 7.5), (-18.0, 14.5), (-8.0, 6.5),
            (-2.0, 8.0), (4.5, 4.5), (10.0, 2.0), (6.0, 14.0), (-6.0, 16.0),
            (-16.0, 22.0), (2.0, 21.0), (11.5, 11.0), (-27.0, 10.0), (8.5, -1.5),
            (-32.0, 6.0), (-12.0, -7.5), (1.5, -5.5), (12.0, -2.0)
        ]
        let rainScaleY: CGFloat = season == .winter ? 0.84 : 0.70
        for (idx, pt) in amazonSpots.enumerated() {
            let grove = SCNNode()
            grove.position = SCNVector3(pt.0, 0.54, pt.1)
            for j in 0..<4 {
                let a = CGFloat(j) * 1.57 + CGFloat(idx) * 0.5
                let dist: CGFloat = j == 0 ? 0 : 0.65
                let r: CGFloat = j == 0 ? 0.64 : 0.48
                let canopy = SCNSphere(radius: r)
                canopy.segmentCount = 10
                let cMat: SCNMaterial
                if season == .spring && j == 2 && idx % 3 == 0 {
                    cMat = springPinkBloom
                } else if season == .autumn && j == 1 && idx % 3 == 0 {
                    cMat = autumnGold
                } else {
                    cMat = (idx + j) % 2 == 0 ? rainLeaf : rainLeafBright
                }
                canopy.materials = [cMat]
                let cn = SCNNode(geometry: canopy)
                cn.scale = SCNVector3(1.15, rainScaleY, 1.15)
                cn.position = SCNVector3(cos(a) * dist, r * 0.65, sin(a) * dist)
                grove.addChildNode(cn)
            }
            parent.addChildNode(grove)
        }

        // Caribbean & Subtropical Groves (Royal Poinciana / Tabebuia blossoms in Spring, Autumn bronze in Florida!)
        let caribSpots: [(CGFloat, CGFloat, CGFloat)] = [
            (-40.5, 0.56, -58.0), (-20.0, 0.56, -53.8), (-8.5, 0.56, -52.5),
            (-5.0, 0.56, -48.5), (3.5, 0.54, -34.8), (43.5, 0.62, -37.2),
            (-48.5, 0.56, -59.5), (25.0, 0.62, -38.0), (-30.5, 0.42, -80.5), (-32.0, 0.42, -83.5)
        ]
        for (idx, pt) in caribSpots.enumerated() {
            let isFlorida = pt.2 < -74.0
            let grove = SCNNode()
            grove.position = SCNVector3(pt.0, pt.1, pt.2)
            for (k, dx) in ([-0.42, 0.0, 0.44] as [CGFloat]).enumerated() {
                let tr = SCNCylinder(radius: 0.045, height: 0.55)
                tr.materials = [trunkMat]
                let tn = SCNNode(geometry: tr)
                tn.position = SCNVector3(dx, 0.27, dx * 0.5)
                grove.addChildNode(tn)

                let crown = SCNCone(topRadius: 0.02, bottomRadius: 0.36, height: 0.28)
                crown.radialSegmentCount = 6
                if isFlorida && season == .autumn {
                    crown.materials = [k == 1 ? autumnCopper : autumnGold]
                } else if season == .spring && k == 1 && idx % 2 == 0 {
                    crown.materials = [springPinkBloom]
                } else {
                    crown.materials = [palmLeaf]
                }
                let crN = SCNNode(geometry: crown)
                crN.position = SCNVector3(dx, 0.56, dx * 0.5)
                grove.addChildNode(crN)
            }
            parent.addChildNode(grove)
        }

        // Cerrado & Eastern Highland Groves (Lush green in Winter, Pink/Gold Ipê in Spring, Sage in Summer, Blazing Gold/Copper in Autumn!)
        let cerradoSpots: [(CGFloat, CGFloat)] = [
            (11.0, 32.0), (15.5, 39.5), (24.5, 32.0), (24.0, 41.0), (13.0, 42.5),
            (29.5, 25.5), (21.5, 24.5), (34.0, 18.5), (39.5, 22.0), (28.5, 48.0)
        ]
        for (idx, pt) in cerradoSpots.enumerated() {
            let grove = SCNNode()
            grove.position = SCNVector3(pt.0, 0.72, pt.1)
            for j in 0..<3 {
                let ox = CGFloat(j - 1) * 0.52
                let oz = (j % 2 == 0) ? 0.25 : -0.25
                let top = SCNSphere(radius: 0.38)
                top.segmentCount = 8
                let leafMat: SCNMaterial
                switch season {
                case .autumn:
                    leafMat = (j + idx) % 2 == 0 ? autumnGold : autumnCopper
                case .spring:
                    leafMat = j == 1 ? (idx % 2 == 0 ? springPinkBloom : autumnGold) : (j == 2 ? springVioletBloom : rainLeafBright)
                case .winter:
                    leafMat = j == 1 ? rainLeaf : rainLeafBright
                case .summer:
                    leafMat = mat(hex("#6f8242"), roughness: 0.82)
                }
                top.materials = [leafMat]
                let tn = SCNNode(geometry: top)
                tn.scale = SCNVector3(1.2, 0.68, 1.2)
                tn.position = SCNVector3(ox, 0.32, oz)
                grove.addChildNode(tn)
            }
            parent.addChildNode(grove)
        }

        // Southern Araucaria & Alpine Pine Conifer Groves (Snow-covered white frost crowns in Austral Winter / Summer!)
        let alpineSpots: [(CGFloat, CGFloat)] = [
            (13.0, 64.5), (9.0, 68.0), (15.0, 69.5), (4.5, 67.0),
            (10.5, 71.5), (23.5, 59.5), (16.5, 65.5), (7.0, 72.5)
        ]
        for (idx, pt) in alpineSpots.enumerated() {
            let grove = SCNNode()
            grove.position = SCNVector3(pt.0, 0.72, pt.1)
            for j in 0..<4 {
                let a = CGFloat(j) * 1.57
                let pine = SCNCone(topRadius: 0.02, bottomRadius: 0.28, height: 0.85)
                pine.radialSegmentCount = 6
                if season == .summer {
                    pine.materials = [j % 2 == 0 ? frostedPine : pineLeaf]
                } else if season == .spring && j == 0 && idx % 2 == 0 {
                    pine.materials = [springVioletBloom]
                } else if season == .autumn && j == 1 {
                    pine.materials = [autumnGold]
                } else {
                    pine.materials = [pineLeaf]
                }
                let pn = SCNNode(geometry: pine)
                pn.position = SCNVector3(cos(a) * 0.45, 0.41, sin(a) * 0.45)
                grove.addChildNode(pn)

                // Snow cap on southern pine trees in Summer (Austral Winter)
                if season == .summer {
                    let snowTip = SCNCone(topRadius: 0.015, bottomRadius: 0.19, height: 0.42)
                    snowTip.radialSegmentCount = 6
                    snowTip.materials = [frostedPine]
                    let stN = SCNNode(geometry: snowTip)
                    stN.position = SCNVector3(cos(a) * 0.45, 0.64, sin(a) * 0.45)
                    grove.addChildNode(stN)
                }
            }
            parent.addChildNode(grove)
        }
    }

    // MARK: - Major 3D River Systems (Seasonal Wet Flood Stage vs Dry Sandbar Stage!)
    private static func buildRivers(in root: SCNNode, season: SeasonKind) {
        let amazonBlue = mat(hex("#1b8eb0"), roughness: 0.12, metalness: 0.35, emission: hex("#0d4e63"))
        let rioNegroDark = mat(hex("#0b324a"), roughness: 0.10, metalness: 0.45, emission: hex("#072236"))
        let highlandBlue = mat(hex("#239fc2"), roughness: 0.12, metalness: 0.35, emission: hex("#11596e"))

        // Rivers swell during Southern wet season (Winter/Spring) and narrow to expose golden sandbars in dry season (Summer/Autumn)
        let wScale: CGFloat = {
            switch season {
            case .winter: return 1.24
            case .spring: return 1.16
            case .summer: return 0.90
            case .autumn: return 0.84
            }
        }()

        // Main Amazon / Solimões Trunk (Western Basin -> Manaus -> Santarém -> Marajó Delta)
        let ochreSolimoes = mat(hex("#8f784d"), roughness: 0.16, metalness: 0.28, emission: hex("#4d3f25"))
        addRiverSpline(in: root, points: [
            (-36, 4.5), (-26, 3.2), (-17.5, 2.2), (-14.5, 2.05)
        ], width: 1.15 * wScale, y: 0.565, material: ochreSolimoes)
        addRiverSpline(in: root, points: [
            (-14.5, 1.9), (-10.2, 1.65), (-5.0, 1.2), (2.5, 0.4), (9.5, -3.5), (15.5, -6.5), (20.5, -7.8)
        ], width: 1.42 * wScale, y: 0.56, material: amazonBlue)

        // Encontro das Águas: parallel black Rio Negro ribbon flowing alongside sandy Solimões past Manaus!
        addRiverSpline(in: root, points: [
            (-26, -10.5), (-21, -5.0), (-17.5, -1.2), (-14.5, 1.55), (-10.5, 1.30)
        ], width: 0.82 * wScale, y: 0.572, material: rioNegroDark)

        // Exposed golden alluvial river sandbars during Dry Amazonia (Summer & Autumn)
        if season == .summer || season == .autumn {
            let sandbarMat = mat(NSColor(calibratedRed: 0.90, green: 0.80, blue: 0.56, alpha: 1), roughness: 0.82)
            for (sx, sz, sw, sl): (CGFloat, CGFloat, CGFloat, CGFloat) in [
                (-22.0, 3.5, 0.28, 1.15), (-8.5, 1.5, 0.32, 1.25), (-1.2, 0.9, 0.30, 1.10),
                (6.2, -1.6, 0.34, 1.30), (-20.2, -4.2, 0.26, 0.95)
            ] {
                let sb = SCNBox(width: sw, height: 0.085, length: sl, chamferRadius: sw * 0.45)
                sb.materials = [sandbarMat]
                let sbN = SCNNode(geometry: sb)
                sbN.position = SCNVector3(sx, 0.58, sz)
                sbN.eulerAngles.y = 1.15
                root.addChildNode(sbN)
            }
        }

        // Anavilhanas River Archipelago sandbars & jungle river islands in the Rio Negro
        let riverIsleMat = mat(hex("#287042"), roughness: 0.80)
        for (ix, iz, iw, il): (CGFloat, CGFloat, CGFloat, CGFloat) in [
            (-19.2, -3.0, 0.30, 0.85), (-18.6, -2.2, 0.24, 0.65), (-16.2, 0.2, 0.26, 0.72), (17.2, -6.0, 0.65, 1.05)
        ] {
            let isle = SCNBox(width: iw, height: 0.09, length: il, chamferRadius: iw * 0.4)
            isle.materials = [riverIsleMat]
            let inN = SCNNode(geometry: isle)
            inN.position = SCNVector3(ix, 0.60, iz)
            inN.eulerAngles.y = 0.65
            root.addChildNode(inN)
        }

        // Lake Paranoá curving around Brasília & Alpine Glacial Tarn lakes
        let paranoa = SCNTorus(ringRadius: 1.85, pipeRadius: 0.26)
        paranoa.materials = [highlandBlue]
        let prN = SCNNode(geometry: paranoa)
        prN.position = SCNVector3(20.6, 0.76, 35.1)
        prN.scale = SCNVector3(0.85, 0.18, 1.1)
        root.addChildNode(prN)

        // Madeira, Tapajós, Xingu & Tocantins-Araguaia tributaries
        addRiverSpline(in: root, points: [(-22.3, 18.6), (-18.0, 10.0), (-12.5, 2.0)], width: 0.66 * wScale, y: 0.60, material: amazonBlue)
        addRiverSpline(in: root, points: [(-7.5, 18.0), (-5.2, 9.5), (-3.8, 1.3)], width: 0.58 * wScale, y: 0.58, material: amazonBlue)
        addRiverSpline(in: root, points: [(4.5, 18.5), (3.8, 9.2), (3.0, 0.6)], width: 0.56 * wScale, y: 0.58, material: amazonBlue)
        addRiverSpline(in: root, points: [(15.5, 26.0), (15.8, 16.0), (16.2, 6.0), (16.9, -4.8)], width: 0.72 * wScale, y: 0.62, material: amazonBlue)

        // São Francisco River (Minas Gerais Highlands -> Bahia -> Atlantic)
        addRiverSpline(in: root, points: [
            (25.0, 44.0), (27.5, 36.5), (31.5, 28.0), (35.5, 20.5), (41.0, 17.0), (47.2, 16.2)
        ], width: 0.62 * wScale, y: 0.73, material: highlandBlue)

        // Paraguay River (Pantanal Wetlands -> Southern Confluence)
        addRiverSpline(in: root, points: [
            (-5.0, 25.0), (-4.2, 34.5), (-2.8, 45.0), (1.0, 55.5), (4.7, 62.9)
        ], width: 0.68 * wScale, y: 0.66, material: amazonBlue)

        // Southern Paraná -> Rio Esmeralda Cataracts -> Uruguay South Delta
        addRiverSpline(in: root, points: [(16.0, 44.0), (12.5, 51.0), (9.5, 56.5), (4.7, 62.9), (1.5, 70.0), (0.2, 77.0)], width: 0.76 * wScale, y: 0.74, material: highlandBlue)

        // Caribbean Island Rivers (Cuba Cauto River & Hispaniola Artibonite River)
        addRiverSpline(in: root, points: [(3.5, -45.2), (-0.8, -44.2), (-4.5, -43.0)], width: 0.34, y: 0.58, material: highlandBlue)
        addRiverSpline(in: root, points: [(38.0, -41.0), (34.0, -40.2), (30.5, -39.5)], width: 0.34, y: 0.64, material: highlandBlue)
    }

    private static func addRiverSpline(in root: SCNNode, points: [(CGFloat, CGFloat)], width: CGFloat, y: CGFloat, material: SCNMaterial) {
        guard points.count >= 2 else { return }
        let bankMat = mat(NSColor(calibratedRed: 0.70, green: 0.64, blue: 0.48, alpha: 1), roughness: 0.88)
        for i in 0..<(points.count - 1) {
            let p1 = points[i]
            let p2 = points[i + 1]
            let dx = p2.0 - p1.0
            let dz = p2.1 - p1.1
            let len = hypot(dx, dz) + width * 0.4
            let yaw = atan2(dx, dz)
            let mx = (p1.0 + p2.0) / 2
            let mz = (p1.1 + p2.1) / 2

            // Subtle sandy/alluvial riverbank apron
            let bank = SCNBox(width: width + 0.24, height: 0.05, length: len + 0.14, chamferRadius: width * 0.35)
            bank.materials = [bankMat]
            let bn = SCNNode(geometry: bank)
            bn.position = SCNVector3(mx, y - 0.015, mz)
            bn.eulerAngles.y = yaw
            root.addChildNode(bn)

            // Shimmering river water channel
            let seg = SCNBox(width: width, height: 0.08, length: len, chamferRadius: width * 0.35)
            seg.materials = [material]
            let n = SCNNode(geometry: seg)
            n.position = SCNVector3(mx, y, mz)
            n.eulerAngles.y = yaw
            root.addChildNode(n)
        }
    }

    // MARK: - Populated Cities, Street Grids, Historic Quarters & Regional Airports
    private static func buildUrbanDistricts(in root: SCNNode) {
        let cities = SCNNode()
        cities.name = "urbanDistrictsGroup"

        // Populated urban districts across the Caribbean, Amazonia & Brazilia
        addUrbanDistrict(in: cities, x: -30.2, y: 0.565, z: -59.6, width: 7.4, length: 7.8, modernCount: 22, colonialCount: 14, maxH: 2.2, seed: 101) // Nova Aurelia & Havana Metropolis
        addUrbanDistrict(in: cities, x: -26.6, y: 0.425, z: -76.4, width: 3.4, length: 3.2, modernCount: 10, colonialCount: 4, maxH: 1.9, seed: 202)  // Greater Miami
        addUrbanDistrict(in: cities, x: 5.3, y: 0.565, z: -41.4, width: 2.4, length: 2.0, modernCount: 4, colonialCount: 9, maxH: 1.0, seed: 303)     // Santiago de Cuba
        addUrbanDistrict(in: cities, x: 8.6, y: 0.545, z: -33.3, width: 2.3, length: 1.9, modernCount: 5, colonialCount: 7, maxH: 1.1, seed: 404)     // Kingston
        addUrbanDistrict(in: cities, x: 41.2, y: 0.625, z: -40.5, width: 2.5, length: 2.1, modernCount: 5, colonialCount: 8, maxH: 1.1, seed: 505)    // Santo Domingo
        addUrbanDistrict(in: cities, x: -14.5, y: 0.545, z: 0.6, width: 3.2, length: 2.6, modernCount: 7, colonialCount: 10, maxH: 1.3, seed: 606)    // Manaus River City
        addUrbanDistrict(in: cities, x: 16.9, y: 0.545, z: -4.6, width: 3.0, length: 2.5, modernCount: 7, colonialCount: 9, maxH: 1.35, seed: 707)    // Belém Delta Metropolis
        addUrbanDistrict(in: cities, x: 35.2, y: 0.565, z: 2.5, width: 2.4, length: 2.0, modernCount: 7, colonialCount: 5, maxH: 1.4, seed: 808)      // Fortaleza Coast
        addUrbanDistrict(in: cities, x: 46.2, y: 0.605, z: 13.5, width: 2.4, length: 2.2, modernCount: 7, colonialCount: 6, maxH: 1.45, seed: 909)    // Recife Atlantic Hub
        addUrbanDistrict(in: cities, x: 40.6, y: 0.725, z: 29.8, width: 2.6, length: 2.4, modernCount: 7, colonialCount: 8, maxH: 1.4, seed: 1010)    // Salvador Bay City
        addUrbanDistrict(in: cities, x: 24.8, y: 0.785, z: 46.2, width: 2.8, length: 2.6, modernCount: 9, colonialCount: 5, maxH: 1.6, seed: 1111)    // Belo Horizonte
        addUrbanDistrict(in: cities, x: 18.6, y: 0.745, z: 56.9, width: 5.4, length: 4.8, modernCount: 24, colonialCount: 8, maxH: 2.4, seed: 1212)   // Greater São Paulo Megacity
        addUrbanDistrict(in: cities, x: 31.0, y: 0.685, z: 56.2, width: 4.2, length: 3.4, modernCount: 14, colonialCount: 8, maxH: 1.8, seed: 1313)   // Rio de Janeiro

        // Regional Airports at Major Flight Corridors (Manaus, Brasília, Rio/São Paulo, Hispaniola)
        addRegionalAirport(in: cities, x: -16.4, y: 0.55, z: -0.4, yaw: 0.35)  // Manaus Intl
        addRegionalAirport(in: cities, x: 17.6, y: 0.77, z: 36.4, yaw: -0.25)  // Brasília Intl
        addRegionalAirport(in: cities, x: 29.2, y: 0.69, z: 54.4, yaw: 0.48)   // Rio Galeão Intl
        addRegionalAirport(in: cities, x: 20.6, y: 0.75, z: 55.2, yaw: 0.15)   // São Paulo Guarulhos

        root.addChildNode(cities)
    }

    private static func addUrbanDistrict(
        in parent: SCNNode,
        x: CGFloat,
        y: CGFloat,
        z: CGFloat,
        width: CGFloat,
        length: CGFloat,
        modernCount: Int,
        colonialCount: Int,
        maxH: CGFloat,
        seed: UInt64
    ) {
        let district = SCNNode()
        district.position = SCNVector3(x, y, z)

        let gridTex = TextureFactory.cityStreetGrid()
        let groundMat = mat(gridTex, roughness: 0.76, emission: gridTex, wrap: true)
        groundMat.diffuse.contentsTransform = SCNMatrix4MakeScale(max(1.0, width / 2.2), max(1.0, length / 2.2), 1)
        groundMat.emission.contentsTransform = groundMat.diffuse.contentsTransform

        let apron = SCNBox(width: width, height: 0.025, length: length, chamferRadius: 0.25)
        apron.materials = [groundMat]
        let apN = SCNNode(geometry: apron)
        apN.name = "nightLit"
        apN.position = SCNVector3(0, 0.012, 0)
        district.addChildNode(apN)

        let glassA = mat(TextureFactory.skyscraperFacade(night: true, goldAccent: false), roughness: 0.16, metalness: 0.62, emission: TextureFactory.skyscraperFacade(night: true, goldAccent: false), wrap: true)
        let glassB = mat(TextureFactory.skyscraperFacade(night: true, goldAccent: true), roughness: 0.18, metalness: 0.65, emission: TextureFactory.skyscraperFacade(night: true, goldAccent: true), wrap: true)
        let colFacade = mat(TextureFactory.colonialFacade(), roughness: 0.68, emission: TextureFactory.colonialFacade(), wrap: true)
        let roofTerracotta = mat(hex("#9e432e"), roughness: 0.78)

        var rng = seed &* 6364136223846793005 &+ 1442695040888963407

        for i in 0..<(modernCount + colonialCount) {
            rng = rng &* 6364136223846793005 &+ 1442695040888963407
            let rx = (CGFloat((rng >> 16) & 0xFFFF) / 65535.0 - 0.5) * (width * 0.84)
            rng = rng &* 6364136223846793005 &+ 1442695040888963407
            let rz = (CGFloat((rng >> 16) & 0xFFFF) / 65535.0 - 0.5) * (length * 0.84)
            rng = rng &* 6364136223846793005 &+ 1442695040888963407
            let roll = CGFloat((rng >> 20) & 0xFFF) / 4095.0

            // Leave central monument breathing room near (0, 0)
            if hypot(rx, rz) < 0.75 { continue }

            if i < modernCount {
                let bw = 0.28 + roll * 0.26
                let bl = 0.26 + (1.0 - roll) * 0.24
                let distFactor = max(0.35, 1.0 - hypot(rx / width, rz / length) * 1.1)
                let bh = max(0.42, (0.45 + roll * maxH) * distFactor)
                let b = SCNBox(width: bw, height: bh, length: bl, chamferRadius: 0.02)
                b.materials = [i % 3 == 0 ? glassB : glassA]
                let bn = SCNNode(geometry: b)
                bn.name = "nightLit"
                bn.position = SCNVector3(rx, bh * 0.5 + 0.02, rz)
                district.addChildNode(bn)

                // Stepped architectural crown on taller towers
                if bh > 1.15 {
                    let cr = SCNBox(width: bw * 0.66, height: 0.18, length: bl * 0.66, chamferRadius: 0.015)
                    cr.materials = [i % 3 == 0 ? glassB : glassA]
                    let crN = SCNNode(geometry: cr)
                    crN.name = "nightLit"
                    crN.position = SCNVector3(rx, bh + 0.10, rz)
                    district.addChildNode(crN)
                }
            } else {
                // Historic colonial stucco block with terracotta pitched roof
                let bw: CGFloat = 0.34 + roll * 0.20
                let bl: CGFloat = 0.28 + (1.0 - roll) * 0.18
                let bh: CGFloat = 0.22 + roll * 0.18
                let b = SCNBox(width: bw, height: bh, length: bl, chamferRadius: 0.01)
                b.materials = [colFacade]
                let bn = SCNNode(geometry: b)
                bn.name = "nightLit"
                bn.position = SCNVector3(rx, bh * 0.5 + 0.02, rz)
                district.addChildNode(bn)

                let roof = SCNPyramid(width: bw + 0.04, height: 0.12, length: bl + 0.04)
                roof.materials = [roofTerracotta]
                let rn = SCNNode(geometry: roof)
                rn.position = SCNVector3(rx, bh + 0.02, rz)
                district.addChildNode(rn)
            }
        }

        parent.addChildNode(district)
    }

    private static func addRegionalAirport(in parent: SCNNode, x: CGFloat, y: CGFloat, z: CGFloat, yaw: CGFloat) {
        let ap = SCNNode()
        ap.position = SCNVector3(x, y, z)
        ap.eulerAngles.y = yaw

        let rwy = SCNBox(width: 2.3, height: 0.035, length: 0.44, chamferRadius: 0.008)
        rwy.materials = [mat(TextureFactory.runwayAsphalt(), roughness: 0.65)]
        let rwN = SCNNode(geometry: rwy)
        rwN.position = SCNVector3(0, 0.02, 0)
        ap.addChildNode(rwN)

        let term = SCNBox(width: 0.95, height: 0.24, length: 0.36, chamferRadius: 0.06)
        term.materials = [mat(hex("#d8ecff"), roughness: 0.2, metalness: 0.5, emission: hex("#20a4c8"))]
        let tmN = SCNNode(geometry: term)
        tmN.name = "nightLit"
        tmN.position = SCNVector3(-0.2, 0.13, -0.45)
        ap.addChildNode(tmN)

        let atc = SCNCylinder(radius: 0.05, height: 0.58)
        atc.materials = [mat(NSColor.white, roughness: 0.3)]
        let atN = SCNNode(geometry: atc)
        atN.position = SCNVector3(0.55, 0.30, -0.45)
        ap.addChildNode(atN)
        let cab = SCNCylinder(radius: 0.10, height: 0.10)
        cab.materials = [mat(hex("#20a4c8"), emission: hex("#20a4c8"))]
        let cbN = SCNNode(geometry: cab)
        cbN.name = "nightLit"
        cbN.position = SCNVector3(0.55, 0.60, -0.45)
        ap.addChildNode(cbN)

        parent.addChildNode(ap)
    }

    private static func addCableCarRig(
        in parent: SCNNode,
        from start: SCNVector3,
        to end: SCNVector3,
        cabinColor: SCNMaterial,
        pylonCount: Int = 2,
        duration: TimeInterval = 3.6
    ) {
        let steelMat = mat(NSColor(calibratedRed: 0.72, green: 0.77, blue: 0.82, alpha: 1), roughness: 0.3, metalness: 0.82)
        let dx = end.x - start.x
        let dy = end.y - start.y
        let dz = end.z - start.z
        let horiz = hypot(dx, dz)
        let len = sqrt(dx * dx + dy * dy + dz * dz)

        // Tensioned aerial steel cable
        let cable = SCNCylinder(radius: 0.014, height: len)
        cable.materials = [steelMat]
        let cbN = SCNNode(geometry: cable)
        cbN.position = SCNVector3((start.x + end.x) * 0.5, (start.y + end.y) * 0.5 + 0.14, (start.z + end.z) * 0.5)
        let midNode = SCNNode()
        midNode.position = cbN.position
        midNode.eulerAngles = SCNVector3(-atan2(dy, max(0.001, horiz)), atan2(dx, dz), 0)
        let wireBox = SCNBox(width: 0.022, height: 0.022, length: len, chamferRadius: 0.005)
        wireBox.materials = [steelMat]
        midNode.addChildNode(SCNNode(geometry: wireBox))
        parent.addChildNode(midNode)

        // Lattice support pylons along the slope
        if pylonCount > 0 {
            for i in 1...pylonCount {
                let t = CGFloat(i) / CGFloat(pylonCount + 1)
                let px = start.x + dx * t
                let py = start.y + dy * t + 0.14
                let pz = start.z + dz * t
                let towerH = max(0.35, py * 0.38)
                let pylon = SCNCone(topRadius: 0.035, bottomRadius: 0.09, height: towerH)
                pylon.radialSegmentCount = 4
                pylon.materials = [steelMat]
                let pN = SCNNode(geometry: pylon)
                pN.position = SCNVector3(px, py - towerH * 0.5, pz)
                parent.addChildNode(pN)

                let cross = SCNBox(width: 0.24, height: 0.03, length: 0.04, chamferRadius: 0.005)
                cross.materials = [steelMat]
                let crN = SCNNode(geometry: cross)
                crN.position = SCNVector3(px, py, pz)
                crN.eulerAngles.y = atan2(dx, dz)
                parent.addChildNode(crN)
            }
        }

        // Gondola cabin suspended by hanger arm from cable
        let gondola = SCNNode()
        gondola.position = start
        let hanger = SCNBox(width: 0.02, height: 0.14, length: 0.02, chamferRadius: 0.004)
        hanger.materials = [steelMat]
        let hgN = SCNNode(geometry: hanger)
        hgN.position = SCNVector3(0, 0.09, 0)
        gondola.addChildNode(hgN)

        let cab = SCNBox(width: 0.32, height: 0.22, length: 0.24, chamferRadius: 0.05)
        cab.materials = [cabinColor]
        gondola.addChildNode(SCNNode(geometry: cab))

        gondola.runAction(SCNAction.repeatForever(SCNAction.sequence([
            SCNAction.move(to: end, duration: duration),
            SCNAction.wait(duration: 0.5),
            SCNAction.move(to: start, duration: duration),
            SCNAction.wait(duration: 0.5)
        ])))
        parent.addChildNode(gondola)
    }

    // MARK: - Nova Aurelia & Havana Metropolitan Showcase
    private static func buildNovaAureliaMetropolis(in root: SCNNode) {
        let glassTex = TextureFactory.skyscraperFacade(night: true, goldAccent: false)
        let goldTex = TextureFactory.skyscraperFacade(night: true, goldAccent: true)
        let glassMat = mat(glassTex, roughness: 0.14, metalness: 0.65, emission: glassTex, wrap: true)
        let goldGlass = mat(goldTex, roughness: 0.16, metalness: 0.68, emission: goldTex, wrap: true)
        let silverMat = mat(NSColor(calibratedRed: 0.85, green: 0.90, blue: 0.95, alpha: 1), roughness: 0.2, metalness: 0.82)
        let goldMetal = mat(hex("#f5c46e"), roughness: 0.18, metalness: 0.86, emission: hex("#c28a29"))
        let stoneMat = mat(TextureFactory.limestoneAshlar(warmth: 1.0), roughness: 0.72, wrap: true)

        // Urban street grid & mid-rise skyline cluster bridging Havana (-31.3, -62.9) and Nova Aurelia (-29.9, -56.9)
        let cityBlocks: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (-30.8, -58.2, 0.55, 1.4), (-29.1, -57.9, 0.6, 1.7), (-30.4, -59.6, 0.5, 1.3),
            (-28.7, -59.1, 0.55, 1.5), (-31.6, -60.8, 0.6, 1.8), (-30.1, -61.4, 0.55, 1.6),
            (-32.0, -59.0, 0.5, 1.2), (-27.8, -57.4, 0.5, 1.3), (-29.4, -60.5, 0.6, 1.9),
            (-31.8, -63.1, 0.6, 1.6), (-30.3, -63.0, 0.55, 1.4), (-28.0, -61.2, 0.5, 1.2)
        ]
        for (i, b) in cityBlocks.enumerated() {
            let box = SCNBox(width: b.2, height: b.3, length: b.2, chamferRadius: 0.03)
            box.materials = [i % 2 == 0 ? glassMat : goldGlass]
            let n = SCNNode(geometry: box)
            n.name = "nightLit"
            n.position = SCNVector3(b.0, 0.56 + b.3 / 2, b.1)
            root.addChildNode(n)
        }

        // 1. SKY CITY (956 m Flagship Supertall at -29.9, -56.9)
        let sky = SCNNode()
        sky.position = SCNVector3(-29.9, 0.56, -56.9)
        let tiers: [(CGFloat, CGFloat)] = [(1.15, 1.3), (0.94, 1.35), (0.74, 1.3), (0.54, 1.15), (0.35, 0.95)]
        var y: CGFloat = 0
        for (idx, t) in tiers.enumerated() {
            let seg = SCNBox(width: t.0, height: t.1, length: t.0, chamferRadius: 0.06)
            seg.materials = [idx % 2 == 0 ? glassMat : silverMat]
            let sn = SCNNode(geometry: seg)
            if idx % 2 == 0 { sn.name = "nightLit" }
            sn.position = SCNVector3(0, y + t.1 / 2, 0)
            sky.addChildNode(sn)
            let ringBand = SCNBox(width: t.0 + 0.05, height: 0.06, length: t.0 + 0.05, chamferRadius: 0.02)
            ringBand.materials = [mat(hex("#20a4c8"), emission: hex("#20a4c8"))]
            let rb = SCNNode(geometry: ringBand)
            rb.position = SCNVector3(0, y + t.1, 0)
            sky.addChildNode(rb)
            y += t.1
        }
        let spire = SCNCone(topRadius: 0.015, bottomRadius: 0.12, height: 1.35)
        spire.materials = [goldMetal]
        let spN = SCNNode(geometry: spire)
        spN.position = SCNVector3(0, y + 0.67, 0)
        sky.addChildNode(spN)

        let beacon = SCNSphere(radius: 0.07)
        beacon.materials = [mat(hex("#ff5238"), emission: hex("#ff5238"))]
        let bcN = SCNNode(geometry: beacon)
        bcN.position = SCNVector3(0, y + 1.38, 0)
        bcN.runAction(SCNAction.repeatForever(SCNAction.sequence([
            SCNAction.fadeOpacity(to: 0.15, duration: 0.75),
            SCNAction.fadeOpacity(to: 1.0, duration: 0.75)
        ])))
        sky.addChildNode(bcN)

        // Musical Fountain + Water Spray
        let ftn = SCNTorus(ringRadius: 1.25, pipeRadius: 0.05)
        ftn.materials = [mat(hex("#20a4c8"), emission: hex("#20a4c8"))]
        let ftnN = SCNNode(geometry: ftn)
        ftnN.position = SCNVector3(0, 0.08, 0)
        ftnN.runAction(SCNAction.repeatForever(SCNAction.sequence([
            SCNAction.scale(to: 1.12, duration: 1.1),
            SCNAction.scale(to: 0.92, duration: 1.1)
        ])))
        sky.addChildNode(ftnN)
        let spray = SCNNode()
        spray.position = SCNVector3(0, 0.15, 0.9)
        spray.addParticleSystem(makeMist(color: hex("#8ce8ff"), rate: 22, speed: 0.9))
        sky.addChildNode(spray)
        tag(sky, sightID: "sky-city")
        root.addChildNode(sky)

        // 2. MEGA PYRAMID CITY (-26.8, -60.0)
        let pyr = SCNNode()
        pyr.position = SCNVector3(-26.8, 0.56, -60.0)
        let pyrTex = TextureFactory.pyramidSolarGlass(night: true)
        let pyrMat = mat(pyrTex, roughness: 0.18, metalness: 0.6, emission: pyrTex, wrap: true)
        let gardenMat = mat(hex("#35824e"), roughness: 0.8)
        var py: CGFloat = 0
        for w: CGFloat in [2.9, 2.3, 1.7, 1.15] {
            let step = SCNBox(width: w, height: 0.52, length: w, chamferRadius: 0.03)
            step.materials = [pyrMat]
            let sn = SCNNode(geometry: step)
            sn.name = "nightLit"
            sn.position = SCNVector3(0, py + 0.26, 0)
            pyr.addChildNode(sn)
            let g = SCNBox(width: w + 0.09, height: 0.07, length: w + 0.09, chamferRadius: 0.02)
            g.materials = [gardenMat]
            let gn = SCNNode(geometry: g)
            gn.position = SCNVector3(0, py + 0.50, 0)
            pyr.addChildNode(gn)
            py += 0.52
        }
        let apex = SCNPyramid(width: 1.0, height: 0.95, length: 1.0)
        apex.materials = [goldMetal]
        let apN = SCNNode(geometry: apex)
        apN.position = SCNVector3(0, py, 0)
        pyr.addChildNode(apN)
        tag(pyr, sightID: "mega-pyramid")
        root.addChildNode(pyr)

        // 3. INFINITY TOWER (90-degree Twisted Glass Tower at -32.2, -57.6)
        let inf = SCNNode()
        inf.position = SCNVector3(-32.2, 0.56, -57.6)
        for i in 0..<20 {
            let pl = SCNBox(width: 0.96, height: 0.16, length: 0.58, chamferRadius: 0.02)
            pl.materials = [glassMat]
            let pn = SCNNode(geometry: pl)
            pn.name = "nightLit"
            pn.position = SCNVector3(0, CGFloat(i) * 0.165 + 0.08, 0)
            pn.eulerAngles.y = (CGFloat(i) / 19.0) * (.pi / 2.0)
            inf.addChildNode(pn)
        }
        tag(inf, sightID: "infinity-tower")
        root.addChildNode(inf)

        // 4. COMMERCIAL CENTER & SKYBRIDGE OASIS (-31.1, -62.4)
        let comm = SCNNode()
        comm.position = SCNVector3(-31.1, 0.56, -62.4)
        let exch = SCNBox(width: 1.05, height: 4.2, length: 1.05, chamferRadius: 0.06)
        exch.materials = [goldGlass]
        let exN = SCNNode(geometry: exch)
        exN.name = "nightLit"
        exN.position = SCNVector3(0, 2.1, 0)
        comm.addChildNode(exN)
        for dx: CGFloat in [-1.45, 1.45] {
            let wgc = SCNBox(width: 0.68, height: 2.8, length: 0.68, chamferRadius: 0.04)
            wgc.materials = [glassMat]
            let wn = SCNNode(geometry: wgc)
            wn.name = "nightLit"
            wn.position = SCNVector3(dx, 1.4, 0.2)
            comm.addChildNode(wn)
        }
        let bridge = SCNBox(width: 3.1, height: 0.28, length: 0.55, chamferRadius: 0.05)
        bridge.materials = [mat(hex("#2a8c83"), emission: hex("#2a8c83"))]
        let brN = SCNNode(geometry: bridge)
        brN.position = SCNVector3(0, 2.25, 0.2)
        comm.addChildNode(brN)
        tag(comm, sightID: "commercial-wgc")
        root.addChildNode(comm)

        // 5. ROYAL CLOCK TOWER, DUCAL PALACE & ROYAL OPERA (-28.2, -56.1)
        let clk = SCNNode()
        clk.position = SCNVector3(-28.2, 0.56, -56.1)
        let sh = SCNBox(width: 0.58, height: 2.0, length: 0.58, chamferRadius: 0.03)
        sh.materials = [stoneMat]
        let shN = SCNNode(geometry: sh)
        shN.position = SCNVector3(0, 1.0, 0)
        clk.addChildNode(shN)
        let dial = SCNBox(width: 0.66, height: 0.38, length: 0.66, chamferRadius: 0.03)
        dial.materials = [goldMetal]
        let dlN = SCNNode(geometry: dial)
        dlN.position = SCNVector3(0, 1.72, 0)
        clk.addChildNode(dlN)
        let cup = SCNSphere(radius: 0.25)
        cup.materials = [goldMetal]
        let cpN = SCNNode(geometry: cup)
        cpN.position = SCNVector3(0, 2.18, 0)
        clk.addChildNode(cpN)
        // Opera Sails
        for sIdx in 0..<3 {
            let sail = SCNCone(topRadius: 0.02, bottomRadius: 0.44 - CGFloat(sIdx) * 0.06, height: 0.85 - CGFloat(sIdx) * 0.12)
            sail.materials = [mat(NSColor.white, roughness: 0.22, emission: hex("#2d4a66"))]
            let sn = SCNNode(geometry: sail)
            sn.position = SCNVector3(-1.0 + CGFloat(sIdx) * 0.28, 0.38, 0.2)
            sn.eulerAngles.z = -0.24
            clk.addChildNode(sn)
        }
        tag(clk, sightID: "clock-opera")
        root.addChildNode(clk)

        // 6. PALM ISLAND (-32.6, -52.4) & WORLD ISLANDS (-25.8, -51.8)
        let sandMat = mat(NSColor(calibratedRed: 0.92, green: 0.85, blue: 0.72, alpha: 1), roughness: 0.82)
        let palm = SCNNode()
        palm.position = SCNVector3(-32.6, 0.06, -52.4)
        let spine = SCNBox(width: 0.42, height: 0.16, length: 3.0, chamferRadius: 0.06)
        spine.materials = [sandMat]
        palm.addChildNode(SCNNode(geometry: spine))
        for i in 0..<5 {
            let z = CGFloat(i) * 0.48 - 0.95
            let len: CGFloat = 1.85 - abs(CGFloat(i) - 2.0) * 0.22
            for s: CGFloat in [-1, 1] {
                let f = SCNBox(width: len, height: 0.14, length: 0.22, chamferRadius: 0.05)
                f.materials = [sandMat]
                let fn = SCNNode(geometry: f)
                fn.position = SCNVector3(s * (len / 2 + 0.15), 0, z)
                fn.eulerAngles.y = s * -0.24
                palm.addChildNode(fn)
            }
        }
        let khalifa = SCNBox(width: 0.56, height: 1.15, length: 0.44, chamferRadius: 0.06)
        khalifa.materials = [goldMetal]
        let khN = SCNNode(geometry: khalifa)
        khN.position = SCNVector3(0, 0.62, 1.15)
        palm.addChildNode(khN)
        // Twin royal Atlantis wings & beachfront frond villas
        for sx: CGFloat in [-0.52, 0.52] {
            let wing = SCNBox(width: 0.36, height: 0.78, length: 0.34, chamferRadius: 0.04)
            wing.materials = [goldMetal]
            let wN = SCNNode(geometry: wing)
            wN.position = SCNVector3(sx, 0.44, 1.12)
            palm.addChildNode(wN)
        }
        let villaMat = mat(NSColor.white, roughness: 0.30, emission: hex("#6e562f"))
        for i in 0..<5 {
            let z = CGFloat(i) * 0.48 - 0.95
            for s: CGFloat in [-1, 1] {
                for vd: CGFloat in [0.55, 1.05, 1.48] {
                    let v = SCNBox(width: 0.11, height: 0.10, length: 0.10, chamferRadius: 0.015)
                    v.materials = [villaMat]
                    let vN = SCNNode(geometry: v)
                    vN.name = "nightLit"
                    vN.position = SCNVector3(s * vd, 0.11, z - vd * 0.12)
                    palm.addChildNode(vN)
                }
            }
        }
        let reef = SCNTorus(ringRadius: 2.25, pipeRadius: 0.10)
        reef.materials = [mat(hex("#2a8c83"), emission: hex("#154f4a"))]
        palm.addChildNode(SCNNode(geometry: reef))
        tag(palm, sightID: "palm-island")
        root.addChildNode(palm)

        let worlds = SCNNode()
        worlds.position = SCNVector3(-25.8, 0.06, -51.8)
        let isles: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (-1.5, -0.7, 0.85, 0.55), (-0.3, -1.0, 1.05, 0.65), (1.1, -0.7, 1.2, 0.7),
            (-1.0, 0.5, 0.7, 0.9), (0.3, 0.3, 0.95, 0.75), (1.5, 0.7, 0.8, 0.55), (-0.1, 1.3, 0.85, 0.5)
        ]
        for (ix, iz, iw, il) in isles {
            let b = SCNBox(width: iw, height: 0.16, length: il, chamferRadius: 0.10)
            b.materials = [sandMat]
            let bn = SCNNode(geometry: b)
            bn.position = SCNVector3(ix, 0.06, iz)
            worlds.addChildNode(bn)
        }
        tag(worlds, sightID: "world-islands")
        root.addChildNode(worlds)

        // 7. AZTEC STEP PYRAMID (-35.8, -60.8) & ROMAN TEMPLE + 12-GATE WALL (-33.6, -62.9)
        let aztec = SCNNode()
        aztec.position = SCNVector3(-35.8, 0.56, -60.8)
        let darkStone = mat(TextureFactory.limestoneAshlar(warmth: 0.76), roughness: 0.86, wrap: true)
        for st in 0..<5 {
            let w = 2.0 - CGFloat(st) * 0.32
            let tier = SCNBox(width: w, height: 0.24, length: w, chamferRadius: 0.02)
            tier.materials = [darkStone]
            let tn = SCNNode(geometry: tier)
            tn.position = SCNVector3(0, CGFloat(st) * 0.24 + 0.12, 0)
            aztec.addChildNode(tn)
        }
        let altar = SCNBox(width: 0.5, height: 0.34, length: 0.5, chamferRadius: 0.02)
        altar.materials = [goldMetal]
        let alN = SCNNode(geometry: altar)
        alN.position = SCNVector3(0, 1.36, 0)
        aztec.addChildNode(alN)
        // Monumental ceremonial staircase & balustrades
        for faceZ: CGFloat in [-1, 1] {
            let stair = SCNBox(width: 0.42, height: 1.35, length: 0.22, chamferRadius: 0.01)
            stair.materials = [darkStone]
            let stN = SCNNode(geometry: stair)
            stN.position = SCNVector3(0, 0.58, faceZ * 0.62)
            stN.eulerAngles.x = faceZ * -0.54
            aztec.addChildNode(stN)
        }
        tag(aztec, sightID: "aztec-pyramid")
        root.addChildNode(aztec)

        let roman = SCNNode()
        roman.position = SCNVector3(-33.6, 0.56, -62.9)
        let marble = mat(NSColor(calibratedRed: 0.96, green: 0.92, blue: 0.85, alpha: 1), roughness: 0.35)
        let rPod = SCNBox(width: 2.3, height: 0.24, length: 1.55, chamferRadius: 0.02)
        rPod.materials = [marble]
        let rpN = SCNNode(geometry: rPod)
        rpN.position = SCNVector3(0, 0.12, 0)
        roman.addChildNode(rpN)
        for ix in 0..<6 {
            for iz in [0, 3] {
                let col = SCNCylinder(radius: 0.055, height: 0.82)
                col.materials = [marble]
                let cn = SCNNode(geometry: col)
                cn.position = SCNVector3(CGFloat(ix) * 0.38 - 0.95, 0.65, CGFloat(iz) * 0.38 - 0.57)
                roman.addChildNode(cn)
            }
        }
        let rRoof = prismRoof(width: 2.25, height: 0.35, length: 1.50, material: marble)
        rRoof.position = SCNVector3(0, 1.06, 0)
        roman.addChildNode(rRoof)
        // Full 4-sided 12-Gate fortified Roman curtain wall & corner watchtowers
        for sz: CGFloat in [-1.35, 1.35] {
            let rWall = SCNBox(width: 3.6, height: 0.46, length: 0.22, chamferRadius: 0.02)
            rWall.materials = [stoneMat]
            let rwN = SCNNode(geometry: rWall)
            rwN.position = SCNVector3(0, 0.23, sz)
            roman.addChildNode(rwN)
        }
        for sx: CGFloat in [-1.75, 1.75] {
            let sWall = SCNBox(width: 0.22, height: 0.46, length: 2.7, chamferRadius: 0.02)
            sWall.materials = [stoneMat]
            let swN = SCNNode(geometry: sWall)
            swN.position = SCNVector3(sx, 0.23, 0)
            roman.addChildNode(swN)
            for sz: CGFloat in [-1.35, 1.35] {
                let tw = SCNCylinder(radius: 0.20, height: 0.72)
                tw.materials = [stoneMat]
                let twN = SCNNode(geometry: tw)
                twN.position = SCNVector3(sx, 0.36, sz)
                roman.addChildNode(twN)
            }
        }
        tag(roman, sightID: "roman-quarter")
        root.addChildNode(roman)

        // 8. NOVA AURELIA INTL AIRPORT & ORBITAL SPACEPORT (-22.2, -58.4)
        let air = SCNNode()
        air.position = SCNVector3(-22.2, 0.56, -58.4)
        let rwyMat = mat(TextureFactory.runwayAsphalt(), roughness: 0.65)
        let rwy = SCNBox(width: 4.8, height: 0.05, length: 0.78, chamferRadius: 0.01)
        rwy.materials = [rwyMat]
        let rwNode = SCNNode(geometry: rwy)
        rwNode.position = SCNVector3(0, 0.03, 0.65)
        air.addChildNode(rwNode)
        // Crosswind secondary runway & concrete apron
        let rwy2 = SCNBox(width: 3.6, height: 0.048, length: 0.62, chamferRadius: 0.01)
        rwy2.materials = [rwyMat]
        let rw2N = SCNNode(geometry: rwy2)
        rw2N.position = SCNVector3(-0.3, 0.028, 1.45)
        rw2N.eulerAngles.y = 0.22
        air.addChildNode(rw2N)

        let apronMat = mat(NSColor(calibratedRed: 0.28, green: 0.31, blue: 0.35, alpha: 1), roughness: 0.78)
        let apron = SCNBox(width: 3.2, height: 0.035, length: 1.15, chamferRadius: 0.04)
        apron.materials = [apronMat]
        let apronN = SCNNode(geometry: apron)
        apronN.position = SCNVector3(-0.4, 0.02, -0.15)
        air.addChildNode(apronN)

        let term = SCNBox(width: 2.5, height: 0.45, length: 0.78, chamferRadius: 0.14)
        term.materials = [mat(hex("#d8ecff"), roughness: 0.2, metalness: 0.5, emission: hex("#20a4c8"))]
        let tmN = SCNNode(geometry: term)
        tmN.name = "nightLit"
        tmN.position = SCNVector3(-0.4, 0.24, -0.62)
        air.addChildNode(tmN)

        // Jetbridges & parked airliners at gates
        for gx: CGFloat in [-1.25, -0.55, 0.15] {
            let jb = SCNBox(width: 0.08, height: 0.10, length: 0.42, chamferRadius: 0.01)
            jb.materials = [silverMat]
            let jbN = SCNNode(geometry: jb)
            jbN.position = SCNVector3(gx, 0.16, -0.05)
            air.addChildNode(jbN)
        }
        for px: CGFloat in [-1.25, 0.15] {
            let parked = buildAirliner()
            parked.scale = SCNVector3(0.45, 0.45, 0.45)
            parked.position = SCNVector3(px, 0.11, 0.15)
            parked.eulerAngles.y = .pi
            air.addChildNode(parked)
        }

        // ATC Control Tower with spinning radar
        let atcShaft = SCNCylinder(radius: 0.08, height: 1.15)
        atcShaft.materials = [silverMat]
        let asN = SCNNode(geometry: atcShaft)
        asN.position = SCNVector3(1.05, 0.58, -0.55)
        air.addChildNode(asN)
        let atcCab = SCNCone(topRadius: 0.19, bottomRadius: 0.11, height: 0.20)
        atcCab.materials = [mat(hex("#20a4c8"), roughness: 0.15, emission: hex("#20a4c8"))]
        let acN = SCNNode(geometry: atcCab)
        acN.name = "nightLit"
        acN.position = SCNVector3(1.05, 1.22, -0.55)
        air.addChildNode(acN)
        let radar = SCNBox(width: 0.26, height: 0.04, length: 0.05, chamferRadius: 0.01)
        radar.materials = [goldMetal]
        let rdN = SCNNode(geometry: radar)
        rdN.position = SCNVector3(1.05, 1.36, -0.55)
        rdN.runAction(SCNAction.repeatForever(SCNAction.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 2.8)))
        air.addChildNode(rdN)

        // Standing Orbital Rocket + Red Steel Launch Gantry Tower at Spaceport Pad!
        let pad = SCNCylinder(radius: 0.52, height: 0.12)
        pad.materials = [apronMat]
        let pdN = SCNNode(geometry: pad)
        pdN.position = SCNVector3(1.9, 0.06, -0.6)
        air.addChildNode(pdN)
        let gantry = SCNBox(width: 0.26, height: 2.15, length: 0.26, chamferRadius: 0.01)
        gantry.materials = [mat(hex("#c94132"), roughness: 0.4, metalness: 0.65)]
        let gtN = SCNNode(geometry: gantry)
        gtN.position = SCNVector3(2.22, 1.12, -0.6)
        air.addChildNode(gtN)
        for armY: CGFloat in [0.75, 1.35, 1.85] {
            let arm = SCNBox(width: 0.34, height: 0.05, length: 0.08, chamferRadius: 0.01)
            arm.materials = [mat(hex("#c94132"), roughness: 0.4, metalness: 0.65)]
            let arN = SCNNode(geometry: arm)
            arN.position = SCNVector3(2.02, armY, -0.6)
            air.addChildNode(arN)
        }
        let rocket = SCNCylinder(radius: 0.12, height: 1.8)
        rocket.materials = [mat(NSColor.white, roughness: 0.25, metalness: 0.4)]
        let rkN = SCNNode(geometry: rocket)
        rkN.position = SCNVector3(1.8, 0.96, -0.6)
        air.addChildNode(rkN)
        let nose = SCNCone(topRadius: 0.01, bottomRadius: 0.12, height: 0.45)
        nose.materials = [goldMetal]
        let nsN = SCNNode(geometry: nose)
        nsN.position = SCNVector3(1.8, 2.08, -0.6)
        air.addChildNode(nsN)
        tag(air, sightID: "aurelia-airport")
        root.addChildNode(air)
    }

    // MARK: - Caribbean Regional Wonders (Miami, Viñales, El Nicho, William IV, Blue Abyss, Kingston, Haiti Ski, Enriquillo)
    private static func buildCaribbeanLandmarks(in root: SCNNode, season: SeasonKind) {
        let stoneMat = mat(TextureFactory.limestoneAshlar(warmth: 1.0), roughness: 0.72, wrap: true)
        let goldMetal = mat(hex("#f5c46e"), roughness: 0.2, metalness: 0.85, emission: hex("#c28a29"))
        let glassTex = TextureFactory.skyscraperFacade(night: true, goldAccent: false)
        let glassMat = mat(glassTex, roughness: 0.15, metalness: 0.6, emission: glassTex, wrap: true)
        let snowMat = mat(NSColor.white, roughness: 0.28, emission: hex("#284669"))

        // Miami Portal & Skyline (-26.6, -76.2)
        let miami = SCNNode()
        miami.position = SCNVector3(-26.6, 0.42, -76.2)
        for (mx, mz, mh): (CGFloat, CGFloat, CGFloat) in [(-0.8, -0.4, 1.8), (0.0, -0.6, 2.3), (0.8, -0.2, 1.6)] {
            let tw = SCNBox(width: 0.55, height: mh, length: 0.55, chamferRadius: 0.04)
            tw.materials = [glassMat]
            let tn = SCNNode(geometry: tw)
            tn.name = "nightLit"
            tn.position = SCNVector3(mx, mh / 2, mz)
            miami.addChildNode(tn)
        }
        let portal = SCNTorus(ringRadius: 0.65, pipeRadius: 0.10)
        portal.materials = [mat(hex("#20a4c8"), emission: hex("#20a4c8"))]
        let ptN = SCNNode(geometry: portal)
        ptN.position = SCNVector3(0, 0.35, 1.1)
        ptN.eulerAngles.x = .pi / 2
        miami.addChildNode(ptN)
        tag(miami, sightID: "florida-maglev")
        root.addChildNode(miami)

        // Viñales Karst Mogotes (-46.0, -59.9)
        let vin = SCNNode()
        vin.position = SCNVector3(-46.0, 0.56, -59.9)
        let mogoteCol = season == .autumn ? hex("#4f6e3b") : (season == .spring ? hex("#347548") : hex("#3b6346"))
        for (dx, dz, r, h): (CGFloat, CGFloat, CGFloat, CGFloat) in [(-0.9, -0.6, 0.62, 1.9), (0.5, -0.8, 0.72, 2.3), (0.8, 0.7, 0.55, 1.7), (-0.6, 0.8, 0.58, 1.8)] {
            let m = SCNCapsule(capRadius: r, height: h)
            m.materials = [mat(mogoteCol, roughness: 0.85)]
            let mn = SCNNode(geometry: m)
            mn.position = SCNVector3(dx, h * 0.42, dz)
            vin.addChildNode(mn)
        }
        tag(vin, sightID: "vinales-mogotes")
        root.addChildNode(vin)

        // El Nicho Travertine Cascades (-14.5, -55.8) — Peak turquoise cascade volume in Spring & Winter!
        let nicho = SCNNode()
        nicho.position = SCNVector3(-14.5, 0.56, -55.8)
        let nichoForestCol = season == .autumn ? hex("#486e3d") : hex("#2f6b47")
        let poolScale: CGFloat = (season == .spring || season == .winter) ? 1.18 : 0.90
        for step in 0..<3 {
            let mtn = SCNCylinder(radius: 1.4 - CGFloat(step) * 0.35, height: 0.45)
            mtn.materials = [mat(nichoForestCol, roughness: 0.8)]
            let mn = SCNNode(geometry: mtn)
            mn.position = SCNVector3(0, CGFloat(step) * 0.42 + 0.22, 0)
            nicho.addChildNode(mn)
            let pool = SCNCylinder(radius: (0.55 - CGFloat(step) * 0.1) * poolScale, height: 0.08)
            pool.materials = [mat(hex("#20a4c8"), emission: hex("#20a4c8"))]
            let pn = SCNNode(geometry: pool)
            pn.position = SCNVector3(0.45, CGFloat(step) * 0.42 + 0.44, 0.35)
            nicho.addChildNode(pn)
        }
        if season == .spring || season == .winter {
            let nichoMist = SCNNode()
            nichoMist.position = SCNVector3(0.45, 0.5, 0.4)
            nichoMist.addParticleSystem(makeMist(color: hex("#c4f2ff"), rate: season == .spring ? 24 : 14, speed: 0.7))
            nicho.addChildNode(nichoMist)
        }
        tag(nicho, sightID: "el-nicho")
        root.addChildNode(nicho)

        // William IV's 76-Room English Castle (-0.9, -51.0)
        let castle = SCNNode()
        castle.position = SCNVector3(-0.9, 0.56, -51.0)
        let slate = mat(hex("#1c3654"), roughness: 0.4)
        let keep = SCNBox(width: 1.9, height: 1.2, length: 1.4, chamferRadius: 0.04)
        keep.materials = [stoneMat]
        let kpN = SCNNode(geometry: keep)
        kpN.position = SCNVector3(0, 0.6, 0)
        castle.addChildNode(kpN)
        for sx: CGFloat in [-0.95, 0.95] {
            for sz: CGFloat in [-0.7, 0.7] {
                let tur = SCNCylinder(radius: 0.22, height: 1.65)
                tur.materials = [stoneMat]
                let tn = SCNNode(geometry: tur)
                tn.position = SCNVector3(sx, 0.82, sz)
                castle.addChildNode(tn)
                let cone = SCNCone(topRadius: 0.015, bottomRadius: 0.28, height: 0.6)
                cone.materials = [slate]
                let cn = SCNNode(geometry: cone)
                cn.position = SCNVector3(sx, 1.95, sz)
                castle.addChildNode(cn)
            }
        }
        tag(castle, sightID: "william-castle")
        root.addChildNode(castle)

        // Blue Abyss Oceanic Sinkhole (2.0, -37.5)
        let abyss = SCNNode()
        abyss.position = SCNVector3(2.0, 0.03, -37.5)
        for (idx, r) in [(2.2, "#35c9d6"), (1.65, "#1680b3"), (1.15, "#0a3e73"), (0.72, "#020d21")].enumerated() {
            let d = SCNCylinder(radius: CGFloat(r.0), height: 0.06)
            d.materials = [mat(hex(r.1), roughness: 0.12, emission: hex(r.1))]
            let dn = SCNNode(geometry: d)
            dn.position = SCNVector3(0, CGFloat(idx) * 0.018, 0)
            abyss.addChildNode(dn)
        }
        tag(abyss, sightID: "blue-abyss")
        root.addChildNode(abyss)

        // Kingston Cruise Port (8.6, -33.0)
        let king = SCNNode()
        king.position = SCNVector3(8.6, 0.54, -33.0)
        let ship = buildCruiseShip()
        ship.position = SCNVector3(0, -0.35, 1.4)
        king.addChildNode(ship)
        tag(king, sightID: "kingston-cruise")
        root.addChildNode(king)

        // Haiti Glacier Ski Paradise (34.5, -42.5 on Hispaniola!)
        let haiti = SCNNode()
        haiti.position = SCNVector3(34.5, 0.62, -42.5)
        let snowFac: CGFloat = season == .summer ? 0.74 : (season == .winter ? 0.64 : (season == .spring ? 0.46 : 0.34))
        if season == .summer || season == .winter {
            let baseSnow = SCNCylinder(radius: 2.7, height: 0.05)
            baseSnow.materials = [snowMat]
            let bsN = SCNNode(geometry: baseSnow)
            bsN.position = SCNVector3(0, 0.03, 0.5)
            haiti.addChildNode(bsN)
        }
        for (px, pz, pr, ph): (CGFloat, CGFloat, CGFloat, CGFloat) in [(0, 0, 2.3, 4.3), (-1.6, 0.9, 1.6, 2.9), (1.5, 0.6, 1.5, 2.7)] {
            let mtn = SCNCone(topRadius: 0.12, bottomRadius: pr, height: ph)
            mtn.materials = [mat(hex("#425466"), roughness: 0.78)]
            let mn = SCNNode(geometry: mtn)
            mn.position = SCNVector3(px, ph / 2, pz)
            haiti.addChildNode(mn)
            let capR = (0.12 + (pr - 0.12) * snowFac) * 1.04
            let cap = SCNCone(topRadius: 0.135, bottomRadius: capR, height: ph * snowFac)
            cap.materials = [snowMat]
            let cn = SCNNode(geometry: cap)
            cn.position = SCNVector3(px, ph * (1.0 - snowFac * 0.5) + 0.02, pz)
            haiti.addChildNode(cn)
        }
        // Base chalet village + Tensioned 3S Gondola Cable & Lattice Pylons!
        for cx: CGFloat in [-2.1, -1.5, -1.8] {
            let ch = SCNBox(width: 0.34, height: 0.24, length: 0.28, chamferRadius: 0.02)
            ch.materials = [mat(hex("#e8d9c0"), roughness: 0.5, emission: hex("#8a6834"))]
            let chN = SCNNode(geometry: ch)
            chN.name = "nightLit"
            chN.position = SCNVector3(cx, 0.14, 2.0 + (cx + 1.8) * 0.4)
            haiti.addChildNode(chN)
        }
        addCableCarRig(
            in: haiti,
            from: SCNVector3(-1.8, 0.5, 1.8),
            to: SCNVector3(0, 3.9, 0.1),
            cabinColor: goldMetal,
            pylonCount: 2,
            duration: 3.4
        )
        tag(haiti, sightID: "haiti-glacier")
        root.addChildNode(haiti)

        // Lago Enriquillo Rift Lake (47.0, -38.8)
        let lago = SCNNode()
        lago.position = SCNVector3(47.0, 0.62, -38.8)
        let rift = SCNCylinder(radius: 1.5, height: 0.08)
        rift.materials = [mat(hex("#1ea4b8"), roughness: 0.12, emission: hex("#156d7a"))]
        let rfN = SCNNode(geometry: rift)
        rfN.scale = SCNVector3(1.4, 1.0, 0.7)
        lago.addChildNode(rfN)
        tag(lago, sightID: "lago-enriquillo")
        root.addChildNode(lago)
    }

    // MARK: - Amazonia & Brazilia Landmarks at Real Coordinates
    private static func buildSouthAmericaLandmarks(in root: SCNNode, season: SeasonKind) {
        let goldMetal = mat(hex("#f5c46e"), roughness: 0.2, metalness: 0.85, emission: hex("#c28a29"))
        let glassTex = TextureFactory.skyscraperFacade(night: true, goldAccent: true)
        let glassMat = mat(glassTex, roughness: 0.15, metalness: 0.62, emission: glassTex, wrap: true)
        let snowMat = mat(NSColor.white, roughness: 0.28, emission: hex("#2b496e"))

        // 1. MOUNT RORAIMA CLOUD MESA (-16.7, -14.2)
        let roraima = SCNNode()
        roraima.position = SCNVector3(-16.7, 0.88, -14.2)
        let mesa = SCNBox(width: 4.4, height: 3.9, length: 3.2, chamferRadius: 0.2)
        mesa.materials = [mat(NSColor(calibratedRed: 0.74, green: 0.46, blue: 0.39, alpha: 1), roughness: 0.78)]
        let mN = SCNNode(geometry: mesa)
        mN.position = SCNVector3(0, 1.95, 0)
        roraima.addChildNode(mN)
        let mTop = SCNBox(width: 4.1, height: 0.18, length: 2.9, chamferRadius: 0.12)
        mTop.materials = [mat(hex("#357a4b"), roughness: 0.82)]
        let mtN = SCNNode(geometry: mTop)
        mtN.position = SCNVector3(0, 3.92, 0)
        roraima.addChildNode(mtN)
        let fall = SCNBox(width: 0.26, height: 3.8, length: 0.08, chamferRadius: 0.04)
        fall.materials = [mat(NSColor.white, emission: hex("#b8d7f2"), transparency: 0.86)]
        let flN = SCNNode(geometry: fall)
        flN.position = SCNVector3(0.5, 1.9, 1.62)
        roraima.addChildNode(flN)
        // Rotating Cloud Puffs
        let clouds = SCNNode()
        clouds.position = SCNVector3(0, 3.2, 0)
        for i in 0..<8 {
            let a = CGFloat(i) * (.pi / 4.0)
            let puff = SCNSphere(radius: 0.56)
            puff.materials = [mat(NSColor.white, roughness: 0.9, transparency: 0.50)]
            let pn = SCNNode(geometry: puff)
            pn.scale = SCNVector3(1.3, 0.5, 1.0)
            pn.position = SCNVector3(cos(a) * 2.7, 0, sin(a) * 2.2)
            clouds.addChildNode(pn)
        }
        clouds.runAction(SCNAction.repeatForever(SCNAction.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 28)))
        roraima.addChildNode(clouds)
        tag(roraima, sightID: "mount-roraima")
        root.addChildNode(roraima)

        // 2. MANAUS OPERA DOME & ENCONTRO WATERS (-14.5, 1.7)
        let manaus = SCNNode()
        manaus.position = SCNVector3(-14.5, 0.54, 1.7)
        let teatroBase = SCNBox(width: 1.5, height: 0.65, length: 1.2, chamferRadius: 0.06)
        teatroBase.materials = [mat(hex("#d97e6a"), roughness: 0.6)]
        let tbN = SCNNode(geometry: teatroBase)
        tbN.position = SCNVector3(0, 0.32, -1.1)
        manaus.addChildNode(tbN)
        let teatroDome = SCNSphere(radius: 0.52)
        teatroDome.materials = [goldMetal]
        let tdN = SCNNode(geometry: teatroDome)
        tdN.position = SCNVector3(0, 0.72, -1.1)
        manaus.addChildNode(tdN)
        tag(manaus, sightID: "manaus-encontro")
        root.addChildNode(manaus)

        // 3. BELÉM BIO-VAULT DOMES & DELTA PORT (16.9, -4.8)
        let belem = SCNNode()
        belem.position = SCNVector3(16.9, 0.54, -4.8)
        for dx: CGFloat in [-0.7, 0.7] {
            let dome = SCNSphere(radius: 0.62)
            dome.materials = [mat(hex("#88d49e"), roughness: 0.2, metalness: 0.4, emission: hex("#2a8c83"), transparency: 0.85)]
            let dn = SCNNode(geometry: dome)
            dn.position = SCNVector3(dx, 0.2, 0)
            belem.addChildNode(dn)
        }
        tag(belem, sightID: "belem-delta")
        root.addChildNode(belem)

        // 4. LENÇÓIS QUARTZ DUNE LAGOONS (28.5, -1.5) — Brimming turquoise pools in Summer/Autumn, dry quartz ridges in Winter!
        let dunes = SCNNode()
        dunes.position = SCNVector3(28.5, 0.52, -1.5)
        let whiteSand = mat(NSColor(calibratedRed: 0.96, green: 0.94, blue: 0.89, alpha: 1), roughness: 0.82)
        for (dx, dz) in [(-1.3, -0.7), (0.4, 0.7), (1.5, -0.5), (-0.8, 0.9), (0.2, -0.8)] {
            let r = SCNSphere(radius: 1.08)
            r.materials = [whiteSand]
            let rn = SCNNode(geometry: r)
            rn.scale = SCNVector3(1.25, 0.36, 0.76)
            rn.position = SCNVector3(dx, 0.16, dz)
            dunes.addChildNode(rn)
        }
        let lencoisPoolRadius: CGFloat = (season == .autumn || season == .summer) ? 0.68 : (season == .spring ? 0.48 : 0.24)
        let lencoisPools: [(CGFloat, CGFloat)] = (season == .autumn || season == .summer)
            ? [(-0.35, -0.2), (0.95, 0.35), (-1.35, 0.35), (0.45, -0.45), (-0.2, 0.75)]
            : [(-0.35, -0.2), (0.95, 0.35)]
        for (lx, lz) in lencoisPools {
            let p = SCNCylinder(radius: lencoisPoolRadius, height: 0.075)
            p.materials = [mat(hex("#22d6eb"), roughness: 0.08, emission: hex("#189db0"))]
            let pn = SCNNode(geometry: p)
            pn.position = SCNVector3(lx, 0.185, lz)
            dunes.addChildNode(pn)
        }
        tag(dunes, sightID: "lencois-dunes")
        root.addChildNode(dunes)

        // 5. PANTANAL IMPERIAL WETLAND (-4.2, 34.5) — Seasonal Flooded Inland Sea (Winter/Spring) vs Dry Wildlife Oases (Autumn/Summer)
        let pant = SCNNode()
        pant.position = SCNVector3(-4.2, 0.64, 34.5)
        let pantScale: CGFloat = season == .winter ? 1.45 : (season == .spring ? 1.25 : (season == .summer ? 0.92 : 0.72))
        let pantCol = (season == .winter || season == .spring) ? hex("#1fa4b5") : hex("#2a8c83")
        for (px, pz, pr): (CGFloat, CGFloat, CGFloat) in [(0, 0, 1.8), (1.7, 0.9, 1.1), (-1.5, -0.8, 1.2), (0.9, -1.3, 0.95)] {
            let lag = SCNCylinder(radius: pr * pantScale, height: 0.07)
            lag.materials = [mat(pantCol, roughness: 0.10, emission: hex("#165961"))]
            let ln = SCNNode(geometry: lag)
            ln.position = SCNVector3(px, 0.05, pz)
            pant.addChildNode(ln)
        }
        tag(pant, sightID: "pantanal")
        root.addChildNode(pant)

        // 6. CHAPADA DIAMANTINA CRYSTAL GROTTO (37.5, 29.5)
        let chap = SCNNode()
        chap.position = SCNVector3(37.5, 0.72, 29.5)
        let cMesa = SCNBox(width: 2.8, height: 1.7, length: 2.0, chamferRadius: 0.15)
        cMesa.materials = [mat(hex("#8c6244"), roughness: 0.8)]
        let cmN = SCNNode(geometry: cMesa)
        cmN.position = SCNVector3(0, 0.85, 0)
        chap.addChildNode(cmN)
        let grotto = SCNCylinder(radius: 0.72, height: 0.12)
        grotto.materials = [mat(hex("#1878ff"), roughness: 0.1, emission: hex("#1878ff"))]
        let grN = SCNNode(geometry: grotto)
        grN.position = SCNVector3(0, 0.12, 1.35)
        chap.addChildNode(grN)
        tag(chap, sightID: "chapada-grotto")
        root.addChildNode(chap)

        // 7. BRASÍLIA MODERNIST CIVIC AXIS (19.9, 35.1) — Plano Piloto Wings, Cathedral, Twin Towers & JK Bridge!
        let bsb = SCNNode()
        bsb.position = SCNVector3(19.9, 0.76, 35.1)
        let whiteMod = mat(NSColor.white, roughness: 0.30)
        // Monumental green esplanade & Congress deck
        let esplanade = SCNBox(width: 4.8, height: 0.05, length: 1.3, chamferRadius: 0.04)
        esplanade.materials = [mat(hex("#2c7a48"), roughness: 0.8)]
        let esN = SCNNode(geometry: esplanade)
        esN.position = SCNVector3(-0.6, 0.03, 0)
        bsb.addChildNode(esN)

        let deck = SCNBox(width: 2.8, height: 0.18, length: 1.4, chamferRadius: 0.04)
        deck.materials = [whiteMod]
        let dkN = SCNNode(geometry: deck)
        dkN.position = SCNVector3(0.4, 0.1, 0)
        bsb.addChildNode(dkN)
        for dx: CGFloat in [0.16, 0.64] {
            let tw = SCNBox(width: 0.34, height: 2.4, length: 0.52, chamferRadius: 0.03)
            tw.materials = [glassMat]
            let tn = SCNNode(geometry: tw)
            tn.name = "nightLit"
            tn.position = SCNVector3(dx, 1.25, 0)
            bsb.addChildNode(tn)
        }
        let sDome = SCNSphere(radius: 0.46)
        sDome.materials = [whiteMod]
        let sdN = SCNNode(geometry: sDome)
        sdN.scale = SCNVector3(1, 0.5, 1)
        sdN.position = SCNVector3(-0.45, 0.2, 0)
        bsb.addChildNode(sdN)
        let bowl = SCNCylinder(radius: 0.48, height: 0.24)
        bowl.materials = [goldMetal]
        let bwN = SCNNode(geometry: bowl)
        bwN.position = SCNVector3(1.25, 0.3, 0)
        bsb.addChildNode(bwN)

        // Ministry slabs lining the Monumental Axis + Cathedral of Brasília hyperboloid crown
        for mx in stride(from: -2.2, through: -0.9, by: 0.45) {
            for sz: CGFloat in [-0.52, 0.52] {
                let minBox = SCNBox(width: 0.30, height: 0.36, length: 0.18, chamferRadius: 0.01)
                minBox.materials = [glassMat]
                let mn = SCNNode(geometry: minBox)
                mn.name = "nightLit"
                mn.position = SCNVector3(mx, 0.20, sz)
                bsb.addChildNode(mn)
            }
        }
        let cathGlass = SCNCone(topRadius: 0.06, bottomRadius: 0.38, height: 0.48)
        cathGlass.materials = [mat(hex("#28b8d9"), roughness: 0.15, emission: hex("#1a7d99"), transparency: 0.82)]
        let cgN = SCNNode(geometry: cathGlass)
        cgN.name = "nightLit"
        cgN.position = SCNVector3(-0.85, 0.24, 0.82)
        bsb.addChildNode(cgN)

        // Plano Piloto swept airplane wings (Asa Norte & Asa Sul superblocks)
        for side: CGFloat in [-1, 1] {
            for step in 1...4 {
                let sb = SCNBox(width: 0.65, height: 0.26, length: 0.26, chamferRadius: 0.02)
                sb.materials = [mat(NSColor.white, roughness: 0.35, emission: hex("#6e5b38"))]
                let sbN = SCNNode(geometry: sb)
                sbN.name = "nightLit"
                let f = CGFloat(step)
                sbN.position = SCNVector3(-1.4 + f * 0.14, 0.14, side * (0.75 + f * 0.52))
                sbN.eulerAngles.y = side * -0.22
                bsb.addChildNode(sbN)
            }
        }

        // JK Triple-Arch Bridge spanning Lake Paranoá
        for aIdx in 0..<3 {
            let arch = SCNTorus(ringRadius: 0.38, pipeRadius: 0.028)
            arch.materials = [whiteMod]
            let arN = SCNNode(geometry: arch)
            arN.eulerAngles.z = .pi / 2
            arN.position = SCNVector3(2.15, 0.12, -0.45 + CGFloat(aIdx) * 0.45)
            bsb.addChildNode(arN)
        }
        tag(bsb, sightID: "brasilia-cerrado")
        root.addChildNode(bsb)

        // 8. RIO DE JANEIRO, CORCOVADO CHRIST, SUGARLOAF CABLEWAY, COPACABANA & RIO DISNEYLAND (31.1, 56.4)
        let rio = SCNNode()
        rio.position = SCNVector3(31.1, 0.68, 56.4)
        // Sugarloaf + Morro da Urca + Live Aerial Cable Car!
        let sugar = SCNCapsule(capRadius: 0.68, height: 2.35)
        sugar.materials = [mat(hex("#4a5763"), roughness: 0.78)]
        let sgN = SCNNode(geometry: sugar)
        sgN.position = SCNVector3(1.65, 0.92, 0.85)
        rio.addChildNode(sgN)
        let urca = SCNCapsule(capRadius: 0.46, height: 1.35)
        urca.materials = [mat(hex("#3d5947"), roughness: 0.80)]
        let urN = SCNNode(geometry: urca)
        urN.position = SCNVector3(0.65, 0.52, 1.05)
        rio.addChildNode(urN)
        addCableCarRig(
            in: rio,
            from: SCNVector3(0.65, 1.15, 1.05),
            to: SCNVector3(1.65, 2.02, 0.85),
            cabinColor: goldMetal,
            pylonCount: 0,
            duration: 2.8
        )

        // Corcovado Peak + Iconic Christ the Redeemer Statue with Outstretched Arms
        let corco = SCNCone(topRadius: 0.18, bottomRadius: 0.95, height: 2.55)
        corco.radialSegmentCount = 8
        corco.materials = [mat(hex("#28593a"), roughness: 0.82)]
        let ccN = SCNNode(geometry: corco)
        ccN.position = SCNVector3(-0.35, 1.27, 0.75)
        rio.addChildNode(ccN)
        let soapstone = mat(NSColor(calibratedRed: 0.94, green: 0.95, blue: 0.96, alpha: 1), roughness: 0.35, emission: hex("#4d5a66"))
        let statueTorso = SCNBox(width: 0.14, height: 0.56, length: 0.12, chamferRadius: 0.03)
        statueTorso.materials = [soapstone]
        let stN = SCNNode(geometry: statueTorso)
        stN.name = "nightLit"
        stN.position = SCNVector3(-0.35, 2.82, 0.75)
        rio.addChildNode(stN)
        let statueArms = SCNBox(width: 0.54, height: 0.08, length: 0.09, chamferRadius: 0.02)
        statueArms.materials = [soapstone]
        let saN = SCNNode(geometry: statueArms)
        saN.name = "nightLit"
        saN.position = SCNVector3(-0.35, 2.96, 0.75)
        rio.addChildNode(saN)

        // Copacabana Golden Beach Crescent & Maracanã Stadium Bowl
        let copaBeach = SCNBox(width: 2.4, height: 0.04, length: 0.38, chamferRadius: 0.14)
        copaBeach.materials = [mat(NSColor(calibratedRed: 0.96, green: 0.90, blue: 0.74, alpha: 1), roughness: 0.8)]
        let cbN = SCNNode(geometry: copaBeach)
        cbN.position = SCNVector3(0.5, 0.02, 1.82)
        rio.addChildNode(cbN)

        let stadium = SCNTorus(ringRadius: 0.52, pipeRadius: 0.14)
        stadium.materials = [whiteMod]
        let stdN = SCNNode(geometry: stadium)
        stdN.scale = SCNVector3(1.15, 0.85, 0.95)
        stdN.position = SCNVector3(-1.85, 0.12, 0.45)
        rio.addChildNode(stdN)
        let pitch = SCNCylinder(radius: 0.42, height: 0.05)
        pitch.materials = [mat(hex("#28a84e"), emission: hex("#1a6e33"))]
        let ptN = SCNNode(geometry: pitch)
        ptN.name = "nightLit"
        ptN.position = SCNVector3(-1.85, 0.05, 0.45)
        rio.addChildNode(ptN)

        // Rio Disneyland Multi-Spire Fairy-Tale Castle & Rotating Ferris Wheel
        let dKeep = SCNBox(width: 0.85, height: 0.75, length: 0.75, chamferRadius: 0.04)
        dKeep.materials = [mat(NSColor.white, roughness: 0.3, emission: hex("#4e3e66"))]
        let dkC = SCNNode(geometry: dKeep)
        dkC.name = "nightLit"
        dkC.position = SCNVector3(-1.2, 0.38, -0.85)
        rio.addChildNode(dkC)
        let dCastle = SCNCone(topRadius: 0.02, bottomRadius: 0.42, height: 1.85)
        dCastle.materials = [goldMetal]
        let dcN = SCNNode(geometry: dCastle)
        dcN.position = SCNVector3(-1.2, 1.25, -0.85)
        rio.addChildNode(dcN)
        for sx: CGFloat in [-1.62, -0.78] {
            let spTur = SCNCone(topRadius: 0.015, bottomRadius: 0.18, height: 1.15)
            spTur.materials = [mat(hex("#20a4c8"), roughness: 0.25, metalness: 0.5)]
            let spT = SCNNode(geometry: spTur)
            spT.position = SCNVector3(sx, 0.85, -0.85)
            rio.addChildNode(spT)
        }
        let wheel = SCNTorus(ringRadius: 0.85, pipeRadius: 0.06)
        wheel.materials = [mat(hex("#20a4c8"), emission: hex("#20a4c8"))]
        let whN = SCNNode(geometry: wheel)
        whN.position = SCNVector3(-0.05, 1.05, -1.15)
        whN.eulerAngles.x = .pi / 2
        whN.runAction(SCNAction.repeatForever(SCNAction.rotateBy(x: 0, y: 0, z: .pi * 2, duration: 10)))
        rio.addChildNode(whN)
        tag(rio, sightID: "rio-disneyland")
        root.addChildNode(rio)

        // 9. SÃO PAULO MEGACITY SKYLINE (18.6, 56.9)
        let sp = SCNNode()
        sp.position = SCNVector3(18.6, 0.74, 56.9)
        let spTowers: [(CGFloat, CGFloat, CGFloat)] = [
            (-1.2, -0.7, 2.4), (-0.35, -0.85, 3.3), (0.65, -0.55, 2.8),
            (-0.85, 0.45, 2.7), (0.1, 0.2, 3.85), (1.05, 0.55, 2.3), (0.35, 1.15, 2.0),
            (-1.55, 0.15, 1.9), (1.45, -0.2, 2.1), (-0.2, 1.35, 2.2)
        ]
        for (tIdx, t) in spTowers.enumerated() {
            let b = SCNBox(width: 0.58, height: t.2, length: 0.58, chamferRadius: 0.04)
            b.materials = [glassMat]
            let bn = SCNNode(geometry: b)
            bn.name = "nightLit"
            bn.position = SCNVector3(t.0, t.2 / 2, t.1)
            sp.addChildNode(bn)
            if tIdx == 4 || tIdx == 1 {
                let pad = SCNCylinder(radius: 0.22, height: 0.03)
                pad.materials = [mat(hex("#20a4c8"), emission: hex("#20a4c8"))]
                let pN = SCNNode(geometry: pad)
                pN.position = SCNVector3(t.0, t.2 + 0.02, t.1)
                sp.addChildNode(pN)
            }
        }
        tag(sp, sightID: "sao-paulo")
        root.addChildNode(sp)

        // 10. RIO ESMERALDA GRAND CATARACTS (4.7, 62.9) — Horseshoe Basalt Gorge, 7 Curtains & Skywalk!
        let falls = SCNNode()
        falls.position = SCNVector3(4.7, 0.72, 62.9)
        let basalt = mat(hex("#282e36"), roughness: 0.78)
        let cliff = SCNBox(width: 3.6, height: 2.0, length: 1.5, chamferRadius: 0.14)
        cliff.materials = [basalt]
        let clN = SCNNode(geometry: cliff)
        clN.position = SCNVector3(0, 1.0, -0.8)
        falls.addChildNode(clN)
        for side: CGFloat in [-1, 1] {
            let wingCliff = SCNBox(width: 0.85, height: 1.85, length: 1.6, chamferRadius: 0.12)
            wingCliff.materials = [basalt]
            let wcN = SCNNode(geometry: wingCliff)
            wcN.position = SCNVector3(side * 1.65, 0.92, 0.15)
            falls.addChildNode(wcN)
        }
        let upperPool = SCNBox(width: 3.2, height: 0.06, length: 1.2, chamferRadius: 0.08)
        upperPool.materials = [mat(hex("#1c9ab8"), roughness: 0.12, emission: hex("#0e5466"))]
        let upN = SCNNode(geometry: upperPool)
        upN.position = SCNVector3(0, 2.01, -0.82)
        falls.addChildNode(upN)
        let fallWidth: CGFloat = (season == .spring || season == .winter) ? 0.44 : 0.30
        for fx: CGFloat in [-1.15, -0.65, -0.15, 0.35, 0.85, 1.20] {
            let st = SCNBox(width: fallWidth, height: 2.04, length: 0.12, chamferRadius: 0.04)
            st.materials = [mat(hex("#d8f4ff"), emission: hex("#6ba4d9"), transparency: 0.88)]
            let sn = SCNNode(geometry: st)
            sn.position = SCNVector3(fx, 1.01, -0.02)
            falls.addChildNode(sn)
        }
        // Cantilevered panoramic Devil's Throat skywalk
        let walk = SCNBox(width: 0.18, height: 0.05, length: 1.25, chamferRadius: 0.02)
        walk.materials = [goldMetal]
        let wkN = SCNNode(geometry: walk)
        wkN.position = SCNVector3(0.95, 1.25, 0.58)
        wkN.eulerAngles.y = -0.35
        falls.addChildNode(wkN)
        let mist = SCNNode()
        mist.position = SCNVector3(0, 0.2, 0.4)
        let mistRate: CGFloat = season == .spring ? 42 : (season == .winter ? 32 : 18)
        mist.addParticleSystem(makeMist(color: hex("#d6f5ff"), rate: mistRate, speed: season == .spring ? 1.05 : 0.8))
        falls.addChildNode(mist)
        tag(falls, sightID: "esmeralda-falls")
        root.addChildNode(falls)

        // 11. HIGH ANDES / VAL D'AURELIA SKI PARADISE (8.5, 75.5)
        let andes = SCNNode()
        andes.position = SCNVector3(8.5, 0.68, 75.5)
        let snowFac: CGFloat = season == .summer ? 0.78 : (season == .spring ? 0.52 : 0.38)
        if season == .summer {
            // Deep winter snow blanket across the alpine valley floor
            let valleySnow = SCNCylinder(radius: 3.6, height: 0.06)
            valleySnow.materials = [snowMat]
            let vsN = SCNNode(geometry: valleySnow)
            vsN.position = SCNVector3(0, 0.03, 0.8)
            andes.addChildNode(vsN)
        }
        for (px, pz, pr, ph): (CGFloat, CGFloat, CGFloat, CGFloat) in [(0, 0, 2.9, 5.2), (-2.2, 0.8, 2.1, 3.7), (2.0, 0.9, 2.0, 3.5)] {
            let mtn = SCNCone(topRadius: 0.14, bottomRadius: pr, height: ph)
            mtn.materials = [mat(hex("#3e4c5e"), roughness: 0.78)]
            let mn = SCNNode(geometry: mtn)
            mn.position = SCNVector3(px, ph / 2, pz)
            andes.addChildNode(mn)
            let capR = (0.14 + (pr - 0.14) * snowFac) * 1.04
            let cap = SCNCone(topRadius: 0.155, bottomRadius: capR, height: ph * snowFac)
            cap.materials = [snowMat]
            let cn = SCNNode(geometry: cap)
            cn.position = SCNVector3(px, ph * (1.0 - snowFac * 0.5) + 0.02, pz)
            andes.addChildNode(cn)
        }
        let palace = SCNBox(width: 1.2, height: 0.65, length: 0.8, chamferRadius: 0.05)
        palace.materials = [goldMetal]
        let plN = SCNNode(geometry: palace)
        plN.position = SCNVector3(-1.3, 0.35, 2.3)
        andes.addChildNode(plN)
        // Steaming geothermal alpine lagoon + Summit Observatory Dome + Tensioned 3S Cableway!
        let lagoon = SCNCylinder(radius: 0.58, height: 0.06)
        lagoon.materials = [mat(hex("#30d5e8"), roughness: 0.1, emission: hex("#1a8fa3"))]
        let lgN = SCNNode(geometry: lagoon)
        lgN.position = SCNVector3(0.55, 0.06, 2.45)
        andes.addChildNode(lgN)
        let obs = SCNSphere(radius: 0.28)
        obs.materials = [mat(NSColor.white, roughness: 0.2, metalness: 0.7)]
        let obN = SCNNode(geometry: obs)
        obN.position = SCNVector3(0, 5.18, 0)
        andes.addChildNode(obN)
        addCableCarRig(
            in: andes,
            from: SCNVector3(-1.3, 0.8, 2.1),
            to: SCNVector3(0, 4.5, 0),
            cabinColor: goldMetal,
            pylonCount: 2,
            duration: 3.6
        )
        tag(andes, sightID: "andes-val-daurelia")
        root.addChildNode(andes)
    }

    // MARK: - Realistic Inter-City Road & Bridge Network
    private static func buildRoadNetworks(in root: SCNNode) {
        let roads = SCNNode()
        roads.name = "roadNetworkGroup"

        // 1. Waikiki / Cuba Trans-Island Expressway (Viñales -> Nova Aurelia -> El Nicho -> William IV -> Santiago)
        addRoadCorridor(
            in: roads,
            points: [
                (-46.0, 0.59, -59.9),
                (-35.8, 0.59, -60.8),
                (-33.6, 0.59, -62.9),
                (-31.1, 0.59, -62.4),
                (-26.8, 0.59, -60.0),
                (-22.2, 0.59, -58.4),
                (-14.5, 0.59, -55.8),
                (-0.9, 0.59, -51.0),
                (5.3, 0.59, -41.4)
            ],
            width: 0.44
        )

        // 2. Nova Aurelia Metropolitan Boulevards & Waterfront Arterials
        addRoadCorridor(
            in: roads,
            points: [
                (-35.8, 0.59, -60.8),
                (-32.2, 0.59, -57.6),
                (-29.9, 0.59, -56.9),
                (-28.2, 0.59, -56.1),
                (-26.8, 0.59, -60.0)
            ],
            width: 0.36
        )
        addRoadCorridor(
            in: roads,
            points: [
                (-31.1, 0.59, -62.4),
                (-29.9, 0.59, -56.9),
                (-22.2, 0.59, -58.4)
            ],
            width: 0.34
        )

        // 3. Over-Water Bridges & Causeways to Palm Island and World Islands
        addBridgeRoad(
            in: roads,
            from: (-32.2, 0.59, -57.6),
            to: (-32.6, 0.24, -52.4),
            width: 0.34
        )
        addBridgeRoad(
            in: roads,
            from: (-28.2, 0.59, -56.1),
            to: (-25.8, 0.24, -51.8),
            width: 0.34
        )

        // 4. Hispaniola Alpine & Coastal Highway (Haiti Glacier <-> Lago Enriquillo)
        addRoadCorridor(
            in: roads,
            points: [
                (34.5, 0.65, -42.5),
                (41.0, 0.65, -40.8),
                (47.0, 0.65, -38.8)
            ],
            width: 0.40
        )

        // 5. South America Continental Highway System (Amazonia & Brazilia)
        // Northern & Atlantic Coastal Highway: Belém -> Lençóis -> Fortaleza -> Recife -> Salvador -> Chapada -> Rio
        addRoadCorridor(
            in: roads,
            points: [
                (16.9, 0.58, -4.8),
                (28.5, 0.56, -1.5),
                (35.2, 0.59, 2.5),
                (46.2, 0.63, 13.5),
                (40.6, 0.75, 29.8),
                (37.5, 0.75, 29.5),
                (35.0, 0.72, 43.0),
                (31.1, 0.71, 56.4)
            ],
            width: 0.46
        )

        // Highland Connector: Brasília -> Belo Horizonte -> Rio & São Paulo
        addRoadCorridor(
            in: roads,
            points: [
                (19.9, 0.79, 35.1),
                (24.8, 0.81, 46.2),
                (31.1, 0.71, 56.4)
            ],
            width: 0.42
        )
        addRoadCorridor(
            in: roads,
            points: [
                (24.8, 0.81, 46.2),
                (18.6, 0.77, 56.9)
            ],
            width: 0.40
        )

        // Trans-Amazonia & Highland Spine: Mount Roraima -> Manaus -> Pantanal -> Brasília
        addRoadCorridor(
            in: roads,
            points: [
                (-16.7, 0.91, -14.2),
                (-15.5, 0.64, -6.0),
                (-14.5, 0.58, 1.7),
                (-11.0, 0.60, 17.5),
                (-4.2, 0.68, 34.5),
                (8.0, 0.73, 35.0),
                (19.9, 0.79, 35.1)
            ],
            width: 0.44
        )

        // Belém -> Brasília -> Chapada East-West Corridor
        addRoadCorridor(
            in: roads,
            points: [
                (16.9, 0.58, -4.8),
                (18.5, 0.66, 15.0),
                (19.9, 0.79, 35.1),
                (37.5, 0.75, 29.5)
            ],
            width: 0.42
        )

        // Southern Megacity Expressway: Brasília -> São Paulo -> Rio de Janeiro
        addRoadCorridor(
            in: roads,
            points: [
                (19.9, 0.79, 35.1),
                (19.2, 0.78, 46.0),
                (18.6, 0.77, 56.9),
                (24.8, 0.74, 56.7),
                (31.1, 0.71, 56.4)
            ],
            width: 0.48
        )

        // Southern Cataracts & Alpine Highway: São Paulo -> Rio Esmeralda -> Andes Val d'Aurelia
        addRoadCorridor(
            in: roads,
            points: [
                (18.6, 0.77, 56.9),
                (11.5, 0.76, 60.2),
                (4.7, 0.76, 62.9),
                (6.8, 0.74, 69.5),
                (8.5, 0.72, 75.5)
            ],
            width: 0.44
        )

        // Pantanal -> Rio Esmeralda Scenic Highway
        addRoadCorridor(
            in: roads,
            points: [
                (-4.2, 0.68, 34.5),
                (0.5, 0.70, 49.0),
                (4.7, 0.76, 62.9)
            ],
            width: 0.40
        )

        root.addChildNode(roads)
    }

    private static func addRoadCorridor(
        in parent: SCNNode,
        points: [(CGFloat, CGFloat, CGFloat)],
        width: CGFloat
    ) {
        guard points.count >= 2 else { return }
        let roadTex = TextureFactory.highwayAsphalt()
        let curbMat = mat(NSColor(calibratedRed: 0.34, green: 0.36, blue: 0.39, alpha: 1), roughness: 0.85)
        let junctionMat = mat(NSColor(calibratedRed: 0.17, green: 0.18, blue: 0.20, alpha: 1), roughness: 0.75)

        for i in 0..<(points.count - 1) {
            let a = points[i]
            let b = points[i + 1]
            let dx = b.0 - a.0
            let dy = b.1 - a.1
            let dz = b.2 - a.2
            let horiz = hypot(dx, dz)
            let len = sqrt(dx * dx + dy * dy + dz * dz)
            guard len > 0.05 else { continue }

            let topMat = mat(roadTex, roughness: 0.72, metalness: 0.04, wrap: true)
            topMat.diffuse.contentsTransform = SCNMatrix4MakeScale(1, max(1.0, len / 1.8), 1)

            let seg = SCNBox(width: width, height: 0.055, length: len, chamferRadius: 0.01)
            seg.materials = [curbMat, curbMat, curbMat, curbMat, topMat, curbMat]
            let node = SCNNode(geometry: seg)
            node.position = SCNVector3((a.0 + b.0) * 0.5, (a.1 + b.1) * 0.5, (a.2 + b.2) * 0.5)
            node.eulerAngles = SCNVector3(-atan2(dy, max(0.001, horiz)), atan2(dx, dz), 0)
            parent.addChildNode(node)
        }

        // Smooth asphalt discs at junctions so bends have zero gaps
        for pt in points {
            let cap = SCNCylinder(radius: width * 0.52, height: 0.056)
            cap.materials = [junctionMat]
            let cn = SCNNode(geometry: cap)
            cn.position = SCNVector3(pt.0, pt.1, pt.2)
            parent.addChildNode(cn)
        }
    }

    private static func addBridgeRoad(
        in parent: SCNNode,
        from a: (CGFloat, CGFloat, CGFloat),
        to b: (CGFloat, CGFloat, CGFloat),
        width: CGFloat
    ) {
        let midY = max(a.1, b.1) + 0.16
        let mid = ((a.0 + b.0) * 0.5, midY, (a.2 + b.2) * 0.5)
        addRoadCorridor(in: parent, points: [a, mid, b], width: width)

        let pierMat = mat(NSColor(calibratedRed: 0.76, green: 0.79, blue: 0.82, alpha: 1), roughness: 0.55)
        let cableMat = mat(hex("#f5c46e"), roughness: 0.25, metalness: 0.75, emission: hex("#c28a29"))
        for t: CGFloat in [0.25, 0.5, 0.75] {
            let px = a.0 + (b.0 - a.0) * t
            let pz = a.2 + (b.2 - a.2) * t
            let py = t < 0.5
                ? a.1 + (midY - a.1) * (t * 2)
                : midY + (b.1 - midY) * ((t - 0.5) * 2)
            let pier = SCNCylinder(radius: 0.07, height: py + 0.25)
            pier.materials = [pierMat]
            let pn = SCNNode(geometry: pier)
            pn.position = SCNVector3(px, (py - 0.25) * 0.5, pz)
            parent.addChildNode(pn)

            if abs(t - 0.5) < 0.05 {
                let pylon = SCNCylinder(radius: 0.055, height: 1.05)
                pylon.materials = [cableMat]
                let pyn = SCNNode(geometry: pylon)
                pyn.position = SCNVector3(px, py + 0.50, pz)
                parent.addChildNode(pyn)

                // Angled golden cable-stayed fan wires from pylon crown to bridge deck
                let topPt = SCNVector3(px, py + 0.96, pz)
                for anchor in [a, b] {
                    let endPt = SCNVector3(
                        px + (anchor.0 - px) * 0.62,
                        py - 0.04,
                        pz + (anchor.2 - pz) * 0.62
                    )
                    let cdx = endPt.x - topPt.x
                    let cdy = endPt.y - topPt.y
                    let cdz = endPt.z - topPt.z
                    let cLen = sqrt(cdx * cdx + cdy * cdy + cdz * cdz)
                    let stay = SCNBox(width: 0.016, height: 0.016, length: cLen, chamferRadius: 0.004)
                    stay.materials = [cableMat]
                    let stN = SCNNode(geometry: stay)
                    stN.position = SCNVector3((topPt.x + endPt.x) * 0.5, (topPt.y + endPt.y) * 0.5, (topPt.z + endPt.z) * 0.5)
                    stN.eulerAngles = SCNVector3(-atan2(cdy, max(0.001, hypot(cdx, cdz))), atan2(cdx, cdz), 0)
                    parent.addChildNode(stN)
                }
            }
        }
    }

    // MARK: - Live Continental Multi-Modal Transit Corridors
    private static func buildTransitNetworks(in root: SCNNode) {
        // 1. AVIATION (Realistic Airliners with Swept Wings, Twin Engines & Climbing Flight Arcs)
        let air = SCNNode()
        air.name = "layer_\(TransitLayer.aviation.rawValue)"
        addFlightRoute(in: air, from: (-26.6, 0.75, -76.2), to: (-22.2, 0.85, -58.4), arc: 5.5, duration: 5.8)
        addFlightRoute(in: air, from: (-22.2, 0.85, -58.4), to: (-16.4, 0.85, -0.4), arc: 14.0, duration: 9.5)
        addFlightRoute(in: air, from: (-22.2, 0.85, -58.4), to: (34.5, 1.25, -42.5), arc: 9.2, duration: 7.5)
        addFlightRoute(in: air, from: (-16.4, 0.85, -0.4), to: (17.6, 1.05, 36.4), arc: 10.2, duration: 8.2)
        addFlightRoute(in: air, from: (17.6, 1.05, 36.4), to: (29.2, 1.00, 54.4), arc: 6.8, duration: 6.2)
        addFlightRoute(in: air, from: (-22.2, 0.85, -58.4), to: (16.9, 0.85, -4.8), arc: 13.5, duration: 9.8)
        addFlightRoute(in: air, from: (16.9, 0.85, -4.8), to: (20.6, 1.00, 55.2), arc: 12.0, duration: 10.2)
        root.addChildNode(air)

        // 2. MARITIME (Realistic Multi-Deck Ocean Cruise Liners, Container Cargo Ships & River Ferries)
        let sea = SCNNode()
        sea.name = "layer_\(TransitLayer.maritime.rawValue)"
        addShipRoute(
            in: sea,
            points: [(-28.2, 0.05, -54.0), (-10.0, 0.05, -46.0), (8.6, 0.05, -33.0), (32.0, 0.05, -35.0)],
            vehicle: buildCruiseShip(),
            duration: 18.0
        )
        addShipRoute(
            in: sea,
            points: [(19.0, 0.05, -7.0), (48.0, 0.05, -2.0), (58.0, 0.05, 16.0), (48.0, 0.05, 34.0), (34.0, 0.05, 57.5)],
            vehicle: buildCruiseShip(),
            duration: 22.0
        )
        addShipRoute(
            in: sea,
            points: [(-24.5, 0.05, -74.5), (-6.0, 0.05, -66.0), (22.0, 0.05, -52.0), (52.0, 0.05, -28.0), (54.0, 0.05, 8.0)],
            vehicle: buildCargoShip(),
            duration: 26.0
        )
        addShipRoute(
            in: sea,
            points: [(-14.5, 0.58, 1.7), (-5.0, 0.58, 1.2), (2.5, 0.58, 0.4), (9.5, 0.58, -3.5), (15.5, 0.58, -6.2)],
            vehicle: buildRiverFerry(),
            duration: 13.0
        )
        root.addChildNode(sea)

        // 3. RAILWAYS, SUBSEA MAGLEV TUNNEL & ARTICULATED MULTI-CAR TRAINS WITH TRACKS
        let rail = SCNNode()
        rail.name = "layer_\(TransitLayer.rail.rawValue)"

        // Florida-Waikiki Subsea Maglev Tunnel (Miami -> Florida Straits -> Havana)
        let subseaPoints: [(CGFloat, CGFloat, CGFloat)] = [
            (-26.6, 0.47, -76.2),
            (-29.2, 0.22, -70.5),
            (-31.3, 0.62, -62.9)
        ]
        addSubseaTunnel(in: rail, points: subseaPoints)

        // Cuba / Waikiki Island Maglev Track Spine (Miami -> Havana -> Nova Aurelia -> El Nicho -> Santiago)
        let cubaRailPoints: [(CGFloat, CGFloat, CGFloat)] = [
            (-26.6, 0.47, -76.2),
            (-29.2, 0.22, -70.5),
            (-31.3, 0.62, -62.9),
            (-29.9, 0.62, -56.9),
            (-14.5, 0.62, -55.8),
            (5.3, 0.62, -41.4)
        ]
        addRailTrackCorridor(in: rail, points: Array(cubaRailPoints.dropFirst(2)), isMaglev: true, width: 0.34)
        animateVehicleAlongPath(
            in: rail,
            points: cubaRailPoints,
            yOffset: 0.10,
            vehicle: buildHighSpeedTrain(accent: hex("#20a4c8"), cars: 3),
            duration: 12.0,
            roundTrip: true
        )

        // Nova Aurelia Airport Express Rail (Sky City <-> Mega Pyramid <-> Airport)
        let airportRail: [(CGFloat, CGFloat, CGFloat)] = [
            (-29.9, 0.64, -56.9),
            (-26.8, 0.64, -60.0),
            (-22.2, 0.64, -58.4)
        ]
        addRailTrackCorridor(in: rail, points: airportRail, isMaglev: true, width: 0.30)
        animateVehicleAlongPath(
            in: rail,
            points: airportRail,
            yOffset: 0.10,
            vehicle: buildHighSpeedTrain(accent: hex("#f5c46e"), cars: 2),
            duration: 4.5,
            roundTrip: true
        )

        // Brazilia High-Speed Rail Spine (Brasília <-> São Paulo <-> Rio de Janeiro)
        let brazilRail: [(CGFloat, CGFloat, CGFloat)] = [
            (19.9, 0.82, 35.1),
            (19.0, 0.80, 46.5),
            (18.6, 0.80, 56.9),
            (31.1, 0.74, 56.4)
        ]
        addRailTrackCorridor(in: rail, points: brazilRail, isMaglev: false, width: 0.36)
        animateVehicleAlongPath(
            in: rail,
            points: brazilRail,
            yOffset: 0.10,
            vehicle: buildHighSpeedTrain(accent: hex("#20a4c8"), cars: 3),
            duration: 10.5,
            roundTrip: true
        )

        // Southern Alpine Railway (São Paulo <-> Rio Esmeralda <-> Andes Val d'Aurelia)
        let alpineRail: [(CGFloat, CGFloat, CGFloat)] = [
            (18.6, 0.80, 56.9),
            (4.7, 0.78, 62.9),
            (8.5, 0.74, 75.5)
        ]
        addRailTrackCorridor(in: rail, points: alpineRail, isMaglev: false, width: 0.34)
        animateVehicleAlongPath(
            in: rail,
            points: alpineRail,
            yOffset: 0.10,
            vehicle: buildHighSpeedTrain(accent: hex("#6ba4d9"), cars: 3),
            duration: 9.2,
            roundTrip: true
        )

        // Hispaniola Sea-to-Summit Railway (Haiti Glacier <-> Santo Domingo <-> Punta Cana)
        let hispaniolaRail: [(CGFloat, CGFloat, CGFloat)] = [
            (34.5, 0.67, -42.5),
            (41.2, 0.67, -40.5),
            (47.0, 0.67, -38.8)
        ]
        addRailTrackCorridor(in: rail, points: hispaniolaRail, isMaglev: false, width: 0.32)
        animateVehicleAlongPath(
            in: rail,
            points: hispaniolaRail,
            yOffset: 0.10,
            vehicle: buildHighSpeedTrain(accent: hex("#f5c46e"), cars: 2),
            duration: 6.5,
            roundTrip: true
        )

        // Glass-canopy railway station platforms at major rail terminals
        for st in [
            (-31.3, 0.62, -62.9, 0.2), (-29.9, 0.62, -56.9, 0.1), (5.3, 0.62, -41.4, 0.6),
            (19.9, 0.82, 35.1, 0.0), (18.6, 0.80, 56.9, 0.1), (31.1, 0.74, 56.4, 1.4)
        ] {
            addTrainStation(in: rail, x: st.0, y: st.1, z: st.2, yaw: st.3)
        }

        root.addChildNode(rail)

        // 4. ROAD VEHICLES & CITY TRAFFIC (Cars & Coaches driving on realistic roads!)
        let city = SCNNode()
        city.name = "layer_\(TransitLayer.urban.rawValue)"

        // Nova Aurelia & Western Cuba Highway Traffic
        let cubaWestRoad: [(CGFloat, CGFloat, CGFloat)] = [
            (-46.0, 0.62, -59.9),
            (-35.8, 0.62, -60.8),
            (-33.6, 0.62, -62.9),
            (-31.1, 0.62, -62.4),
            (-26.8, 0.62, -60.0),
            (-22.2, 0.62, -58.4)
        ]
        animateVehicleAlongPath(in: city, points: cubaWestRoad, yOffset: 0.06, laneOffset: 0.09, vehicle: buildCoachBus(color: hex("#20a4c8")), duration: 11.0, roundTrip: true)
        animateVehicleAlongPath(in: city, points: cubaWestRoad.reversed(), yOffset: 0.05, laneOffset: 0.09, vehicle: buildCar(color: hex("#e63946")), duration: 9.5, roundTrip: true)

        // Nova Aurelia Waterfront & Palm Island Bridge Traffic
        let metroLoop: [(CGFloat, CGFloat, CGFloat)] = [
            (-32.6, 0.27, -52.4),
            (-32.4, 0.78, -55.0),
            (-32.2, 0.62, -57.6),
            (-29.9, 0.62, -56.9),
            (-28.2, 0.62, -56.1),
            (-27.0, 0.78, -53.95),
            (-25.8, 0.27, -51.8)
        ]
        animateVehicleAlongPath(in: city, points: metroLoop, yOffset: 0.05, laneOffset: 0.07, vehicle: buildCar(color: hex("#f5c46e")), duration: 7.5, roundTrip: true)
        animateVehicleAlongPath(in: city, points: metroLoop.reversed(), yOffset: 0.06, laneOffset: 0.07, vehicle: buildCoachBus(color: NSColor.white), duration: 8.8, roundTrip: true)

        // Central & Eastern Cuba Expressway
        let cubaEastRoad: [(CGFloat, CGFloat, CGFloat)] = [
            (-22.2, 0.62, -58.4),
            (-14.5, 0.62, -55.8),
            (-0.9, 0.62, -51.0),
            (5.3, 0.62, -41.4)
        ]
        animateVehicleAlongPath(in: city, points: cubaEastRoad, yOffset: 0.05, laneOffset: 0.09, vehicle: buildCar(color: NSColor(calibratedRed: 0.88, green: 0.92, blue: 0.96, alpha: 1)), duration: 13.0, roundTrip: true)

        // Brazilia Expressway Traffic (Brasília <-> São Paulo <-> Rio)
        let brazilExpressway: [(CGFloat, CGFloat, CGFloat)] = [
            (19.9, 0.82, 35.1),
            (19.2, 0.81, 46.0),
            (18.6, 0.80, 56.9),
            (24.8, 0.77, 56.7),
            (31.1, 0.74, 56.4)
        ]
        animateVehicleAlongPath(in: city, points: brazilExpressway, yOffset: 0.06, laneOffset: 0.10, vehicle: buildCoachBus(color: hex("#f5c46e")), duration: 14.0, roundTrip: true)
        animateVehicleAlongPath(in: city, points: brazilExpressway.reversed(), yOffset: 0.05, laneOffset: 0.10, vehicle: buildCar(color: hex("#20a4c8")), duration: 11.5, roundTrip: true)

        // Amazonia Trans-Continental Highway Traffic (Manaus <-> Pantanal <-> Brasília)
        let amazonHighway: [(CGFloat, CGFloat, CGFloat)] = [
            (-14.5, 0.61, 1.7),
            (-11.0, 0.63, 17.5),
            (-4.2, 0.71, 34.5),
            (8.0, 0.76, 35.0),
            (19.9, 0.82, 35.1)
        ]
        animateVehicleAlongPath(in: city, points: amazonHighway, yOffset: 0.06, laneOffset: 0.10, vehicle: buildCoachBus(color: hex("#88d49e")), duration: 19.0, roundTrip: true)

        // Atlantic Coastal Highway Traffic (Belém <-> Lençóis <-> Fortaleza <-> Recife <-> Salvador <-> Rio)
        let coastHighway: [(CGFloat, CGFloat, CGFloat)] = [
            (16.9, 0.61, -4.8),
            (28.5, 0.59, -1.5),
            (35.2, 0.62, 2.5),
            (46.2, 0.66, 13.5),
            (40.6, 0.78, 29.8),
            (35.0, 0.75, 43.0),
            (31.1, 0.74, 56.4)
        ]
        animateVehicleAlongPath(in: city, points: coastHighway, yOffset: 0.05, laneOffset: 0.10, vehicle: buildCar(color: hex("#f5c46e")), duration: 21.0, roundTrip: true)
        animateVehicleAlongPath(in: city, points: coastHighway.reversed(), yOffset: 0.06, laneOffset: 0.10, vehicle: buildSemiTruck(trailerColor: hex("#d9534f")), duration: 24.0, roundTrip: true)
        animateVehicleAlongPath(in: city, points: amazonHighway.reversed(), yOffset: 0.06, laneOffset: 0.10, vehicle: buildSemiTruck(trailerColor: hex("#20a4c8")), duration: 21.5, roundTrip: true)

        root.addChildNode(city)
    }

    // MARK: - Railway Tracks & Subsea Tunnel Builders
    private static func addRailTrackCorridor(
        in parent: SCNNode,
        points: [(CGFloat, CGFloat, CGFloat)],
        isMaglev: Bool,
        width: CGFloat
    ) {
        guard points.count >= 2 else { return }
        let trackTex = isMaglev ? TextureFactory.maglevGuideway() : TextureFactory.railTrackBed()
        let sideMat = mat(
            isMaglev ? NSColor(calibratedRed: 0.56, green: 0.62, blue: 0.68, alpha: 1) : NSColor(calibratedRed: 0.30, green: 0.28, blue: 0.26, alpha: 1),
            roughness: 0.75
        )
        let steelMat = mat(NSColor(calibratedRed: 0.84, green: 0.89, blue: 0.94, alpha: 1), roughness: 0.20, metalness: 0.88)

        for i in 0..<(points.count - 1) {
            let a = points[i]
            let b = points[i + 1]
            let dx = b.0 - a.0
            let dy = b.1 - a.1
            let dz = b.2 - a.2
            let horiz = hypot(dx, dz)
            let len = sqrt(dx * dx + dy * dy + dz * dz)
            guard len > 0.05 else { continue }

            let topMat = mat(trackTex, roughness: 0.58, metalness: 0.22, wrap: true)
            topMat.diffuse.contentsTransform = SCNMatrix4MakeScale(1, max(1.0, len / 1.15), 1)

            let bedNode = SCNNode()
            bedNode.position = SCNVector3((a.0 + b.0) * 0.5, (a.1 + b.1) * 0.5, (a.2 + b.2) * 0.5)
            bedNode.eulerAngles = SCNVector3(-atan2(dy, max(0.001, horiz)), atan2(dx, dz), 0)

            let bed = SCNBox(width: width, height: 0.075, length: len, chamferRadius: 0.01)
            bed.materials = [sideMat, sideMat, sideMat, sideMat, topMat, sideMat]
            bedNode.addChildNode(SCNNode(geometry: bed))

            // Raised twin gleaming steel rails on top of the sleepers/guideway
            for rx: CGFloat in [-width * 0.22, width * 0.22] {
                let railBar = SCNBox(width: 0.028, height: 0.032, length: len, chamferRadius: 0.004)
                railBar.materials = [steelMat]
                let rn = SCNNode(geometry: railBar)
                rn.position = SCNVector3(rx, 0.05, 0)
                bedNode.addChildNode(rn)
            }
            parent.addChildNode(bedNode)
        }
    }

    private static func addSubseaTunnel(in parent: SCNNode, points: [(CGFloat, CGFloat, CGFloat)]) {
        guard points.count >= 2 else { return }
        let glassTubeMat = mat(hex("#72d4ec"), roughness: 0.14, metalness: 0.35, emission: hex("#104f63"), transparency: 0.42)
        let ribMat = mat(hex("#20a4c8"), roughness: 0.25, metalness: 0.72, emission: hex("#1a7d99"))

        // Inner maglev track inside the transparent tube
        addRailTrackCorridor(in: parent, points: points, isMaglev: true, width: 0.30)

        for i in 0..<(points.count - 1) {
            let a = points[i]
            let b = points[i + 1]
            let dx = b.0 - a.0
            let dy = b.1 - a.1
            let dz = b.2 - a.2
            let horiz = hypot(dx, dz)
            let len = sqrt(dx * dx + dy * dy + dz * dz)
            guard len > 0.1 else { continue }

            let segNode = SCNNode()
            segNode.position = SCNVector3((a.0 + b.0) * 0.5, (a.1 + b.1) * 0.5 + 0.14, (a.2 + b.2) * 0.5)
            segNode.eulerAngles = SCNVector3(-atan2(dy, max(0.001, horiz)), atan2(dx, dz), 0)

            let tube = SCNCylinder(radius: 0.28, height: len)
            tube.materials = [glassTubeMat]
            let tn = SCNNode(geometry: tube)
            tn.eulerAngles.x = .pi / 2
            segNode.addChildNode(tn)

            // Structural illuminated tunnel rings
            let ringCount = max(2, Int(len / 2.2))
            for r in 0...ringCount {
                let z = -len * 0.5 + (CGFloat(r) / CGFloat(ringCount)) * len
                let ring = SCNTorus(ringRadius: 0.29, pipeRadius: 0.025)
                ring.materials = [ribMat]
                let rn = SCNNode(geometry: ring)
                rn.eulerAngles.x = .pi / 2
                rn.position = SCNVector3(0, 0, z)
                segNode.addChildNode(rn)
            }
            parent.addChildNode(segNode)
        }
    }

    // MARK: - Realistic Flight, Maritime & Ground Motion Paths
    private static func addFlightRoute(
        in parent: SCNNode,
        from a: (CGFloat, CGFloat, CGFloat),
        to b: (CGFloat, CGFloat, CGFloat),
        arc: CGFloat,
        duration: TimeInterval
    ) {
        let steps = 28
        var pts: [SCNVector3] = []
        for s in 0...steps {
            let t = CGFloat(s) / CGFloat(steps)
            let x = a.0 + (b.0 - a.0) * t
            let z = a.2 + (b.2 - a.2) * t
            let y = a.1 + (b.1 - a.1) * t + sin(t * .pi) * arc
            pts.append(SCNVector3(x, y, z))
        }

        let plane = buildAirliner()
        // Subtle twin jet contrails trailing right behind the engines instead of floating sky signs
        let contrailMat = mat(NSColor.white, roughness: 0.4, emission: hex("#cfe8ff"), transparency: 0.28)
        for sx: CGFloat in [-0.36, 0.36] {
            let trail = SCNBox(width: 0.032, height: 0.022, length: 1.15, chamferRadius: 0.01)
            trail.materials = [contrailMat]
            let tn = SCNNode(geometry: trail)
            tn.position = SCNVector3(sx, -0.085, -0.68)
            plane.addChildNode(tn)
        }
        plane.position = pts[0]
        var acts: [SCNAction] = []
        let dt = duration / Double(steps)
        for i in 1..<pts.count {
            let p0 = pts[i - 1]
            let p1 = pts[i]
            let dx = p1.x - p0.x
            let dy = p1.y - p0.y
            let dz = p1.z - p0.z
            let yaw = atan2(dx, dz)
            let pitch = -atan2(dy, max(0.001, hypot(dx, dz)))
            acts.append(SCNAction.group([
                SCNAction.move(to: p1, duration: dt),
                SCNAction.rotateTo(x: pitch, y: yaw, z: 0, duration: dt, usesShortestUnitArc: true)
            ]))
        }
        acts.append(SCNAction.move(to: pts[0], duration: 0))
        plane.runAction(SCNAction.repeatForever(SCNAction.sequence(acts)))
        parent.addChildNode(plane)
    }

    private static func addShipRoute(
        in parent: SCNNode,
        points: [(CGFloat, CGFloat, CGFloat)],
        vehicle: SCNNode,
        duration: TimeInterval
    ) {
        guard points.count >= 2 else { return }
        animateVehicleAlongPath(in: parent, points: points, yOffset: 0.0, vehicle: vehicle, duration: duration, roundTrip: true)
    }

    private static func animateVehicleAlongPath(
        in parent: SCNNode,
        points: [(CGFloat, CGFloat, CGFloat)],
        yOffset: CGFloat,
        laneOffset: CGFloat = 0.0,
        vehicle: SCNNode,
        duration: TimeInterval,
        roundTrip: Bool
    ) {
        guard points.count >= 2 else { return }

        func buildVectors(for pts: [(CGFloat, CGFloat, CGFloat)]) -> [SCNVector3] {
            var out: [SCNVector3] = []
            for i in 0..<pts.count {
                let cur = pts[i]
                var ox: CGFloat = 0
                var oz: CGFloat = 0
                if laneOffset != 0 {
                    let prev = i > 0 ? pts[i - 1] : pts[i]
                    let next = i + 1 < pts.count ? pts[i + 1] : pts[i]
                    let dx = next.0 - prev.0
                    let dz = next.2 - prev.2
                    let l = max(0.001, hypot(dx, dz))
                    // Right-hand side perpendicular vector when facing (dx, dz) in Y-up right-handed coords
                    ox = (-dz / l) * laneOffset
                    oz = (dx / l) * laneOffset
                }
                out.append(SCNVector3(cur.0 + ox, cur.1 + yOffset, cur.2 + oz))
            }
            return out
        }

        let forward = buildVectors(for: points)
        let fullPath: [SCNVector3] = roundTrip ? forward + buildVectors(for: points.reversed()).dropFirst() : forward

        var totalDist: CGFloat = 0
        for i in 1..<fullPath.count {
            let p0 = fullPath[i - 1]
            let p1 = fullPath[i]
            totalDist += sqrt(pow(p1.x - p0.x, 2) + pow(p1.y - p0.y, 2) + pow(p1.z - p0.z, 2))
        }
        guard totalDist > 0.01 else { return }

        vehicle.position = fullPath[0]
        if fullPath.count >= 2 {
            let dx = fullPath[1].x - fullPath[0].x
            let dy = fullPath[1].y - fullPath[0].y
            let dz = fullPath[1].z - fullPath[0].z
            vehicle.eulerAngles = SCNVector3(-atan2(dy, max(0.001, hypot(dx, dz))), atan2(dx, dz), 0)
        }

        let totalDur = roundTrip ? duration * 2.0 : duration
        var acts: [SCNAction] = []
        for i in 1..<fullPath.count {
            let p0 = fullPath[i - 1]
            let p1 = fullPath[i]
            let dx = p1.x - p0.x
            let dy = p1.y - p0.y
            let dz = p1.z - p0.z
            let segLen = sqrt(dx * dx + dy * dy + dz * dz)
            guard segLen > 0.001 else { continue }
            let segDt = totalDur * Double(segLen / totalDist)
            let yaw = atan2(dx, dz)
            let pitch = -atan2(dy, max(0.001, hypot(dx, dz)))
            acts.append(SCNAction.group([
                SCNAction.move(to: p1, duration: segDt),
                SCNAction.rotateTo(x: pitch, y: yaw, z: 0, duration: min(0.28, segDt * 0.45), usesShortestUnitArc: true)
            ]))
        }
        if !roundTrip {
            acts.append(SCNAction.move(to: fullPath[0], duration: 0))
        }
        vehicle.runAction(SCNAction.repeatForever(SCNAction.sequence(acts)))
        parent.addChildNode(vehicle)
    }

    // MARK: - Realistic 3D Vehicles (Airliners, Multi-Car Trains, Cruise Ships, Ferries, Cars & Coaches)
    private static func buildAirliner() -> SCNNode {
        let plane = SCNNode()
        let whiteMat = mat(NSColor.white, roughness: 0.18, metalness: 0.35)
        let wingMat = mat(NSColor(calibratedRed: 0.86, green: 0.90, blue: 0.94, alpha: 1), roughness: 0.22, metalness: 0.55)
        let liveryTeal = mat(hex("#20a4c8"), roughness: 0.22, metalness: 0.45, emission: hex("#0e5a70"))
        let engineMat = mat(NSColor(calibratedRed: 0.32, green: 0.36, blue: 0.42, alpha: 1), roughness: 0.28, metalness: 0.82)
        let cockpitMat = mat(hex("#102236"), roughness: 0.08, metalness: 0.88)

        // Fuselage along +Z
        let body = SCNCapsule(capRadius: 0.13, height: 1.55)
        body.materials = [whiteMat]
        let bN = SCNNode(geometry: body)
        bN.eulerAngles.x = .pi / 2
        plane.addChildNode(bN)

        // Tapered nose cone (+Z)
        let nose = SCNCone(topRadius: 0.015, bottomRadius: 0.125, height: 0.30)
        nose.materials = [whiteMat]
        let nN = SCNNode(geometry: nose)
        nN.eulerAngles.x = .pi / 2
        nN.position = SCNVector3(0, -0.01, 0.84)
        plane.addChildNode(nN)

        // Cockpit windshield band
        let cockpit = SCNBox(width: 0.17, height: 0.06, length: 0.14, chamferRadius: 0.025)
        cockpit.materials = [cockpitMat]
        let cpN = SCNNode(geometry: cockpit)
        cpN.position = SCNVector3(0, 0.05, 0.62)
        plane.addChildNode(cpN)

        // Lit cabin window strip
        let cabin = SCNBox(width: 0.27, height: 0.04, length: 0.95, chamferRadius: 0.01)
        cabin.materials = [mat(hex("#fff3d6"), roughness: 0.15, emission: hex("#ffd98a"))]
        let cabN = SCNNode(geometry: cabin)
        cabN.name = "nightLit"
        cabN.position = SCNVector3(0, 0.025, 0.02)
        plane.addChildNode(cabN)

        // Swept left & right main wings with winglets & under-wing turbofan engines
        for side: CGFloat in [-1, 1] {
            let wing = SCNBox(width: 0.92, height: 0.032, length: 0.28, chamferRadius: 0.012)
            wing.materials = [wingMat]
            let wn = SCNNode(geometry: wing)
            wn.position = SCNVector3(side * 0.44, -0.02, -0.02)
            wn.eulerAngles.y = side * 0.34
            plane.addChildNode(wn)

            // Upturned winglet
            let wlet = SCNBox(width: 0.025, height: 0.13, length: 0.14, chamferRadius: 0.008)
            wlet.materials = [liveryTeal]
            let wlN = SCNNode(geometry: wlet)
            wlN.position = SCNVector3(side * 0.88, 0.045, -0.18)
            wlN.eulerAngles.z = -side * 0.28
            plane.addChildNode(wlN)

            // Under-wing jet engine nacelle
            let eng = SCNCylinder(radius: 0.062, height: 0.32)
            eng.materials = [engineMat]
            let en = SCNNode(geometry: eng)
            en.eulerAngles.x = .pi / 2
            en.position = SCNVector3(side * 0.36, -0.085, 0.06)
            plane.addChildNode(en)

            // Port (left, +X) = Red nav light; Starboard (right, -X) = Green nav light
            let navCol = side > 0 ? hex("#ff3b30") : hex("#34c759")
            let nav = SCNSphere(radius: 0.028)
            nav.materials = [mat(navCol, emission: navCol)]
            let navN = SCNNode(geometry: nav)
            navN.position = SCNVector3(side * 0.90, 0.02, -0.18)
            plane.addChildNode(navN)
        }

        // Horizontal tail stabilizers (-Z)
        let hTail = SCNBox(width: 0.62, height: 0.025, length: 0.17, chamferRadius: 0.01)
        hTail.materials = [wingMat]
        let htN = SCNNode(geometry: hTail)
        htN.position = SCNVector3(0, 0.02, -0.66)
        plane.addChildNode(htN)

        // Swept vertical tail fin with Waikiki teal livery
        let vTail = SCNBox(width: 0.036, height: 0.38, length: 0.26, chamferRadius: 0.01)
        vTail.materials = [liveryTeal]
        let vtN = SCNNode(geometry: vTail)
        vtN.position = SCNVector3(0, 0.20, -0.64)
        vtN.eulerAngles.x = -0.26
        plane.addChildNode(vtN)

        return plane
    }

    private static func buildHighSpeedTrain(accent: NSColor, cars: Int = 3) -> SCNNode {
        let train = SCNNode()
        let bodyMat = mat(NSColor(calibratedRed: 0.95, green: 0.97, blue: 0.99, alpha: 1), roughness: 0.18, metalness: 0.42)
        let accentMat = mat(accent, roughness: 0.22, metalness: 0.45, emission: accent)
        let windowMat = mat(hex("#ffd98a"), roughness: 0.12, metalness: 0.5, emission: hex("#ffd98a"))
        let bogieMat = mat(NSColor(calibratedRed: 0.14, green: 0.16, blue: 0.20, alpha: 1), roughness: 0.65, metalness: 0.5)
        let headlightMat = mat(NSColor.white, emission: hex("#fff7d6"))
        let taillightMat = mat(hex("#ff3b30"), emission: hex("#ff3b30"))

        let carLen: CGFloat = 0.68
        let gap: CGFloat = 0.06
        let step = carLen + gap
        let startZ = CGFloat(cars - 1) * step * 0.5

        for idx in 0..<cars {
            let zPos = startZ - CGFloat(idx) * step
            let car = SCNNode()
            car.position = SCNVector3(0, 0.08, zPos)

            // Main passenger coach shell
            let shell = SCNBox(width: 0.24, height: 0.20, length: carLen, chamferRadius: 0.045)
            shell.materials = [bodyMat]
            car.addChildNode(SCNNode(geometry: shell))

            // Side livery stripe
            let stripe = SCNBox(width: 0.25, height: 0.036, length: carLen * 0.96, chamferRadius: 0.008)
            stripe.materials = [accentMat]
            let stN = SCNNode(geometry: stripe)
            stN.position = SCNVector3(0, -0.025, 0)
            car.addChildNode(stN)

            // Lit passenger window band
            let win = SCNBox(width: 0.248, height: 0.055, length: carLen * 0.84, chamferRadius: 0.01)
            win.materials = [windowMat]
            let wn = SCNNode(geometry: win)
            wn.name = "nightLit"
            wn.position = SCNVector3(0, 0.03, 0)
            car.addChildNode(wn)

            // Undercarriage bogie & wheels
            let bogie = SCNBox(width: 0.18, height: 0.055, length: carLen * 0.78, chamferRadius: 0.015)
            bogie.materials = [bogieMat]
            let bgN = SCNNode(geometry: bogie)
            bgN.position = SCNVector3(0, -0.10, 0)
            car.addChildNode(bgN)

            // Aerodynamic nose cone on lead car (+Z)
            if idx == 0 {
                let nose = SCNCone(topRadius: 0.02, bottomRadius: 0.125, height: 0.28)
                nose.materials = [bodyMat]
                let nN = SCNNode(geometry: nose)
                nN.eulerAngles.x = .pi / 2
                nN.position = SCNVector3(0, -0.015, carLen * 0.5 + 0.12)
                car.addChildNode(nN)

                let cabGlass = SCNBox(width: 0.18, height: 0.065, length: 0.12, chamferRadius: 0.02)
                cabGlass.materials = [mat(hex("#0d1f33"), roughness: 0.08, metalness: 0.85)]
                let cgN = SCNNode(geometry: cabGlass)
                cgN.position = SCNVector3(0, 0.035, carLen * 0.5 + 0.02)
                car.addChildNode(cgN)

                for hx: CGFloat in [-0.065, 0.065] {
                    let hl = SCNSphere(radius: 0.022)
                    hl.materials = [headlightMat]
                    let hN = SCNNode(geometry: hl)
                    hN.position = SCNVector3(hx, -0.03, carLen * 0.5 + 0.16)
                    car.addChildNode(hN)
                }
            }

            // Rear aerodynamic tail + red taillights on last car (-Z)
            if idx == cars - 1 {
                let tail = SCNCone(topRadius: 0.02, bottomRadius: 0.12, height: 0.22)
                tail.materials = [bodyMat]
                let tN = SCNNode(geometry: tail)
                tN.eulerAngles.x = -.pi / 2
                tN.position = SCNVector3(0, -0.015, -(carLen * 0.5 + 0.09))
                car.addChildNode(tN)

                for hx: CGFloat in [-0.065, 0.065] {
                    let tl = SCNSphere(radius: 0.02)
                    tl.materials = [taillightMat]
                    let tlN = SCNNode(geometry: tl)
                    tlN.position = SCNVector3(hx, -0.02, -(carLen * 0.5 + 0.11))
                    car.addChildNode(tlN)
                }
            }

            // Articulated gangway connector between cars
            if idx < cars - 1 {
                let gangway = SCNBox(width: 0.19, height: 0.16, length: gap + 0.04, chamferRadius: 0.01)
                gangway.materials = [bogieMat]
                let gwN = SCNNode(geometry: gangway)
                gwN.position = SCNVector3(0, 0, -(carLen * 0.5 + gap * 0.5))
                car.addChildNode(gwN)
            }

            train.addChildNode(car)
        }

        return train
    }

    private static func buildCruiseShip() -> SCNNode {
        let ship = SCNNode()
        let navyHull = mat(hex("#0c294a"), roughness: 0.30, metalness: 0.25)
        let redBoot = mat(hex("#a8242c"), roughness: 0.40)
        let whiteDeck = mat(NSColor.white, roughness: 0.22)
        let cabinGlow = mat(hex("#ffe3a8"), roughness: 0.18, emission: hex("#d9a959"))
        let bridgeGlass = mat(hex("#0e2438"), roughness: 0.08, metalness: 0.85)
        let goldFunnel = mat(hex("#d49b38"), roughness: 0.22, metalness: 0.65, emission: hex("#8a5f14"))
        let wakeMat = mat(NSColor.white, roughness: 0.2, emission: hex("#8ce8ff"), transparency: 0.38)

        // Red waterline boot-top
        let keel = SCNBox(width: 0.56, height: 0.09, length: 2.05, chamferRadius: 0.04)
        keel.materials = [redBoot]
        let kN = SCNNode(geometry: keel)
        kN.position = SCNVector3(0, 0.03, 0)
        ship.addChildNode(kN)

        // Main navy hull
        let hull = SCNBox(width: 0.58, height: 0.22, length: 2.05, chamferRadius: 0.07)
        hull.materials = [navyHull]
        let hN = SCNNode(geometry: hull)
        hN.position = SCNVector3(0, 0.16, 0)
        ship.addChildNode(hN)

        // Tapered V-shaped bow prow (+Z)
        let prow = SCNCone(topRadius: 0.02, bottomRadius: 0.30, height: 0.58)
        prow.materials = [navyHull]
        let pN = SCNNode(geometry: prow)
        pN.eulerAngles.x = .pi / 2
        pN.scale = SCNVector3(0.95, 1.0, 0.55)
        pN.position = SCNVector3(0, 0.16, 1.18)
        ship.addChildNode(pN)

        // Multi-tiered white superstructure decks with illuminated balcony bands
        let tiers: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (0.50, 0.16, 1.72, 0.34, -0.06),
            (0.44, 0.15, 1.44, 0.48, -0.10),
            (0.36, 0.12, 1.08, 0.60, -0.14)
        ]
        for (w, h, l, y, z) in tiers {
            let deck = SCNBox(width: w, height: h, length: l, chamferRadius: 0.05)
            deck.materials = [whiteDeck]
            let dN = SCNNode(geometry: deck)
            dN.position = SCNVector3(0, y, z)
            ship.addChildNode(dN)

            let band = SCNBox(width: w + 0.015, height: h * 0.42, length: l * 0.90, chamferRadius: 0.01)
            band.materials = [cabinGlow]
            let bN = SCNNode(geometry: band)
            bN.name = "nightLit"
            bN.position = SCNVector3(0, y, z)
            ship.addChildNode(bN)
        }

        // Forward panoramic navigation bridge
        let bridge = SCNBox(width: 0.56, height: 0.09, length: 0.22, chamferRadius: 0.03)
        bridge.materials = [bridgeGlass]
        let brN = SCNNode(geometry: bridge)
        brN.position = SCNVector3(0, 0.52, 0.58)
        ship.addChildNode(brN)

        // Top deck turquoise swimming pool
        let pool = SCNBox(width: 0.18, height: 0.03, length: 0.36, chamferRadius: 0.01)
        pool.materials = [mat(hex("#20c4e0"), roughness: 0.1, emission: hex("#20c4e0"))]
        let plN = SCNNode(geometry: pool)
        plN.position = SCNVector3(0, 0.665, 0.06)
        ship.addChildNode(plN)

        // Twin iconic sloped funnels
        for fz: CGFloat in [-0.24, -0.52] {
            let funnel = SCNCylinder(radius: 0.095, height: 0.28)
            funnel.materials = [goldFunnel]
            let fN = SCNNode(geometry: funnel)
            fN.position = SCNVector3(0, 0.76, fz)
            fN.eulerAngles.x = -0.20
            ship.addChildNode(fN)
        }

        // Foaming stern wake (-Z)
        for side: CGFloat in [-1, 1] {
            let wake = SCNBox(width: 0.08, height: 0.015, length: 1.05, chamferRadius: 0.02)
            wake.materials = [wakeMat]
            let wkN = SCNNode(geometry: wake)
            wkN.position = SCNVector3(side * 0.20, 0.01, -1.45)
            wkN.eulerAngles.y = -side * 0.16
            ship.addChildNode(wkN)
        }

        return ship
    }

    private static func buildRiverFerry() -> SCNNode {
        let ferry = SCNNode()
        let hullMat = mat(NSColor.white, roughness: 0.24)
        let trimMat = mat(hex("#20a4c8"), roughness: 0.22, emission: hex("#11596e"))
        let glassMat = mat(hex("#d8f4ff"), roughness: 0.12, metalness: 0.55, emission: hex("#5db8d6"))
        let wakeMat = mat(NSColor.white, roughness: 0.2, emission: hex("#8ce8ff"), transparency: 0.34)

        // Twin catamaran pontoons
        for sx: CGFloat in [-0.14, 0.14] {
            let pontoon = SCNBox(width: 0.10, height: 0.10, length: 0.96, chamferRadius: 0.04)
            pontoon.materials = [trimMat]
            let pN = SCNNode(geometry: pontoon)
            pN.position = SCNVector3(sx, 0.04, 0)
            ferry.addChildNode(pN)
        }

        // Main deck & panoramic cabin
        let deck = SCNBox(width: 0.40, height: 0.09, length: 0.90, chamferRadius: 0.04)
        deck.materials = [hullMat]
        let dN = SCNNode(geometry: deck)
        dN.position = SCNVector3(0, 0.12, -0.02)
        ferry.addChildNode(dN)

        let cabin = SCNBox(width: 0.34, height: 0.14, length: 0.60, chamferRadius: 0.04)
        cabin.materials = [glassMat]
        let cN = SCNNode(geometry: cabin)
        cN.name = "nightLit"
        cN.position = SCNVector3(0, 0.22, -0.04)
        ferry.addChildNode(cN)

        let roof = SCNBox(width: 0.32, height: 0.04, length: 0.54, chamferRadius: 0.02)
        roof.materials = [hullMat]
        let rN = SCNNode(geometry: roof)
        rN.position = SCNVector3(0, 0.30, -0.05)
        ferry.addChildNode(rN)

        let wake = SCNBox(width: 0.22, height: 0.012, length: 0.62, chamferRadius: 0.02)
        wake.materials = [wakeMat]
        let wN = SCNNode(geometry: wake)
        wN.position = SCNVector3(0, 0.01, -0.75)
        ferry.addChildNode(wN)

        return ferry
    }

    private static func buildCar(color: NSColor) -> SCNNode {
        let car = SCNNode()
        let bodyMat = mat(color, roughness: 0.22, metalness: 0.55)
        let glassMat = mat(hex("#12263a"), roughness: 0.08, metalness: 0.85)
        let wheelMat = mat(NSColor(calibratedWhite: 0.10, alpha: 1), roughness: 0.85)
        let headMat = mat(NSColor.white, emission: hex("#fff5cc"))
        let tailMat = mat(hex("#ff3b30"), emission: hex("#ff3b30"))

        // Lower chassis body
        let chassis = SCNBox(width: 0.19, height: 0.085, length: 0.42, chamferRadius: 0.025)
        chassis.materials = [bodyMat]
        let chN = SCNNode(geometry: chassis)
        chN.position = SCNVector3(0, 0.06, 0)
        car.addChildNode(chN)

        // Upper cabin greenhouse
        let cabin = SCNBox(width: 0.16, height: 0.068, length: 0.22, chamferRadius: 0.02)
        cabin.materials = [glassMat]
        let cbN = SCNNode(geometry: cabin)
        cbN.position = SCNVector3(0, 0.12, -0.02)
        car.addChildNode(cbN)

        // 4 wheels
        for sx: CGFloat in [-0.095, 0.095] {
            for sz: CGFloat in [-0.12, 0.12] {
                let wh = SCNCylinder(radius: 0.036, height: 0.026)
                wh.materials = [wheelMat]
                let wn = SCNNode(geometry: wh)
                wn.eulerAngles.z = .pi / 2
                wn.position = SCNVector3(sx, 0.036, sz)
                car.addChildNode(wn)
            }
        }

        // Headlights (+Z) & Taillights (-Z)
        for sx: CGFloat in [-0.055, 0.055] {
            let hl = SCNSphere(radius: 0.016)
            hl.materials = [headMat]
            let hN = SCNNode(geometry: hl)
            hN.position = SCNVector3(sx, 0.065, 0.21)
            car.addChildNode(hN)

            let tl = SCNSphere(radius: 0.015)
            tl.materials = [tailMat]
            let tN = SCNNode(geometry: tl)
            tN.position = SCNVector3(sx, 0.065, -0.21)
            car.addChildNode(tN)
        }

        return car
    }

    private static func buildCoachBus(color: NSColor) -> SCNNode {
        let bus = SCNNode()
        let bodyMat = mat(color, roughness: 0.24, metalness: 0.35)
        let winMat = mat(hex("#ffe3a8"), roughness: 0.12, metalness: 0.5, emission: hex("#d9a959"))
        let wheelMat = mat(NSColor(calibratedWhite: 0.10, alpha: 1), roughness: 0.85)
        let headMat = mat(NSColor.white, emission: hex("#fff5cc"))
        let tailMat = mat(hex("#ff3b30"), emission: hex("#ff3b30"))

        let body = SCNBox(width: 0.22, height: 0.18, length: 0.72, chamferRadius: 0.03)
        body.materials = [bodyMat]
        let bN = SCNNode(geometry: body)
        bN.position = SCNVector3(0, 0.12, 0)
        bus.addChildNode(bN)

        let windows = SCNBox(width: 0.228, height: 0.068, length: 0.62, chamferRadius: 0.01)
        windows.materials = [winMat]
        let wN = SCNNode(geometry: windows)
        wN.name = "nightLit"
        wN.position = SCNVector3(0, 0.15, 0.01)
        bus.addChildNode(wN)

        // Roof HVAC unit
        let ac = SCNBox(width: 0.13, height: 0.032, length: 0.26, chamferRadius: 0.01)
        ac.materials = [mat(NSColor(calibratedWhite: 0.88, alpha: 1), roughness: 0.4)]
        let acN = SCNNode(geometry: ac)
        acN.position = SCNVector3(0, 0.22, -0.04)
        bus.addChildNode(acN)

        for sx: CGFloat in [-0.11, 0.11] {
            for sz: CGFloat in [-0.22, 0.22] {
                let wh = SCNCylinder(radius: 0.042, height: 0.03)
                wh.materials = [wheelMat]
                let wn = SCNNode(geometry: wh)
                wn.eulerAngles.z = .pi / 2
                wn.position = SCNVector3(sx, 0.042, sz)
                bus.addChildNode(wn)
            }
        }

        for sx: CGFloat in [-0.065, 0.065] {
            let hl = SCNSphere(radius: 0.018)
            hl.materials = [headMat]
            let hN = SCNNode(geometry: hl)
            hN.position = SCNVector3(sx, 0.08, 0.36)
            bus.addChildNode(hN)

            let tl = SCNSphere(radius: 0.016)
            tl.materials = [tailMat]
            let tN = SCNNode(geometry: tl)
            tN.position = SCNVector3(sx, 0.08, -0.36)
            bus.addChildNode(tN)
        }

        return bus
    }

    private static func addTrainStation(in parent: SCNNode, x: CGFloat, y: CGFloat, z: CGFloat, yaw: CGFloat) {
        let st = SCNNode()
        st.position = SCNVector3(x, y, z)
        st.eulerAngles.y = yaw

        let plat = SCNBox(width: 0.64, height: 0.08, length: 1.35, chamferRadius: 0.02)
        plat.materials = [mat(NSColor(calibratedRed: 0.74, green: 0.76, blue: 0.79, alpha: 1), roughness: 0.6)]
        let pN = SCNNode(geometry: plat)
        pN.position = SCNVector3(0, 0.04, 0)
        st.addChildNode(pN)

        let canopy = SCNCylinder(radius: 0.30, height: 1.15)
        canopy.materials = [mat(hex("#9be7ff"), roughness: 0.15, metalness: 0.45, emission: hex("#1b7f9e"), transparency: 0.72)]
        let cN = SCNNode(geometry: canopy)
        cN.name = "nightLit"
        cN.eulerAngles.x = .pi / 2
        cN.scale = SCNVector3(1.1, 1.0, 0.48)
        cN.position = SCNVector3(0, 0.24, 0)
        st.addChildNode(cN)

        parent.addChildNode(st)
    }

    private static func buildCargoShip() -> SCNNode {
        let ship = SCNNode()
        let hullMat = mat(hex("#1c2d3d"), roughness: 0.45, metalness: 0.3)
        let redKeel = mat(hex("#8f2424"), roughness: 0.5)
        let whiteBridge = mat(NSColor.white, roughness: 0.28, emission: hex("#665638"))
        let wakeMat = mat(NSColor.white, roughness: 0.2, emission: hex("#8ce8ff"), transparency: 0.34)

        let keel = SCNBox(width: 0.58, height: 0.09, length: 2.25, chamferRadius: 0.03)
        keel.materials = [redKeel]
        let kN = SCNNode(geometry: keel)
        kN.position = SCNVector3(0, 0.03, 0)
        ship.addChildNode(kN)

        let hull = SCNBox(width: 0.60, height: 0.20, length: 2.25, chamferRadius: 0.05)
        hull.materials = [hullMat]
        let hN = SCNNode(geometry: hull)
        hN.position = SCNVector3(0, 0.15, 0)
        ship.addChildNode(hN)

        let prow = SCNCone(topRadius: 0.02, bottomRadius: 0.30, height: 0.52)
        prow.materials = [hullMat]
        let pN = SCNNode(geometry: prow)
        pN.eulerAngles.x = .pi / 2
        pN.scale = SCNVector3(0.96, 1.0, 0.55)
        pN.position = SCNVector3(0, 0.15, 1.28)
        ship.addChildNode(pN)

        // Stacked colorful intermodal TEU shipping containers
        let containerColors = [hex("#d94e3b"), hex("#20a4c8"), hex("#e6a832"), hex("#3a8c5c")]
        for (idx, cz) in stride(from: -0.45, through: 0.75, by: 0.38).enumerated() {
            for cx: CGFloat in [-0.14, 0.14] {
                let stack = SCNBox(width: 0.22, height: 0.22, length: 0.33, chamferRadius: 0.01)
                stack.materials = [mat(containerColors[(idx + (cx > 0 ? 1 : 0)) % containerColors.count], roughness: 0.55)]
                let sN = SCNNode(geometry: stack)
                sN.position = SCNVector3(cx, 0.34, cz)
                ship.addChildNode(sN)
            }
        }

        // Aft white navigation superstructure
        let bridge = SCNBox(width: 0.48, height: 0.38, length: 0.34, chamferRadius: 0.03)
        bridge.materials = [whiteBridge]
        let brN = SCNNode(geometry: bridge)
        brN.name = "nightLit"
        brN.position = SCNVector3(0, 0.42, -0.82)
        ship.addChildNode(brN)

        for side: CGFloat in [-1, 1] {
            let wake = SCNBox(width: 0.08, height: 0.015, length: 1.05, chamferRadius: 0.02)
            wake.materials = [wakeMat]
            let wkN = SCNNode(geometry: wake)
            wkN.position = SCNVector3(side * 0.22, 0.01, -1.55)
            wkN.eulerAngles.y = -side * 0.16
            ship.addChildNode(wkN)
        }
        return ship
    }

    private static func buildSemiTruck(trailerColor: NSColor) -> SCNNode {
        let truck = SCNNode()
        let cabMat = mat(NSColor.white, roughness: 0.25, metalness: 0.35)
        let trailerMat = mat(trailerColor, roughness: 0.38, metalness: 0.2)
        let glassMat = mat(hex("#102236"), roughness: 0.1, metalness: 0.85)
        let wheelMat = mat(NSColor(calibratedWhite: 0.10, alpha: 1), roughness: 0.85)
        let headMat = mat(NSColor.white, emission: hex("#fff5cc"))
        let tailMat = mat(hex("#ff3b30"), emission: hex("#ff3b30"))

        // Tractor cab (+Z)
        let cab = SCNBox(width: 0.21, height: 0.18, length: 0.24, chamferRadius: 0.025)
        cab.materials = [cabMat]
        let cbN = SCNNode(geometry: cab)
        cbN.position = SCNVector3(0, 0.12, 0.32)
        truck.addChildNode(cbN)

        let wind = SCNBox(width: 0.19, height: 0.07, length: 0.05, chamferRadius: 0.01)
        wind.materials = [glassMat]
        let wN = SCNNode(geometry: wind)
        wN.position = SCNVector3(0, 0.15, 0.43)
        truck.addChildNode(wN)

        // Long freight trailer (-Z)
        let trailer = SCNBox(width: 0.22, height: 0.21, length: 0.62, chamferRadius: 0.015)
        trailer.materials = [trailerMat]
        let trN = SCNNode(geometry: trailer)
        trN.position = SCNVector3(0, 0.145, -0.14)
        truck.addChildNode(trN)

        for sx: CGFloat in [-0.105, 0.105] {
            for sz: CGFloat in [-0.34, -0.22, 0.16, 0.34] {
                let wh = SCNCylinder(radius: 0.04, height: 0.028)
                wh.materials = [wheelMat]
                let whN = SCNNode(geometry: wh)
                whN.eulerAngles.z = .pi / 2
                whN.position = SCNVector3(sx, 0.04, sz)
                truck.addChildNode(whN)
            }
            let hl = SCNSphere(radius: 0.016)
            hl.materials = [headMat]
            let hN = SCNNode(geometry: hl)
            hN.position = SCNVector3(sx * 0.65, 0.08, 0.44)
            truck.addChildNode(hN)

            let tl = SCNSphere(radius: 0.015)
            tl.materials = [tailMat]
            let tN = SCNNode(geometry: tl)
            tN.position = SCNVector3(sx * 0.65, 0.08, -0.45)
            truck.addChildNode(tN)
        }
        return truck
    }

    private static func makeMist(color: NSColor, rate: CGFloat, speed: CGFloat) -> SCNParticleSystem {
        let ps = SCNParticleSystem()
        ps.particleImage = TextureFactory.softRadialParticle()
        ps.birthRate = rate
        ps.particleLifeSpan = 1.1
        ps.particleSize = 0.16
        ps.particleColor = color
        ps.particleVelocity = speed
        ps.spreadingAngle = 36
        ps.emitterShape = SCNSphere(radius: 0.35)
        ps.emittingDirection = SCNVector3(0, 1, 0)
        ps.blendMode = .additive
        return ps
    }

    private static func makeSnowfall(radius: CGFloat, rate: CGFloat) -> SCNParticleSystem {
        let ps = SCNParticleSystem()
        ps.particleImage = TextureFactory.softRadialParticle()
        ps.birthRate = rate
        ps.particleLifeSpan = 3.4
        ps.particleSize = 0.065
        ps.particleSizeVariation = 0.025
        ps.particleColor = NSColor(calibratedRed: 0.95, green: 0.98, blue: 1.0, alpha: 0.85)
        ps.particleVelocity = 1.35
        ps.particleVelocityVariation = 0.35
        ps.spreadingAngle = 18
        ps.emitterShape = SCNBox(width: radius * 2, height: 0.3, length: radius * 1.6, chamferRadius: 0)
        ps.emittingDirection = SCNVector3(0.12, -1.0, 0.08)
        ps.blendMode = .alpha
        return ps
    }

    private static func prismRoof(width: CGFloat, height: CGFloat, length: CGFloat, material: SCNMaterial) -> SCNNode {
        let path = NSBezierPath()
        path.move(to: NSPoint(x: -length / 2, y: 0))
        path.line(to: NSPoint(x: length / 2, y: 0))
        path.line(to: NSPoint(x: 0, y: height))
        path.close()
        let shape = SCNShape(path: path, extrusionDepth: width)
        shape.materials = [material]
        let n = SCNNode(geometry: shape)
        n.eulerAngles.y = .pi / 2
        return n
    }

    // MARK: - Minimal, Sleek 3D Sight Pins & Invisible Click Targets
    private static func buildSightBeacons(in root: SCNNode) {
        let hitMat = SCNMaterial()
        hitMat.colorBufferWriteMask = []
        hitMat.writesToDepthBuffer = false

        for s in WaikikiData.sights {
            // Invisible click target so every landmark remains effortlessly clickable even when its sign is hidden
            let hitSphere = SCNSphere(radius: 1.05)
            hitSphere.segmentCount = 8
            hitSphere.materials = [hitMat]
            let hitNode = SCNNode(geometry: hitSphere)
            hitNode.name = "sight:\(s.id)"
            hitNode.position = SCNVector3(CGFloat(s.x), max(0.9, CGFloat(s.y) * 0.5), CGFloat(s.z))
            root.addChildNode(hitNode)

            // Compact, understated pinpoint crystal (shown only for active selection, route stops, or filtered category)
            let b = SCNNode()
            b.name = "beacon:\(s.id)"
            b.position = SCNVector3(CGFloat(s.x), CGFloat(s.y), CGFloat(s.z))

            let col = hex(s.accentHex)
            let gem = SCNPyramid(width: 0.22, height: 0.28, length: 0.22)
            gem.materials = [mat(col, roughness: 0.16, metalness: 0.55, emission: col, transparency: 0.90)]

            let top = SCNNode(geometry: gem)
            top.name = "sight:\(s.id)"
            top.position = SCNVector3(0, 0.12, 0)
            b.addChildNode(top)

            let bot = SCNNode(geometry: gem)
            bot.name = "sight:\(s.id)"
            bot.eulerAngles.x = .pi
            bot.position = SCNVector3(0, 0.12, 0)
            b.addChildNode(bot)

            b.runAction(SCNAction.repeatForever(SCNAction.sequence([
                SCNAction.moveBy(x: 0, y: 0.14, z: 0, duration: 1.45),
                SCNAction.moveBy(x: 0, y: -0.14, z: 0, duration: 1.45)
            ])))
            b.runAction(SCNAction.repeatForever(SCNAction.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 8.5)))
            root.addChildNode(b)
        }
    }

    // MARK: - Sleek Golden 3D User Trip Route Arc across the Continent
    static func rebuildUserRoute(in scene: SCNScene, stops: [WaikikiSight]) {
        guard let routeNode = scene.rootNode.childNode(withName: "userRouteGroup", recursively: true) else { return }
        routeNode.childNodes.forEach { $0.removeFromParentNode() }
        guard stops.count >= 2 else { return }

        let gold = hex("#ffd166")
        let dashMat = mat(gold, roughness: 0.18, emission: gold, transparency: 0.78)
        let pulseMat = mat(NSColor.white, roughness: 0.1, emission: gold)

        for i in 0..<(stops.count - 1) {
            let a = stops[i]
            let b = stops[i + 1]
            let start = SCNVector3(CGFloat(a.x), max(1.1, CGFloat(a.y) * 0.42), CGFloat(a.z))
            let end = SCNVector3(CGFloat(b.x), max(1.1, CGFloat(b.y) * 0.42), CGFloat(b.z))
            let dist = hypot(end.x - start.x, end.z - start.z)
            let arcH = min(11.0, max(1.0, dist * 0.16))
            let steps = max(18, min(44, Int(dist * 0.7)))

            var pts: [SCNVector3] = []
            for s in 0...steps {
                let t = CGFloat(s) / CGFloat(steps)
                let x = start.x + (end.x - start.x) * t
                let z = start.z + (end.z - start.z) * t
                let y = start.y + (end.y - start.y) * t + sin(t * .pi) * arcH
                pts.append(SCNVector3(x, y, z))
            }

            // Slender dashed golden arc instead of large spheres
            for s in stride(from: 0, to: pts.count - 1, by: 2) {
                let p0 = pts[s]
                let p1 = pts[s + 1]
                let dx = p1.x - p0.x
                let dy = p1.y - p0.y
                let dz = p1.z - p0.z
                let segLen = sqrt(dx * dx + dy * dy + dz * dz)
                let seg = SCNBox(width: 0.075, height: 0.045, length: segLen * 0.78, chamferRadius: 0.02)
                seg.materials = [dashMat]
                let sn = SCNNode(geometry: seg)
                sn.position = SCNVector3((p0.x + p1.x) * 0.5, (p0.y + p1.y) * 0.5, (p0.z + p1.z) * 0.5)
                sn.eulerAngles = SCNVector3(-atan2(dy, max(0.001, hypot(dx, dz))), atan2(dx, dz), 0)
                routeNode.addChildNode(sn)
            }

            let traveler = SCNSphere(radius: 0.14)
            traveler.materials = [pulseMat]
            let trN = SCNNode(geometry: traveler)
            trN.position = start
            var seq: [SCNAction] = []
            let dt = 2.4 / Double(steps)
            for p in pts.dropFirst() {
                seq.append(SCNAction.move(to: p, duration: dt))
            }
            seq.append(SCNAction.move(to: start, duration: 0))
            trN.runAction(SCNAction.repeatForever(SCNAction.sequence(seq)))
            routeNode.addChildNode(trN)
        }
    }
}
