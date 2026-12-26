import SwiftUI
import SceneKit
import AppKit
import Metal

@MainActor
enum ScreenshotExporter {
    struct ShotSpec {
        let filename: String
        let season: SeasonKind
        let timeOfDay: Double
        let category: SightCategory
        let showDrawer: Bool
        let selectedSightID: String?
        let itineraryIDs: [String]
        let camX: Float
        let camZ: Float
        let distance: Float
        let pitch: Float
        let yaw: Float
        let simTime: TimeInterval
    }

    static let shots: [ShotSpec] = [
        // 1. Hero Shot: Nova Aurelia Metropolis & Sky City at Lagoon Night
        ShotSpec(
            filename: "01-nova-aurelia-night.png",
            season: .winter,
            timeOfDay: 21.5,
            category: .all,
            showDrawer: true,
            selectedSightID: "sky-city",
            itineraryIDs: [],
            camX: -29.4,
            camZ: -56.6,
            distance: 19.5,
            pitch: -0.56,
            yaw: 0.0,
            simTime: 3.4
        ),
        // 2. Full Continental & Caribbean Flyover at Tropical Noon (Spring Bloom, Collapsed Left Dock)
        ShotSpec(
            filename: "02-continental-overview-day.png",
            season: .spring,
            timeOfDay: 13.4,
            category: .all,
            showDrawer: false,
            selectedSightID: nil,
            itineraryIDs: [],
            camX: 4.0,
            camZ: -3.0,
            distance: 184.0,
            pitch: -0.88,
            yaw: 0.0,
            simTime: 4.6
        ),
        // 3. Brazilia South, Rio Harbor, Golden Autumn Savanna & Multi-Stop Trip Route at Golden Sunset
        ShotSpec(
            filename: "03-rio-brasilia-golden-sunset.png",
            season: .autumn,
            timeOfDay: 18.2,
            category: .all,
            showDrawer: true,
            selectedSightID: "rio-disneyland",
            itineraryIDs: ["brasilia-cerrado", "sao-paulo", "rio-disneyland", "esmeralda-falls"],
            camX: 23.5,
            camZ: 51.5,
            distance: 38.0,
            pitch: -0.58,
            yaw: 0.0,
            simTime: 3.9
        ),
        // 4. Andes Val d'Aurelia Peak Powder & Frosted Southern Highlands in Summer (Austral Winter)
        ShotSpec(
            filename: "04-andes-ski-summer-powder.png",
            season: .summer,
            timeOfDay: 11.2,
            category: .skiAndIslands,
            showDrawer: false,
            selectedSightID: "andes-val-daurelia",
            itineraryIDs: [],
            camX: 9.0,
            camZ: 72.5,
            distance: 23.0,
            pitch: -0.54,
            yaw: 0.0,
            simTime: 4.2
        ),
        // 5. Amazonia Rainforest, Manaus Encontro Waters & Mount Roraima Cloud Mesa
        ShotSpec(
            filename: "05-amazonia-encontro-roraima.png",
            season: .winter,
            timeOfDay: 15.2,
            category: .nature,
            showDrawer: true,
            selectedSightID: "manaus-encontro",
            itineraryIDs: ["aurelia-airport", "mount-roraima", "manaus-encontro", "belem-delta"],
            camX: -14.8,
            camZ: -3.2,
            distance: 34.0,
            pitch: -0.58,
            yaw: 0.0,
            simTime: 5.0
        )
    ]

    static func exportAll(to directoryPath: String) {
        let dirURL = URL(fileURLWithPath: directoryPath, isDirectory: true)
        try? FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true)

        let winSize = CGSize(width: 1360, height: 850)
        let pixelSize = CGSize(width: winSize.width * 2.0, height: winSize.height * 2.0)
        let device = MTLCreateSystemDefaultDevice()

        for shot in shots {
            let state = AppState()
            state.selectedSeason = shot.season
            state.timeOfDay = shot.timeOfDay
            state.selectedCategory = shot.category
            state.showPlannerDrawer = shot.showDrawer
            state.selectedSight = shot.selectedSightID.flatMap { WaikikiData.sight(by: $0) }
            state.itineraryIDs = shot.itineraryIDs
            state.telemetry.update(x: shot.camX, z: shot.camZ, distance: shot.distance, yaw: shot.yaw)

            // Build exact 3D scene for this season & time of day
            let isNight = shot.timeOfDay < 6.2 || shot.timeOfDay > 19.3
            let scene = WaikikiSceneBuilder.buildUnifiedWorld(season: shot.season, isNight: isNight)
            WaikikiSceneBuilder.applyTimeOfDay(to: scene, hour: shot.timeOfDay)
            WaikikiSceneBuilder.rebuildUserRoute(in: scene, stops: state.itinerarySights)

            // Sync crystal beacon highlighting & selection ring
            syncSnapshotBeacons(
                in: scene,
                category: shot.category,
                season: shot.season,
                selected: state.selectedSight,
                routeIDs: Set(shot.itineraryIDs)
            )

            // Exact camera rig matching IsometricSceneView
            let pivotNode = SCNNode()
            pivotNode.position = SCNVector3(CGFloat(shot.camX), 0.8, CGFloat(shot.camZ))
            pivotNode.eulerAngles = SCNVector3(0, CGFloat(shot.yaw), 0)

            let pitchNode = SCNNode()
            pitchNode.eulerAngles = SCNVector3(CGFloat(shot.pitch), 0, 0)

            let cameraNode = SCNNode()
            let cam = SCNCamera()
            cam.usesOrthographicProjection = false
            cam.fieldOfView = 31.0
            cam.zNear = 1.0
            cam.zFar = 520.0
            cameraNode.camera = cam
            cameraNode.position = SCNVector3(0, 0, CGFloat(shot.distance))

            pitchNode.addChildNode(cameraNode)
            pivotNode.addChildNode(pitchNode)
            scene.rootNode.addChildNode(pivotNode)

            // Render Metal 4x-MSAA 3D frame after advancing SCNActions & particles
            let scnRenderer = SCNRenderer(device: device, options: nil)
            scnRenderer.scene = scene
            scnRenderer.pointOfView = cameraNode
            scnRenderer.autoenablesDefaultLighting = false

            let steps = 20
            for s in 0...steps {
                let t = (Double(s) / Double(steps)) * shot.simTime
                scnRenderer.update(atTime: t)
            }
            let sceneImg = scnRenderer.snapshot(atTime: shot.simTime, with: pixelSize, antialiasingMode: .multisampling4X)

            // Composite real SwiftUI ContentView HUD + native macOS traffic lights frame
            let framedView = ZStack(alignment: .topLeading) {
                ContentView(staticSceneImage: sceneImg)
                    .environmentObject(state)
                    .frame(width: winSize.width, height: winSize.height)

                // macOS hiddenTitleBar traffic light controls
                HStack(spacing: 8) {
                    Circle().fill(Color(red: 1.0, green: 0.37, blue: 0.34)).frame(width: 12, height: 12)
                    Circle().fill(Color(red: 1.0, green: 0.74, blue: 0.18)).frame(width: 12, height: 12)
                    Circle().fill(Color(red: 0.16, green: 0.78, blue: 0.25)).frame(width: 12, height: 12)
                }
                .padding(.leading, 20)
                .padding(.top, 18)
            }
            .frame(width: winSize.width, height: winSize.height)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.white.opacity(0.14), lineWidth: 1)
            )

            let hostWindow = NSWindow(
                contentRect: NSRect(origin: NSRect(x: -10000, y: -10000, width: winSize.width, height: winSize.height).origin, size: winSize),
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )
            hostWindow.isOpaque = false
            hostWindow.backgroundColor = .clear
            hostWindow.appearance = NSAppearance(named: .darkAqua)

            let hostingView = NSHostingView(rootView: framedView)
            hostingView.frame = NSRect(origin: .zero, size: winSize)
            hostWindow.contentView = hostingView
            hostWindow.displayIfNeeded()
            hostingView.layoutSubtreeIfNeeded()
            RunLoop.current.run(until: Date().addingTimeInterval(0.12))
            hostingView.layoutSubtreeIfNeeded()

            if let rep = hostingView.bitmapImageRepForCachingDisplay(in: hostingView.bounds) {
                hostingView.cacheDisplay(in: hostingView.bounds, to: rep)
                if let pngData = rep.representation(using: .png, properties: [:]) {
                    let outURL = dirURL.appendingPathComponent(shot.filename)
                    try? pngData.write(to: outURL)
                    print("Exported \(outURL.path)")
                }
            }
            hostWindow.orderOut(nil)
        }
    }

    private static func syncSnapshotBeacons(
        in scene: SCNScene,
        category: SightCategory,
        season: SeasonKind,
        selected: WaikikiSight?,
        routeIDs: Set<String>
    ) {
        var beaconNodes: [String: SCNNode] = [:]
        scene.rootNode.enumerateChildNodes { node, _ in
            if let name = node.name, name.hasPrefix("beacon:") {
                beaconNodes[String(name.dropFirst(7))] = node
            }
        }
        for sight in WaikikiData.sights {
            guard let beacon = beaconNodes[sight.id] else { continue }
            let isSel = (selected?.id == sight.id)
            let inRoute = routeIDs.contains(sight.id)
            let matchesFiltered = (category != .all && sight.category == category)
            if isSel {
                beacon.isHidden = false
                beacon.opacity = 0.95
                beacon.scale = SCNVector3(1.0, 1.0, 1.0)
            } else if inRoute {
                beacon.isHidden = false
                beacon.opacity = 0.85
                beacon.scale = SCNVector3(0.82, 0.82, 0.82)
            } else if matchesFiltered {
                beacon.isHidden = false
                beacon.opacity = sight.isPeak(in: season) ? 0.88 : 0.65
                beacon.scale = SCNVector3(0.78, 0.78, 0.78)
            } else {
                beacon.isHidden = true
                beacon.opacity = 0.0
            }
        }
        if let sel = selected {
            let torus = SCNTorus(ringRadius: 1.05, pipeRadius: 0.038)
            let m = SCNMaterial()
            m.lightingModel = .physicallyBased
            m.diffuse.contents = NSColor(calibratedRed: 0.98, green: 0.80, blue: 0.42, alpha: 1)
            m.emission.contents = NSColor(calibratedRed: 0.98, green: 0.80, blue: 0.42, alpha: 1)
            m.transparency = 0.72
            torus.materials = [m]
            let ring = SCNNode(geometry: torus)
            ring.position = SCNVector3(CGFloat(sel.x), 0.80, CGFloat(sel.z))
            scene.rootNode.addChildNode(ring)
        }
    }
}
