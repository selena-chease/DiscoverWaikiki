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
        buildExtrudedGeography(in: root)
        buildRivers(in: root)
        buildNovaAureliaMetropolis(in: root)
        buildCaribbeanLandmarks(in: root, season: season)
        buildSouthAmericaLandmarks(in: root, season: season)
        buildTransitNetworks(in: root)
        buildSightBeacons(in: root)

        let userRoute = SCNNode()
        userRoute.name = "userRouteGroup"
        root.addChildNode(userRoute)

        applyTimeOfDay(to: scene, hour: isNight ? 21.5 : 13.5)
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

        // Modulate city night window glow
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

    // MARK: - Vast Animated Ocean
    private static func buildOcean(in root: SCNNode) {
        let waveTex = TextureFactory.oceanWaves(night: true)
        let oceanMat = mat(waveTex, roughness: 0.14, metalness: 0.36, emission: hex("#052036"), wrap: true)
        oceanMat.diffuse.contentsTransform = SCNMatrix4MakeScale(34, 34, 1)

        let anim = CABasicAnimation(keyPath: "contentsTransform")
        anim.fromValue = NSValue(caTransform3D: CATransform3DMakeScale(34, 34, 1))
        var dst = CATransform3DMakeScale(34, 34, 1)
        dst = CATransform3DTranslate(dst, 1.0, 0.5, 0)
        anim.toValue = NSValue(caTransform3D: dst)
        anim.duration = 32
        anim.repeatCount = .infinity
        oceanMat.diffuse.addAnimation(anim, forKey: "waveScroll")

        let sea = SCNBox(width: 420, height: 0.5, length: 420, chamferRadius: 0)
        sea.materials = [oceanMat]
        let seaNode = SCNNode(geometry: sea)
        seaNode.position = SCNVector3(0, -0.26, 0)
        root.addChildNode(seaNode)
    }

    // MARK: - Real-Scale Extruded Coastlines (128 Polygons across 32 Regions!)
    private static func buildExtrudedGeography(in root: SCNNode) {
        let geoGroup = SCNNode()
        geoGroup.name = "geographyGroup"

        let caribTop = mat(TextureFactory.terrainCanopy(key: "carib", base: hex("#2d734b"), highlight: hex("#57ad72")), roughness: 0.80, wrap: true)
        let amazonTop = mat(TextureFactory.terrainCanopy(key: "amz", base: hex("#1d5934"), highlight: hex("#3d8c53")), roughness: 0.84, wrap: true)
        let brazilTop = mat(TextureFactory.terrainCanopy(key: "brz", base: hex("#5b6e38"), highlight: hex("#a68e42")), roughness: 0.82, wrap: true)
        let floridaTop = mat(NSColor(calibratedRed: 0.36, green: 0.46, blue: 0.50, alpha: 1), roughness: 0.82)

        let beachCliff = mat(NSColor(calibratedRed: 0.86, green: 0.78, blue: 0.63, alpha: 1), roughness: 0.86)
        let reefShelfMat = mat(hex("#1ea4b8"), roughness: 0.16, metalness: 0.2, emission: hex("#0c4f5e"), transparency: 0.52)

        for reg in GeographyData.regions {
            let topMat: SCNMaterial
            switch reg.provinceKey {
            case "waikiki": topMat = caribTop
            case "amazonia": topMat = amazonTop
            case "brazilia": topMat = brazilTop
            default: topMat = floridaTop
            }

            let path = NSBezierPath()
            for loop in reg.loops where loop.count >= 3 {
                path.move(to: NSPoint(x: loop[0].0, y: -loop[0].1))
                for pt in loop.dropFirst() {
                    path.line(to: NSPoint(x: pt.0, y: -pt.1))
                }
                path.close()
            }

            let h = reg.elevation
            let shape = SCNShape(path: path, extrusionDepth: h)
            shape.chamferRadius = min(0.10, h * 0.22)
            // SCNShape materials: [front(top), back(bottom), side, chamfer]
            shape.materials = [topMat, beachCliff, beachCliff, beachCliff]

            let node = SCNNode(geometry: shape)
            node.eulerAngles.x = -.pi / 2
            node.position = SCNVector3(0, h / 2.0, 0)
            geoGroup.addChildNode(node)

            // Add glowing turquoise shallow reef halo around Caribbean islands
            if reg.provinceKey == "waikiki" {
                let reefShape = SCNShape(path: path, extrusionDepth: 0.08)
                reefShape.materials = [reefShelfMat]
                let rn = SCNNode(geometry: reefShape)
                rn.eulerAngles.x = -.pi / 2
                rn.position = SCNVector3(0, 0.02, 0)
                geoGroup.addChildNode(rn)
            }
        }

        root.addChildNode(geoGroup)
    }

    // MARK: - Major 3D River Systems (Amazon, Rio Negro, Encontro Waters, Tocantins, Paraná)
    private static func buildRivers(in root: SCNNode) {
        let amazonBlue = mat(hex("#1b8eb0"), roughness: 0.12, metalness: 0.35, emission: hex("#0d4e63"))
        let rioNegroDark = mat(hex("#0b324a"), roughness: 0.10, metalness: 0.45, emission: hex("#072236"))

        // Main Amazon / Solimões Trunk (Western Basin -> Manaus -> Santarém -> Delta)
        addRiverSpline(in: root, points: [
            (-36, 4.5), (-26, 3.2), (-14.5, 1.9), (-5.0, 1.2), (2.5, 0.4), (9.5, -3.5), (15.5, -6.5)
        ], width: 1.35, y: 0.56, material: amazonBlue)

        // Ink-black Rio Negro meeting at Manaus (Encontro Waters!)
        addRiverSpline(in: root, points: [
            (-26, -10.5), (-21, -5.0), (-17.5, -1.2), (-14.5, 1.7)
        ], width: 0.95, y: 0.57, material: rioNegroDark)

        // Madeira & Tapajós & Tocantins tributaries
        addRiverSpline(in: root, points: [(-22.3, 18.6), (-18.0, 10.0), (-12.5, 2.0)], width: 0.65, y: 0.60, material: amazonBlue)
        addRiverSpline(in: root, points: [(15.5, 22.0), (16.2, 8.0), (16.9, -4.8)], width: 0.72, y: 0.62, material: amazonBlue)

        // Southern Paraná -> Rio Esmeralda Cataracts
        addRiverSpline(in: root, points: [(14.0, 46.0), (9.5, 54.5), (4.7, 62.9), (1.5, 70.0)], width: 0.75, y: 0.74, material: amazonBlue)
    }

    private static func addRiverSpline(in root: SCNNode, points: [(CGFloat, CGFloat)], width: CGFloat, y: CGFloat, material: SCNMaterial) {
        guard points.count >= 2 else { return }
        for i in 0..<(points.count - 1) {
            let p1 = points[i]
            let p2 = points[i + 1]
            let dx = p2.0 - p1.0
            let dz = p2.1 - p1.1
            let len = hypot(dx, dz) + width * 0.4
            let seg = SCNBox(width: width, height: 0.08, length: len, chamferRadius: width * 0.35)
            seg.materials = [material]
            let n = SCNNode(geometry: seg)
            n.position = SCNVector3((p1.0 + p2.0) / 2, y, (p1.1 + p2.1) / 2)
            n.eulerAngles.y = atan2(dx, dz)
            root.addChildNode(n)
        }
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
        let rWall = SCNBox(width: 3.8, height: 0.5, length: 0.28, chamferRadius: 0.02)
        rWall.materials = [stoneMat]
        let rwN = SCNNode(geometry: rWall)
        rwN.position = SCNVector3(0, 0.25, -1.25)
        roman.addChildNode(rwN)
        tag(roman, sightID: "roman-quarter")
        root.addChildNode(roman)

        // 8. NOVA AURELIA INTL AIRPORT & ORBITAL SPACEPORT (-22.2, -58.4)
        let air = SCNNode()
        air.position = SCNVector3(-22.2, 0.56, -58.4)
        let rwy = SCNBox(width: 4.4, height: 0.05, length: 0.85, chamferRadius: 0.01)
        rwy.materials = [mat(TextureFactory.runwayAsphalt(), roughness: 0.65)]
        let rwNode = SCNNode(geometry: rwy)
        rwNode.position = SCNVector3(0, 0.03, 0.65)
        air.addChildNode(rwNode)
        let term = SCNBox(width: 2.2, height: 0.45, length: 0.9, chamferRadius: 0.14)
        term.materials = [mat(hex("#d8ecff"), roughness: 0.2, metalness: 0.5, emission: hex("#20a4c8"))]
        let tmN = SCNNode(geometry: term)
        tmN.name = "nightLit"
        tmN.position = SCNVector3(-0.4, 0.24, -0.55)
        air.addChildNode(tmN)
        // Standing Orbital Rocket at Spaceport Pad!
        let rocket = SCNCylinder(radius: 0.12, height: 1.8)
        rocket.materials = [mat(NSColor.white, roughness: 0.25, metalness: 0.4)]
        let rkN = SCNNode(geometry: rocket)
        rkN.position = SCNVector3(1.8, 0.9, -0.6)
        air.addChildNode(rkN)
        let nose = SCNCone(topRadius: 0.01, bottomRadius: 0.12, height: 0.45)
        nose.materials = [goldMetal]
        let nsN = SCNNode(geometry: nose)
        nsN.position = SCNVector3(1.8, 2.02, -0.6)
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
        for (dx, dz, r, h): (CGFloat, CGFloat, CGFloat, CGFloat) in [(-0.9, -0.6, 0.62, 1.9), (0.5, -0.8, 0.72, 2.3), (0.8, 0.7, 0.55, 1.7), (-0.6, 0.8, 0.58, 1.8)] {
            let m = SCNCapsule(capRadius: r, height: h)
            m.materials = [mat(hex("#3b6346"), roughness: 0.85)]
            let mn = SCNNode(geometry: m)
            mn.position = SCNVector3(dx, h * 0.42, dz)
            vin.addChildNode(mn)
        }
        tag(vin, sightID: "vinales-mogotes")
        root.addChildNode(vin)

        // El Nicho Travertine Cascades (-14.5, -55.8)
        let nicho = SCNNode()
        nicho.position = SCNVector3(-14.5, 0.56, -55.8)
        for step in 0..<3 {
            let mtn = SCNCylinder(radius: 1.4 - CGFloat(step) * 0.35, height: 0.45)
            mtn.materials = [mat(hex("#2f6b47"), roughness: 0.8)]
            let mn = SCNNode(geometry: mtn)
            mn.position = SCNVector3(0, CGFloat(step) * 0.42 + 0.22, 0)
            nicho.addChildNode(mn)
            let pool = SCNCylinder(radius: 0.55 - CGFloat(step) * 0.1, height: 0.08)
            pool.materials = [mat(hex("#20a4c8"), emission: hex("#20a4c8"))]
            let pn = SCNNode(geometry: pool)
            pn.position = SCNVector3(0.45, CGFloat(step) * 0.42 + 0.44, 0.35)
            nicho.addChildNode(pn)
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
        let snowFac: CGFloat = season == .summer ? 0.66 : 0.48
        for (px, pz, pr, ph): (CGFloat, CGFloat, CGFloat, CGFloat) in [(0, 0, 2.3, 4.3), (-1.6, 0.9, 1.6, 2.9), (1.5, 0.6, 1.5, 2.7)] {
            let mtn = SCNCone(topRadius: 0.12, bottomRadius: pr, height: ph)
            mtn.materials = [mat(hex("#425466"), roughness: 0.78)]
            let mn = SCNNode(geometry: mtn)
            mn.position = SCNVector3(px, ph / 2, pz)
            haiti.addChildNode(mn)
            let cap = SCNCone(topRadius: 0.05, bottomRadius: pr * snowFac, height: ph * snowFac)
            cap.materials = [snowMat]
            let cn = SCNNode(geometry: cap)
            cn.position = SCNVector3(px, ph * (1.0 - snowFac * 0.5), pz)
            haiti.addChildNode(cn)
        }
        // Moving 3S Gondola
        let gCab = SCNBox(width: 0.34, height: 0.24, length: 0.24, chamferRadius: 0.05)
        gCab.materials = [goldMetal]
        let gcN = SCNNode(geometry: gCab)
        gcN.position = SCNVector3(-1.8, 0.5, 1.8)
        gcN.runAction(SCNAction.repeatForever(SCNAction.sequence([
            SCNAction.move(to: SCNVector3(0, 3.9, 0.1), duration: 3.4),
            SCNAction.wait(duration: 0.5),
            SCNAction.move(to: SCNVector3(-1.8, 0.5, 1.8), duration: 3.4),
            SCNAction.wait(duration: 0.5)
        ])))
        haiti.addChildNode(gcN)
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

        // 4. LENÇÓIS QUARTZ DUNE LAGOONS (28.5, -1.5)
        let dunes = SCNNode()
        dunes.position = SCNVector3(28.5, 0.52, -1.5)
        let whiteSand = mat(NSColor(calibratedRed: 0.96, green: 0.94, blue: 0.89, alpha: 1), roughness: 0.82)
        for (dx, dz) in [(-1.2, -0.6), (0.5, 0.6), (1.4, -0.5), (-0.8, 0.9)] {
            let r = SCNSphere(radius: 1.05)
            r.materials = [whiteSand]
            let rn = SCNNode(geometry: r)
            rn.scale = SCNVector3(1.2, 0.35, 0.75)
            rn.position = SCNVector3(dx, 0.16, dz)
            dunes.addChildNode(rn)
        }
        for (lx, lz) in [(-0.3, -0.2), (0.9, 0.4), (-1.3, 0.4)] {
            let p = SCNCylinder(radius: 0.55, height: 0.07)
            p.materials = [mat(hex("#20a4c8"), emission: hex("#20a4c8"))]
            let pn = SCNNode(geometry: p)
            pn.position = SCNVector3(lx, 0.18, lz)
            dunes.addChildNode(pn)
        }
        tag(dunes, sightID: "lencois-dunes")
        root.addChildNode(dunes)

        // 5. PANTANAL IMPERIAL WETLAND (-4.2, 34.5)
        let pant = SCNNode()
        pant.position = SCNVector3(-4.2, 0.64, 34.5)
        for (px, pz, pr): (CGFloat, CGFloat, CGFloat) in [(0, 0, 1.8), (1.7, 0.9, 1.1), (-1.5, -0.8, 1.2)] {
            let lag = SCNCylinder(radius: pr, height: 0.07)
            lag.materials = [mat(hex("#2a8c83"), roughness: 0.12, emission: hex("#1a5e58"))]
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

        // 7. BRASÍLIA MODERNIST CIVIC AXIS (19.9, 35.1) — Twin Towers + Dome & Bowl!
        let bsb = SCNNode()
        bsb.position = SCNVector3(19.9, 0.76, 35.1)
        let deck = SCNBox(width: 3.4, height: 0.18, length: 1.6, chamferRadius: 0.04)
        deck.materials = [mat(NSColor.white, roughness: 0.35)]
        let dkN = SCNNode(geometry: deck)
        dkN.position = SCNVector3(0, 0.1, 0)
        bsb.addChildNode(dkN)
        for dx: CGFloat in [-0.26, 0.26] {
            let tw = SCNBox(width: 0.36, height: 2.4, length: 0.55, chamferRadius: 0.03)
            tw.materials = [glassMat]
            let tn = SCNNode(geometry: tw)
            tn.name = "nightLit"
            tn.position = SCNVector3(dx, 1.25, 0)
            bsb.addChildNode(tn)
        }
        let sDome = SCNSphere(radius: 0.52)
        sDome.materials = [mat(NSColor.white, roughness: 0.3)]
        let sdN = SCNNode(geometry: sDome)
        sdN.scale = SCNVector3(1, 0.5, 1)
        sdN.position = SCNVector3(-1.15, 0.2, 0)
        bsb.addChildNode(sdN)
        let bowl = SCNCylinder(radius: 0.55, height: 0.26)
        bowl.materials = [goldMetal]
        let bwN = SCNNode(geometry: bowl)
        bwN.position = SCNVector3(1.15, 0.3, 0)
        bsb.addChildNode(bwN)
        tag(bsb, sightID: "brasilia-cerrado")
        root.addChildNode(bsb)

        // 8. RIO DE JANEIRO, SUGARLOAF & RIO DISNEYLAND (31.1, 56.4)
        let rio = SCNNode()
        rio.position = SCNVector3(31.1, 0.68, 56.4)
        // Sugarloaf rock monolith
        let sugar = SCNCapsule(capRadius: 0.72, height: 2.3)
        sugar.materials = [mat(hex("#4a5763"), roughness: 0.78)]
        let sgN = SCNNode(geometry: sugar)
        sgN.position = SCNVector3(1.6, 0.9, 0.8)
        rio.addChildNode(sgN)
        // Rio Disneyland Fairy-Tale Castle & Rotating Ferris Wheel
        let dCastle = SCNCone(topRadius: 0.02, bottomRadius: 0.55, height: 1.9)
        dCastle.materials = [goldMetal]
        let dcN = SCNNode(geometry: dCastle)
        dcN.position = SCNVector3(-1.2, 0.95, -0.8)
        rio.addChildNode(dcN)
        let wheel = SCNTorus(ringRadius: 0.85, pipeRadius: 0.06)
        wheel.materials = [mat(hex("#20a4c8"), emission: hex("#20a4c8"))]
        let whN = SCNNode(geometry: wheel)
        whN.position = SCNVector3(-0.1, 1.05, -1.1)
        whN.eulerAngles.x = .pi / 2
        whN.runAction(SCNAction.repeatForever(SCNAction.rotateBy(x: 0, y: 0, z: .pi * 2, duration: 10)))
        rio.addChildNode(whN)
        tag(rio, sightID: "rio-disneyland")
        root.addChildNode(rio)

        // 9. SÃO PAULO MEGACITY SKYLINE (18.6, 56.9)
        let sp = SCNNode()
        sp.position = SCNVector3(18.6, 0.74, 56.9)
        let spTowers: [(CGFloat, CGFloat, CGFloat)] = [
            (-1.1, -0.6, 2.2), (-0.3, -0.8, 3.1), (0.6, -0.5, 2.6),
            (-0.8, 0.4, 2.5), (0.1, 0.2, 3.6), (1.0, 0.5, 2.1), (0.3, 1.1, 1.8)
        ]
        for t in spTowers {
            let b = SCNBox(width: 0.62, height: t.2, length: 0.62, chamferRadius: 0.04)
            b.materials = [glassMat]
            let bn = SCNNode(geometry: b)
            bn.name = "nightLit"
            bn.position = SCNVector3(t.0, t.2 / 2, t.1)
            sp.addChildNode(bn)
        }
        tag(sp, sightID: "sao-paulo")
        root.addChildNode(sp)

        // 10. RIO ESMERALDA GRAND CATARACTS (4.7, 62.9)
        let falls = SCNNode()
        falls.position = SCNVector3(4.7, 0.72, 62.9)
        let basalt = mat(hex("#282e36"), roughness: 0.78)
        let cliff = SCNBox(width: 3.4, height: 2.0, length: 1.5, chamferRadius: 0.14)
        cliff.materials = [basalt]
        let clN = SCNNode(geometry: cliff)
        clN.position = SCNVector3(0, 1.0, -0.8)
        falls.addChildNode(clN)
        for fx: CGFloat in [-0.8, -0.1, 0.6] {
            let st = SCNBox(width: 0.45, height: 2.05, length: 0.12, chamferRadius: 0.04)
            st.materials = [mat(hex("#d8f4ff"), emission: hex("#6ba4d9"), transparency: 0.88)]
            let sn = SCNNode(geometry: st)
            sn.position = SCNVector3(fx, 1.02, -0.02)
            falls.addChildNode(sn)
        }
        let mist = SCNNode()
        mist.position = SCNVector3(0, 0.2, 0.4)
        mist.addParticleSystem(makeMist(color: hex("#d6f5ff"), rate: 20, speed: 0.8))
        falls.addChildNode(mist)
        tag(falls, sightID: "esmeralda-falls")
        root.addChildNode(falls)

        // 11. HIGH ANDES / VAL D'AURELIA SKI PARADISE (8.5, 75.5)
        let andes = SCNNode()
        andes.position = SCNVector3(8.5, 0.68, 75.5)
        let snowFac: CGFloat = season == .summer ? 0.68 : 0.48
        for (px, pz, pr, ph): (CGFloat, CGFloat, CGFloat, CGFloat) in [(0, 0, 2.9, 5.2), (-2.2, 0.8, 2.1, 3.7), (2.0, 0.9, 2.0, 3.5)] {
            let mtn = SCNCone(topRadius: 0.14, bottomRadius: pr, height: ph)
            mtn.materials = [mat(hex("#3e4c5e"), roughness: 0.78)]
            let mn = SCNNode(geometry: mtn)
            mn.position = SCNVector3(px, ph / 2, pz)
            andes.addChildNode(mn)
            let cap = SCNCone(topRadius: 0.05, bottomRadius: pr * snowFac, height: ph * snowFac)
            cap.materials = [snowMat]
            let cn = SCNNode(geometry: cap)
            cn.position = SCNVector3(px, ph * (1.0 - snowFac * 0.5), pz)
            andes.addChildNode(cn)
        }
        let palace = SCNBox(width: 1.2, height: 0.65, length: 0.8, chamferRadius: 0.05)
        palace.materials = [goldMetal]
        let plN = SCNNode(geometry: palace)
        plN.position = SCNVector3(-1.3, 0.35, 2.3)
        andes.addChildNode(plN)
        let gCab = SCNBox(width: 0.36, height: 0.26, length: 0.26, chamferRadius: 0.05)
        gCab.materials = [goldMetal]
        let gcN = SCNNode(geometry: gCab)
        gcN.position = SCNVector3(-1.3, 0.8, 2.1)
        gcN.runAction(SCNAction.repeatForever(SCNAction.sequence([
            SCNAction.move(to: SCNVector3(0, 4.5, 0), duration: 3.6),
            SCNAction.wait(duration: 0.5),
            SCNAction.move(to: SCNVector3(-1.3, 0.8, 2.1), duration: 3.6),
            SCNAction.wait(duration: 0.5)
        ])))
        andes.addChildNode(gcN)
        tag(andes, sightID: "andes-val-daurelia")
        root.addChildNode(andes)
    }

    // MARK: - Live Continental Multi-Modal Transit Corridors
    private static func buildTransitNetworks(in root: SCNNode) {
        // 1. AVIATION (High-Altitude Flight Corridors across the Continent!)
        let air = SCNNode()
        air.name = "layer_\(TransitLayer.aviation.rawValue)"
        addVehicleRoute(in: air, points: [(-22.2, 1.2, -58.4), (-14.5, 1.2, 1.7)], arc: 14.0, color: hex("#f5c46e"), vehicle: buildJet(), duration: 7.5)
        addVehicleRoute(in: air, points: [(-22.2, 1.2, -58.4), (34.5, 1.5, -42.5)], arc: 9.0, color: hex("#f5c46e"), vehicle: buildJet(), duration: 6.0)
        addVehicleRoute(in: air, points: [(-14.5, 1.2, 1.7), (19.9, 1.4, 35.1)], arc: 10.0, color: hex("#f5c46e"), vehicle: buildJet(), duration: 6.5)
        addVehicleRoute(in: air, points: [(19.9, 1.4, 35.1), (31.1, 1.3, 56.4)], arc: 7.5, color: hex("#f5c46e"), vehicle: buildJet(), duration: 5.2)
        addVehicleRoute(in: air, points: [(-22.2, 1.2, -58.4), (16.9, 1.2, -4.8)], arc: 13.5, color: hex("#f5c46e"), vehicle: buildJet(), duration: 7.8)
        root.addChildNode(air)

        // 2. MARITIME (Caribbean & Atlantic Cruise Ships + River Palaces)
        let sea = SCNNode()
        sea.name = "layer_\(TransitLayer.maritime.rawValue)"
        addVehicleRoute(in: sea, points: [(-28.2, 0.2, -54.0), (-10.0, 0.2, -46.0), (8.6, 0.2, -33.0), (32.0, 0.2, -35.0)], arc: 0.05, color: hex("#88d49e"), vehicle: buildCruiseShip(), duration: 14.0)
        addVehicleRoute(in: sea, points: [(19.0, 0.2, -7.0), (48.0, 0.2, -2.0), (58.0, 0.2, 16.0), (48.0, 0.2, 34.0), (34.0, 0.2, 57.5)], arc: 0.05, color: hex("#88d49e"), vehicle: buildCruiseShip(), duration: 18.0)
        addVehicleRoute(in: sea, points: [(-14.5, 0.65, 1.7), (-2.0, 0.65, 0.8), (15.5, 0.65, -5.2)], arc: 0.04, color: hex("#35c9d6"), vehicle: buildWaterTaxi(), duration: 10.0)
        root.addChildNode(sea)

        // 3. RAIL, UNDERSEA MAGLEV & HYPERLOOP
        let rail = SCNNode()
        rail.name = "layer_\(TransitLayer.rail.rawValue)"
        // Florida-Waikiki Subsea Maglev -> Island Spine (Miami -> Havana -> Nova Aurelia -> Morón -> Santiago)
        addVehicleRoute(in: rail, points: [(-26.6, 0.5, -76.2), (-29.9, 0.3, -71.5), (-31.3, 0.7, -62.9), (-29.9, 0.8, -56.9), (-14.5, 0.8, -55.8), (5.3, 0.8, -41.4)], arc: 0.05, color: hex("#20a4c8"), vehicle: buildMaglev(color: hex("#20a4c8")), duration: 9.0)
        // Nova Aurelia Public Hyperloop (Sky City <-> Mega Pyramid <-> Airport)
        addVehicleRoute(in: rail, points: [(-29.9, 0.95, -56.9), (-26.8, 0.95, -60.0), (-22.2, 0.95, -58.4)], arc: 0.08, color: hex("#f5c46e"), vehicle: buildMaglev(color: hex("#f5c46e")), duration: 3.2)
        // Brazilia High-Speed Maglev Spine (Brasília -> São Paulo -> Rio -> Esmeralda -> Andes)
        addVehicleRoute(in: rail, points: [(19.9, 0.9, 35.1), (18.6, 0.9, 56.9), (31.1, 0.9, 56.4)], arc: 0.08, color: hex("#20a4c8"), vehicle: buildMaglev(color: hex("#20a4c8")), duration: 7.5)
        addVehicleRoute(in: rail, points: [(18.6, 0.9, 56.9), (4.7, 0.9, 62.9), (8.5, 0.9, 75.5)], arc: 0.08, color: hex("#6ba4d9"), vehicle: buildMaglev(color: hex("#6ba4d9")), duration: 6.5)
        root.addChildNode(rail)

        // 4. WITHIN-CITY METRO, SUBSEA LAGOON RAIL & ISLAND CABLE CARS
        let city = SCNNode()
        city.name = "layer_\(TransitLayer.urban.rawValue)"
        addVehicleRoute(in: city, points: [(-35.8, 0.78, -60.8), (-33.6, 0.78, -62.9), (-31.1, 0.78, -62.4), (-29.9, 0.78, -56.9), (-32.6, 0.35, -52.4), (-25.8, 0.35, -51.8)], arc: 0.05, color: hex("#b8d7f2"), vehicle: buildWaterTaxi(), duration: 6.8)
        root.addChildNode(city)
    }

    private static func addVehicleRoute(
        in parent: SCNNode,
        points: [(CGFloat, CGFloat, CGFloat)],
        arc: CGFloat,
        color: NSColor,
        vehicle: SCNNode,
        duration: TimeInterval
    ) {
        guard points.count >= 2 else { return }
        var sampled: [SCNVector3] = []
        let subSteps = max(10, 26 / (points.count - 1))

        for seg in 0..<(points.count - 1) {
            let a = points[seg]
            let b = points[seg + 1]
            for s in 0...subSteps {
                if seg > 0 && s == 0 { continue }
                let t = CGFloat(s) / CGFloat(subSteps)
                let x = a.0 + (b.0 - a.0) * t
                let z = a.2 + (b.2 - a.2) * t
                let y = a.1 + (b.1 - a.1) * t + sin(t * .pi) * arc
                sampled.append(SCNVector3(x, y, z))
            }
        }

        let beadMat = mat(color, roughness: 0.2, emission: color, transparency: 0.65)
        for (idx, pt) in sampled.enumerated() where idx % 2 == 0 {
            let dot = SCNSphere(radius: arc > 1.0 ? 0.14 : 0.11)
            dot.materials = [beadMat]
            let dn = SCNNode(geometry: dot)
            dn.position = pt
            parent.addChildNode(dn)
        }

        guard let first = sampled.first else { return }
        vehicle.position = first
        var acts: [SCNAction] = []
        let dt = duration / Double(max(1, sampled.count - 1))
        for i in 1..<sampled.count {
            let p0 = sampled[i - 1]
            let p1 = sampled[i]
            let yaw = atan2(p1.x - p0.x, p1.z - p0.z)
            acts.append(SCNAction.group([
                SCNAction.move(to: p1, duration: dt),
                SCNAction.rotateTo(x: 0, y: yaw, z: 0, duration: dt, usesShortestUnitArc: true)
            ]))
        }
        acts.append(SCNAction.move(to: first, duration: 0))
        vehicle.runAction(SCNAction.repeatForever(SCNAction.sequence(acts)))
        parent.addChildNode(vehicle)
    }

    // MARK: - Vehicles & Particles
    private static func buildJet() -> SCNNode {
        let jet = SCNNode()
        let body = SCNCapsule(capRadius: 0.16, height: 1.35)
        body.materials = [mat(NSColor.white, roughness: 0.2, metalness: 0.4, emission: hex("#f5c46e"))]
        let bN = SCNNode(geometry: body)
        bN.eulerAngles.x = .pi / 2
        jet.addChildNode(bN)
        let wing = SCNBox(width: 1.45, height: 0.05, length: 0.34, chamferRadius: 0.02)
        wing.materials = [mat(hex("#d8ecff"), roughness: 0.2, metalness: 0.6)]
        jet.addChildNode(SCNNode(geometry: wing))
        let tail = SCNBox(width: 0.06, height: 0.38, length: 0.28, chamferRadius: 0.01)
        tail.materials = [mat(hex("#20a4c8"), emission: hex("#20a4c8"))]
        let tN = SCNNode(geometry: tail)
        tN.position = SCNVector3(0, 0.20, -0.50)
        jet.addChildNode(tN)
        return jet
    }

    private static func buildCruiseShip() -> SCNNode {
        let ship = SCNNode()
        let hull = SCNBox(width: 0.55, height: 0.24, length: 1.95, chamferRadius: 0.10)
        hull.materials = [mat(hex("#0c294a"), roughness: 0.35)]
        ship.addChildNode(SCNNode(geometry: hull))
        let deck = SCNBox(width: 0.46, height: 0.28, length: 1.55, chamferRadius: 0.08)
        deck.materials = [mat(NSColor.white, roughness: 0.22, emission: hex("#705c3c"))]
        let dN = SCNNode(geometry: deck)
        dN.name = "nightLit"
        dN.position = SCNVector3(0, 0.22, -0.05)
        ship.addChildNode(dN)
        let funnel = SCNCylinder(radius: 0.11, height: 0.28)
        funnel.materials = [mat(hex("#c28a29"), emission: hex("#c28a29"))]
        let fN = SCNNode(geometry: funnel)
        fN.position = SCNVector3(0, 0.44, -0.3)
        ship.addChildNode(fN)
        return ship
    }

    private static func buildWaterTaxi() -> SCNNode {
        let n = SCNNode()
        let b = SCNBox(width: 0.28, height: 0.14, length: 0.72, chamferRadius: 0.06)
        b.materials = [mat(NSColor.white, emission: hex("#20a4c8"))]
        n.addChildNode(SCNNode(geometry: b))
        return n
    }

    private static func buildMaglev(color: NSColor) -> SCNNode {
        let n = SCNNode()
        let b = SCNCapsule(capRadius: 0.14, height: 1.15)
        b.materials = [mat(NSColor.white, roughness: 0.15, metalness: 0.7, emission: color)]
        let bn = SCNNode(geometry: b)
        bn.eulerAngles.x = .pi / 2
        n.addChildNode(bn)
        return n
    }

    private static func makeMist(color: NSColor, rate: CGFloat, speed: CGFloat) -> SCNParticleSystem {
        let ps = SCNParticleSystem()
        ps.birthRate = rate
        ps.particleLifeSpan = 1.0
        ps.particleSize = 0.11
        ps.particleColor = color
        ps.particleVelocity = speed
        ps.spreadingAngle = 36
        ps.emitterShape = SCNSphere(radius: 0.35)
        ps.emittingDirection = SCNVector3(0, 1, 0)
        ps.blendMode = .additive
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

    // MARK: - Interactive 3D Crystal Sight Beacons
    private static func buildSightBeacons(in root: SCNNode) {
        for s in WaikikiData.sights {
            let b = SCNNode()
            b.name = "beacon:\(s.id)"
            b.position = SCNVector3(CGFloat(s.x), CGFloat(s.y), CGFloat(s.z))

            let col = hex(s.accentHex)
            let gem = SCNPyramid(width: 0.56, height: 0.68, length: 0.56)
            gem.materials = [mat(col, roughness: 0.14, metalness: 0.65, emission: col)]

            let top = SCNNode(geometry: gem)
            top.name = "sight:\(s.id)"
            top.position = SCNVector3(0, 0.25, 0)
            b.addChildNode(top)

            let bot = SCNNode(geometry: gem)
            bot.name = "sight:\(s.id)"
            bot.eulerAngles.x = .pi
            bot.position = SCNVector3(0, 0.25, 0)
            b.addChildNode(bot)

            let halo = SCNTorus(ringRadius: 0.65, pipeRadius: 0.05)
            halo.materials = [mat(NSColor.white, emission: col)]
            let hn = SCNNode(geometry: halo)
            hn.name = "sight:\(s.id)"
            hn.position = SCNVector3(0, -0.05, 0)
            b.addChildNode(hn)

            b.runAction(SCNAction.repeatForever(SCNAction.sequence([
                SCNAction.moveBy(x: 0, y: 0.34, z: 0, duration: 1.35),
                SCNAction.moveBy(x: 0, y: -0.34, z: 0, duration: 1.35)
            ])))
            b.runAction(SCNAction.repeatForever(SCNAction.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 7.5)))
            root.addChildNode(b)
        }
    }

    // MARK: - Live Golden 3D User Trip Route Ribbon across the Giant Continent
    static func rebuildUserRoute(in scene: SCNScene, stops: [WaikikiSight]) {
        guard let routeNode = scene.rootNode.childNode(withName: "userRouteGroup", recursively: true) else { return }
        routeNode.childNodes.forEach { $0.removeFromParentNode() }
        guard stops.count >= 2 else { return }

        let gold = hex("#ffd166")
        let beadMat = mat(gold, roughness: 0.15, emission: gold)
        let pulseMat = mat(NSColor.white, roughness: 0.1, emission: gold)

        for i in 0..<(stops.count - 1) {
            let a = stops[i]
            let b = stops[i + 1]
            let start = SCNVector3(CGFloat(a.x), max(1.4, CGFloat(a.y) * 0.45), CGFloat(a.z))
            let end = SCNVector3(CGFloat(b.x), max(1.4, CGFloat(b.y) * 0.45), CGFloat(b.z))
            let dist = hypot(end.x - start.x, end.z - start.z)
            let arcH = min(14.0, max(1.2, dist * 0.18))
            let steps = max(18, min(46, Int(dist * 0.7)))

            var pts: [SCNVector3] = []
            for s in 0...steps {
                let t = CGFloat(s) / CGFloat(steps)
                let x = start.x + (end.x - start.x) * t
                let z = start.z + (end.z - start.z) * t
                let y = start.y + (end.y - start.y) * t + sin(t * .pi) * arcH
                pts.append(SCNVector3(x, y, z))

                let bead = SCNSphere(radius: 0.20)
                bead.materials = [beadMat]
                let bn = SCNNode(geometry: bead)
                bn.position = SCNVector3(x, y, z)
                routeNode.addChildNode(bn)
            }

            let traveler = SCNSphere(radius: 0.42)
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
