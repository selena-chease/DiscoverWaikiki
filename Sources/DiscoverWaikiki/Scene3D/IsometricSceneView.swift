import SwiftUI
import SceneKit
import AppKit

final class FlyoverSCNView: SCNView {
    var onPanDelta: ((CGFloat, CGFloat, CGSize) -> Void)?
    var onPanEnded: (() -> Void)?
    var onOrbitDelta: ((CGFloat, CGFloat) -> Void)?
    var onZoomImpulse: ((CGFloat, CGPoint, CGSize) -> Void)?
    var onTapPoint: ((CGPoint) -> Void)?
    var onKeyStateChanged: ((UInt16, Bool) -> Void)?

    private var dragStart: CGPoint = .zero
    private var lastPt: CGPoint = .zero
    private var moved = false
    private var isOrbitDrag = false

    override var acceptsFirstResponder: Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.makeFirstResponder(self)
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        let p = convert(event.locationInWindow, from: nil)
        dragStart = p
        lastPt = p
        moved = false
        isOrbitDrag = event.modifierFlags.contains(.option) || event.modifierFlags.contains(.command)
    }

    override func mouseDragged(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        let dx = p.x - lastPt.x
        let dy = p.y - lastPt.y
        lastPt = p
        if hypot(p.x - dragStart.x, p.y - dragStart.y) > 4 {
            moved = true
        }
        if isOrbitDrag || event.modifierFlags.contains(.option) || event.modifierFlags.contains(.command) {
            onOrbitDelta?(dx, dy)
        } else {
            onPanDelta?(dx, dy, bounds.size)
        }
    }

    override func mouseUp(with event: NSEvent) {
        if !moved {
            onTapPoint?(convert(event.locationInWindow, from: nil))
        } else if !isOrbitDrag {
            onPanEnded?()
        }
    }

    override func rightMouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        lastPt = convert(event.locationInWindow, from: nil)
    }

    override func rightMouseDragged(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        let dx = p.x - lastPt.x
        let dy = p.y - lastPt.y
        lastPt = p
        onOrbitDelta?(dx, dy)
    }

    override func scrollWheel(with event: NSEvent) {
        let cursor = convert(event.locationInWindow, from: nil)
        if event.hasPreciseScrollingDeltas && event.modifierFlags.contains(.option) {
            onOrbitDelta?(event.scrollingDeltaX * 0.55, event.scrollingDeltaY * 0.55)
            return
        }

        // Smooth logarithmic zoom impulse normalized across Magic Trackpad and discrete Mouse Wheels
        let raw = event.scrollingDeltaY
        guard abs(raw) > 0.0001 else { return }
        let impulse: CGFloat
        if event.hasPreciseScrollingDeltas {
            impulse = -raw * 0.0052
        } else {
            // Discrete mouse wheel notch: clamp extreme spikes & scale smoothly
            let clamped = max(-12.0, min(12.0, raw))
            impulse = -clamped * 0.055
        }
        onZoomImpulse?(impulse, cursor, bounds.size)
    }

    override func magnify(with event: NSEvent) {
        let cursor = convert(event.locationInWindow, from: nil)
        onZoomImpulse?(-event.magnification * 0.92, cursor, bounds.size)
    }

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 13, 1, 0, 2, 126, 125, 123, 124, 24, 27: // WASD, Arrows, + / -
            if !event.isARepeat {
                onKeyStateChanged?(event.keyCode, true)
            }
        default:
            super.keyDown(with: event)
        }
    }

    override func keyUp(with event: NSEvent) {
        switch event.keyCode {
        case 13, 1, 0, 2, 126, 125, 123, 124, 24, 27:
            onKeyStateChanged?(event.keyCode, false)
        default:
            super.keyUp(with: event)
        }
    }
}

struct IsometricSceneView: NSViewRepresentable {
    let timeOfDay: Double
    let season: SeasonKind
    let selectedCategory: SightCategory
    let activeTransitLayers: Set<TransitLayer>
    let selectedSight: WaikikiSight?
    let itinerarySights: [WaikikiSight]
    let autoOrbit: Bool
    let cameraCommand: CameraCommand?
    let cameraToken: UUID
    let telemetry: CameraTelemetry
    let onSelectSight: (WaikikiSight) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(telemetry: telemetry, onSelectSight: onSelectSight)
    }

    func makeNSView(context: Context) -> FlyoverSCNView {
        let view = FlyoverSCNView()
        view.antialiasingMode = .multisampling4X
        view.rendersContinuously = true
        view.preferredFramesPerSecond = 120
        view.autoenablesDefaultLighting = false
        view.allowsCameraControl = false
        view.backgroundColor = NSColor(calibratedRed: 0.018, green: 0.050, blue: 0.110, alpha: 1)

        let coord = context.coordinator
        coord.attach(to: view)
        coord.loadScene(season: season, timeOfDay: timeOfDay)
        coord.syncLayers(activeTransitLayers, force: true)
        coord.syncBeacons(category: selectedCategory, season: season, selected: selectedSight, itinerary: itinerarySights, force: true)
        coord.syncRoute(itinerarySights)
        coord.setAutoOrbit(autoOrbit)
        return view
    }

    func updateNSView(_ nsView: FlyoverSCNView, context: Context) {
        let coord = context.coordinator
        coord.onSelectSight = onSelectSight

        if coord.currentSeason != season {
            coord.reloadSeasonPreservingCamera(season: season, timeOfDay: timeOfDay)
            coord.syncLayers(activeTransitLayers, force: true)
            coord.syncBeacons(category: selectedCategory, season: season, selected: selectedSight, itinerary: itinerarySights, force: true)
            coord.syncRoute(itinerarySights)
        } else {
            if abs(coord.currentHour - timeOfDay) > 0.01 {
                coord.updateTimeOfDay(timeOfDay)
            }
            coord.syncLayers(activeTransitLayers, force: false)
            coord.syncBeacons(category: selectedCategory, season: season, selected: selectedSight, itinerary: itinerarySights, force: false)
            coord.syncRoute(itinerarySights)
        }

        coord.setAutoOrbit(autoOrbit)

        if coord.lastToken != cameraToken {
            coord.lastToken = cameraToken
            if let cmd = cameraCommand {
                coord.applyCameraCommand(cmd)
            }
        }
    }

    final class Coordinator: NSObject, SCNSceneRendererDelegate {
        let telemetry: CameraTelemetry
        var onSelectSight: (WaikikiSight) -> Void
        var currentSeason: SeasonKind?
        var currentHour: Double = 12.0
        var lastToken: UUID = UUID()

        private weak var scnView: FlyoverSCNView?
        private var pivotNode = SCNNode()
        private var pitchNode = SCNNode()
        private var cameraNode = SCNNode()
        private var selectionRing: SCNNode?

        // Cached O(1) lookup dictionaries so updateNSView never scans the scene graph
        private var layerNodes: [TransitLayer: SCNNode] = [:]
        private var beaconNodes: [String: SCNNode] = [:]
        private var lastLayers: Set<TransitLayer>?
        private var lastBeaconKey: String = ""
        private var lastRouteIDs: [String] = []

        // High-precision 120 Hz spring-damped camera state
        private let stateLock = NSLock()
        private var curX: Float = -24.0
        private var curZ: Float = -55.0
        private var curLogDist: Float = log(42.0)
        private var curPitch: Float = -0.62
        private var curYaw: Float = 0.0

        private var targetX: Float = -24.0
        private var targetZ: Float = -55.0
        private var targetLogDist: Float = log(42.0)
        private var targetPitch: Float = -0.62
        private var targetYaw: Float = 0.0

        // Inertia velocity for silky flick-panning
        private var panVelX: Float = 0
        private var panVelZ: Float = 0
        private var isDraggingPan: Bool = false
        private var isPresetFlight: Bool = false
        private var isAutoOrbiting: Bool = false
        private var pressedKeys: Set<UInt16> = []
        private var lastUpdateTime: TimeInterval = 0
        private var telemetryPending: Bool = false

        private let minDistance: Float = 8.5
        private let maxDistance: Float = 215.0
        private let fovRadians: Float = 31.0 * .pi / 180.0

        init(telemetry: CameraTelemetry, onSelectSight: @escaping (WaikikiSight) -> Void) {
            self.telemetry = telemetry
            self.onSelectSight = onSelectSight
            super.init()
        }

        func attach(to view: FlyoverSCNView) {
            scnView = view
            view.delegate = self

            view.onPanDelta = { [weak self] dx, dy, viewSize in
                self?.handlePanDelta(dx: Float(dx), dy: Float(dy), viewSize: viewSize)
            }

            view.onPanEnded = { [weak self] in
                guard let self = self else { return }
                self.stateLock.lock()
                self.isDraggingPan = false
                self.stateLock.unlock()
            }

            view.onOrbitDelta = { [weak self] dx, dy in
                guard let self = self else { return }
                self.stateLock.lock()
                self.isPresetFlight = false
                self.panVelX = 0
                self.panVelZ = 0
                self.targetYaw -= Float(dx) * 0.0065
                self.targetPitch = max(-1.35, min(-0.26, self.targetPitch - Float(dy) * 0.0052))
                self.stateLock.unlock()
            }

            view.onZoomImpulse = { [weak self] impulse, cursor, viewSize in
                self?.handleZoomImpulse(Float(impulse), cursor: cursor, viewSize: viewSize)
            }

            view.onKeyStateChanged = { [weak self] code, isDown in
                guard let self = self else { return }
                self.stateLock.lock()
                if isDown {
                    self.pressedKeys.insert(code)
                    self.isPresetFlight = false
                } else {
                    self.pressedKeys.remove(code)
                }
                self.stateLock.unlock()
            }

            view.onTapPoint = { [weak self] pt in
                self?.handleTap(at: pt)
            }
        }

        private func handlePanDelta(dx: Float, dy: Float, viewSize: CGSize) {
            stateLock.lock()
            isPresetFlight = false
            isDraggingPan = true

            let dist = exp(curLogDist)
            let vh = max(320.0, Float(viewSize.height))
            // Exact 1:1 ground-plane cursor projection for crisp tactile dragging
            let unitsPerPtX = (2.0 * dist * tan(fovRadians * 0.5)) / vh
            let pitchSin = max(0.32, sin(-curPitch))
            let unitsPerPtY = unitsPerPtX / pitchSin

            let cosY = cos(curYaw)
            let sinY = sin(curYaw)
            let localX = -dx * unitsPerPtX
            let localZ = dy * unitsPerPtY

            let worldDX = localX * cosY + localZ * sinY
            let worldDZ = -localX * sinY + localZ * cosY

            targetX = clampX(targetX + worldDX)
            targetZ = clampZ(targetZ + worldDZ)

            // Blend instantaneous velocity for smooth post-release coasting
            panVelX = panVelX * 0.55 + worldDX * 28.0
            panVelZ = panVelZ * 0.55 + worldDZ * 28.0
            let snapX = targetX
            let snapZ = targetZ
            let snapD = exp(targetLogDist)
            let snapYaw = curYaw
            stateLock.unlock()

            pushTelemetryImmediate(x: snapX, z: snapZ, dist: snapD, yaw: snapYaw)
        }

        private func handleZoomImpulse(_ impulse: Float, cursor: CGPoint, viewSize: CGSize) {
            stateLock.lock()
            isPresetFlight = false
            let oldDist = exp(targetLogDist)
            let minLog = log(minDistance)
            let maxLog = log(maxDistance)
            let newLog = max(minLog, min(maxLog, targetLogDist + impulse))
            let newDist = exp(newLog)
            targetLogDist = newLog

            // Subtle cursor-anchored zoom: shift ground pivot gently toward cursor when zooming in
            if viewSize.width > 10 && viewSize.height > 10 {
                let normX = Float((cursor.x / viewSize.width) - 0.5)
                let normY = Float((cursor.y / viewSize.height) - 0.5) // AppKit Y is bottom-up (+0.5 at top = North)
                let aspect = Float(viewSize.width / viewSize.height)
                let halfH_old = oldDist * tan(fovRadians * 0.5)
                let halfH_new = newDist * tan(fovRadians * 0.5)
                let deltaH = (halfH_old - halfH_new) * 0.65
                let pitchSin = max(0.35, sin(-curPitch))

                let localX = normX * 2.0 * aspect * deltaH
                let localZ = -normY * 2.0 * (deltaH / pitchSin)
                let cosY = cos(curYaw)
                let sinY = sin(curYaw)
                targetX = clampX(targetX + localX * cosY + localZ * sinY)
                targetZ = clampZ(targetZ - localX * sinY + localZ * cosY)
            }

            let snapX = targetX
            let snapZ = targetZ
            let snapYaw = curYaw
            stateLock.unlock()

            pushTelemetryImmediate(x: snapX, z: snapZ, dist: newDist, yaw: snapYaw)
        }

        // MARK: - 120 Hz Per-Frame Damped Physics Loop
        func renderer(_ renderer: any SCNSceneRenderer, updateAtTime time: TimeInterval) {
            let dt: Float
            if lastUpdateTime == 0 {
                dt = 1.0 / 60.0
            } else {
                dt = Float(min(0.05, max(0.001, time - lastUpdateTime)))
            }
            lastUpdateTime = time

            stateLock.lock()

            // Continuous keyboard flight (WASD / Arrows / + / -)
            if !pressedKeys.isEmpty {
                var kx: Float = 0
                var kz: Float = 0
                var kzZoom: Float = 0
                if pressedKeys.contains(13) || pressedKeys.contains(126) { kz -= 1 } // W / Up
                if pressedKeys.contains(1)  || pressedKeys.contains(125) { kz += 1 } // S / Down
                if pressedKeys.contains(0)  || pressedKeys.contains(123) { kx -= 1 } // A / Left
                if pressedKeys.contains(2)  || pressedKeys.contains(124) { kx += 1 } // D / Right
                if pressedKeys.contains(24) { kzZoom -= 1 } // +
                if pressedKeys.contains(27) { kzZoom += 1 } // -

                let dist = exp(curLogDist)
                let moveSpeed = dist * 0.92 * dt
                if kx != 0 || kz != 0 {
                    let len = hypot(kx, kz)
                    let nx = kx / len
                    let nz = kz / len
                    let cosY = cos(curYaw)
                    let sinY = sin(curYaw)
                    targetX = clampX(targetX + (nx * cosY + nz * sinY) * moveSpeed)
                    targetZ = clampZ(targetZ + (-nx * sinY + nz * cosY) * moveSpeed)
                }
                if kzZoom != 0 {
                    targetLogDist = max(log(minDistance), min(log(maxDistance), targetLogDist + kzZoom * 1.45 * dt))
                }
            }

            // Apply post-drag coasting inertia
            if !isDraggingPan && !isPresetFlight && (abs(panVelX) > 0.01 || abs(panVelZ) > 0.01) {
                targetX = clampX(targetX + panVelX * dt)
                targetZ = clampZ(targetZ + panVelZ * dt)
                let decay = exp(-dt * 9.5)
                panVelX *= decay
                panVelZ *= decay
            } else if isDraggingPan {
                // Decay stored velocity slightly in case mouse pauses while still held down
                panVelX *= exp(-dt * 14.0)
                panVelZ *= exp(-dt * 14.0)
            }

            // Continuous auto-orbit unified with manual controls
            if isAutoOrbiting && !isPresetFlight {
                targetYaw += dt * 0.11
            }

            // Choose exponential smoothing stiffness:
            // - Cinematic flyTo presets: smooth ease (rate ~ 5.2)
            // - Manual drag / radar scrub / zoom: ultra-tight velvet damping (pan 28, zoom 19, orbit 22)
            let posRate: Float = isPresetFlight ? 5.2 : 28.0
            let zoomRate: Float = isPresetFlight ? 5.0 : 19.0
            let rotRate: Float = isPresetFlight ? 5.2 : 22.0

            let posAlpha = 1.0 - exp(-posRate * dt)
            let zoomAlpha = 1.0 - exp(-zoomRate * dt)
            let rotAlpha = 1.0 - exp(-rotRate * dt)

            curX += (targetX - curX) * posAlpha
            curZ += (targetZ - curZ) * posAlpha
            curLogDist += (targetLogDist - curLogDist) * zoomAlpha
            curPitch += (targetPitch - curPitch) * rotAlpha
            curYaw += shortestAngleDelta(from: curYaw, to: targetYaw) * rotAlpha
            targetYaw = curYaw + shortestAngleDelta(from: curYaw, to: targetYaw)

            if isPresetFlight &&
                hypot(targetX - curX, targetZ - curZ) < 0.04 &&
                abs(targetLogDist - curLogDist) < 0.01 {
                isPresetFlight = false
            }

            let outX = curX
            let outZ = curZ
            let outDist = exp(curLogDist)
            let outPitch = curPitch
            let outYaw = curYaw
            stateLock.unlock()

            pivotNode.position = SCNVector3(CGFloat(outX), 0.8, CGFloat(outZ))
            pivotNode.eulerAngles.y = CGFloat(outYaw)
            pitchNode.eulerAngles.x = CGFloat(outPitch)
            cameraNode.position.z = CGFloat(outDist)

            scheduleTelemetry(x: outX, z: outZ, dist: outDist, yaw: outYaw)
        }

        private func shortestAngleDelta(from a: Float, to b: Float) -> Float {
            var diff = (b - a).truncatingRemainder(dividingBy: .pi * 2)
            if diff > .pi { diff -= .pi * 2 }
            if diff < -.pi { diff += .pi * 2 }
            return diff
        }

        private func clampX(_ x: Float) -> Float { max(-72.0, min(72.0, x)) }
        private func clampZ(_ z: Float) -> Float { max(-92.0, min(92.0, z)) }

        private func pushTelemetryImmediate(x: Float, z: Float, dist: Float, yaw: Float) {
            if Thread.isMainThread {
                MainActor.assumeIsolated {
                    telemetry.update(x: x, z: z, distance: dist, yaw: yaw)
                }
            } else {
                scheduleTelemetry(x: x, z: z, dist: dist, yaw: yaw)
            }
        }

        private func scheduleTelemetry(x: Float, z: Float, dist: Float, yaw: Float) {
            stateLock.lock()
            if telemetryPending {
                stateLock.unlock()
                return
            }
            telemetryPending = true
            stateLock.unlock()

            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.stateLock.lock()
                let lx = self.curX
                let lz = self.curZ
                let ld = exp(self.curLogDist)
                let ly = self.curYaw
                self.telemetryPending = false
                self.stateLock.unlock()
                MainActor.assumeIsolated {
                    self.telemetry.update(x: lx, z: lz, distance: ld, yaw: ly)
                }
            }
        }

        // MARK: - Scene Loading & O(1) Node Caching
        func loadScene(season: SeasonKind, timeOfDay: Double) {
            currentSeason = season
            currentHour = timeOfDay
            let isNight = timeOfDay < 6.2 || timeOfDay > 19.3
            let scene = WaikikiSceneBuilder.buildUnifiedWorld(season: season, isNight: isNight)
            WaikikiSceneBuilder.applyTimeOfDay(to: scene, hour: timeOfDay)

            cacheSceneNodes(in: scene)
            setupCamera(in: scene)
            setupSelectionRing(in: scene)

            scnView?.scene = scene
            scnView?.pointOfView = cameraNode
            lastRouteIDs = []
            lastLayers = nil
            lastBeaconKey = ""

            pushTelemetryImmediate(x: curX, z: curZ, dist: exp(curLogDist), yaw: curYaw)
        }

        private func cacheSceneNodes(in scene: SCNScene) {
            layerNodes.removeAll()
            beaconNodes.removeAll()
            scene.rootNode.enumerateChildNodes { node, _ in
                guard let name = node.name else { return }
                if name.hasPrefix("beacon:") {
                    let id = String(name.dropFirst(7))
                    self.beaconNodes[id] = node
                } else if name.hasPrefix("layer_") {
                    let raw = String(name.dropFirst(6))
                    if let layer = TransitLayer(rawValue: raw) {
                        self.layerNodes[layer] = node
                    }
                }
            }
        }

        func reloadSeasonPreservingCamera(season: SeasonKind, timeOfDay: Double) {
            loadScene(season: season, timeOfDay: timeOfDay)
            stateLock.lock()
            let x = curX, z = curZ, d = exp(curLogDist), p = curPitch, y = curYaw
            stateLock.unlock()
            pivotNode.position = SCNVector3(CGFloat(x), 0.8, CGFloat(z))
            pivotNode.eulerAngles.y = CGFloat(y)
            pitchNode.eulerAngles.x = CGFloat(p)
            cameraNode.position.z = CGFloat(d)
        }

        func updateTimeOfDay(_ hour: Double) {
            currentHour = hour
            if let scene = scnView?.scene {
                WaikikiSceneBuilder.applyTimeOfDay(to: scene, hour: hour)
            }
        }

        private func setupCamera(in scene: SCNScene) {
            pivotNode = SCNNode()
            pivotNode.position = SCNVector3(CGFloat(curX), 0.8, CGFloat(curZ))
            pivotNode.eulerAngles = SCNVector3(0, CGFloat(curYaw), 0)

            pitchNode = SCNNode()
            pitchNode.eulerAngles = SCNVector3(CGFloat(curPitch), 0, 0)

            cameraNode = SCNNode()
            let cam = SCNCamera()
            cam.usesOrthographicProjection = false
            cam.fieldOfView = 31.0
            cam.zNear = 1.0
            cam.zFar = 520.0
            cameraNode.camera = cam
            cameraNode.position = SCNVector3(0, 0, CGFloat(exp(curLogDist)))

            pitchNode.addChildNode(cameraNode)
            pivotNode.addChildNode(pitchNode)
            scene.rootNode.addChildNode(pivotNode)
        }

        private func setupSelectionRing(in scene: SCNScene) {
            let torus = SCNTorus(ringRadius: 1.05, pipeRadius: 0.038)
            let m = SCNMaterial()
            m.lightingModel = .physicallyBased
            m.diffuse.contents = NSColor(calibratedRed: 0.98, green: 0.80, blue: 0.42, alpha: 1)
            m.emission.contents = NSColor(calibratedRed: 0.98, green: 0.80, blue: 0.42, alpha: 1)
            m.transparency = 0.72
            torus.materials = [m]
            let ring = SCNNode(geometry: torus)
            ring.isHidden = true
            ring.runAction(SCNAction.repeatForever(SCNAction.sequence([
                SCNAction.scale(to: 1.12, duration: 0.95),
                SCNAction.scale(to: 0.94, duration: 0.95)
            ])))
            scene.rootNode.addChildNode(ring)
            selectionRing = ring
        }

        func syncLayers(_ layers: Set<TransitLayer>, force: Bool) {
            if !force, lastLayers == layers { return }
            lastLayers = layers
            for l in TransitLayer.allCases {
                layerNodes[l]?.isHidden = !layers.contains(l)
            }
        }

        func syncBeacons(category: SightCategory, season: SeasonKind, selected: WaikikiSight?, itinerary: [WaikikiSight], force: Bool) {
            let routeSet = Set(itinerary.map { $0.id })
            let routeKey = itinerary.map { $0.id }.joined(separator: ",")
            let key = "\(category.rawValue)|\(season.rawValue)|\(selected?.id ?? "none")|\(routeKey)"
            if !force, key == lastBeaconKey { return }
            lastBeaconKey = key

            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.20
            for sight in WaikikiData.sights {
                guard let beacon = beaconNodes[sight.id] else { continue }
                let isSel = (selected?.id == sight.id)
                let inRoute = routeSet.contains(sight.id)
                let matchesFilteredCategory = (category != .all && sight.category == category)

                if isSel {
                    beacon.isHidden = false
                    beacon.opacity = 0.95
                    beacon.scale = SCNVector3(1.0, 1.0, 1.0)
                } else if inRoute {
                    beacon.isHidden = false
                    beacon.opacity = 0.85
                    beacon.scale = SCNVector3(0.82, 0.82, 0.82)
                } else if matchesFilteredCategory {
                    beacon.isHidden = false
                    beacon.opacity = sight.isPeak(in: season) ? 0.88 : 0.65
                    beacon.scale = SCNVector3(0.78, 0.78, 0.78)
                } else {
                    // Keep the default map uncluttered — landmarks remain directly clickable
                    beacon.isHidden = true
                    beacon.opacity = 0.0
                }
            }
            SCNTransaction.commit()

            if let sel = selected {
                selectionRing?.position = SCNVector3(CGFloat(sel.x), 0.80, CGFloat(sel.z))
                selectionRing?.isHidden = false
            } else {
                selectionRing?.isHidden = true
            }
        }

        func syncRoute(_ stops: [WaikikiSight]) {
            guard let scene = scnView?.scene else { return }
            let ids = stops.map { $0.id }
            if ids == lastRouteIDs { return }
            lastRouteIDs = ids
            WaikikiSceneBuilder.rebuildUserRoute(in: scene, stops: stops)
        }

        func setAutoOrbit(_ on: Bool) {
            stateLock.lock()
            isAutoOrbiting = on
            stateLock.unlock()
        }

        func applyCameraCommand(_ cmd: CameraCommand) {
            stateLock.lock()
            panVelX = 0
            panVelZ = 0
            targetX = clampX(cmd.x)
            targetZ = clampZ(cmd.z)
            if let d = cmd.distance {
                targetLogDist = log(max(minDistance, min(maxDistance, d)))
            }
            if let p = cmd.pitch {
                targetPitch = max(-1.35, min(-0.26, p))
            }
            if let y = cmd.yaw {
                targetYaw = curYaw + shortestAngleDelta(from: curYaw, to: y)
            }

            if cmd.immediate {
                // Direct radar drag/click: tight responsive tracking with zero cinematic delay
                isPresetFlight = false
            } else {
                isPresetFlight = true
            }
            let snapX = targetX
            let snapZ = targetZ
            let snapD = exp(targetLogDist)
            let snapY = curYaw
            stateLock.unlock()

            if cmd.immediate {
                pushTelemetryImmediate(x: snapX, z: snapZ, dist: snapD, yaw: snapY)
            }
        }

        private func handleTap(at pt: CGPoint) {
            guard let view = scnView else { return }
            let hits = view.hitTest(pt, options: [.searchMode: SCNHitTestSearchMode.all.rawValue])
            for h in hits {
                if let id = findSightID(from: h.node),
                   let sight = WaikikiData.sight(by: id) {
                    applyCameraCommand(CameraCommand(
                        x: sight.x,
                        z: sight.z,
                        distance: sight.zoomDistance,
                        pitch: -0.58,
                        yaw: nil,
                        immediate: false
                    ))
                    DispatchQueue.main.async {
                        self.onSelectSight(sight)
                    }
                    return
                }
            }
        }

        private func findSightID(from node: SCNNode) -> String? {
            var cur: SCNNode? = node
            while let n = cur {
                if let name = n.name {
                    if name.hasPrefix("sight:") { return String(name.dropFirst(6)) }
                    if name.hasPrefix("beacon:") { return String(name.dropFirst(7)) }
                    if name.hasPrefix("nightLit:") { return String(name.dropFirst(9)) }
                }
                cur = n.parent
            }
            return nil
        }
    }
}
