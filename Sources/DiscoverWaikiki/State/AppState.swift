import SwiftUI

@MainActor
final class CameraTelemetry: ObservableObject {
    @Published var x: Float = -24.0
    @Published var z: Float = -55.0
    @Published var distance: Float = 42.0
    @Published var yaw: Float = 0.36

    func update(x: Float, z: Float, distance: Float, yaw: Float) {
        if abs(self.x - x) > 0.003 || abs(self.z - z) > 0.003 || abs(self.distance - distance) > 0.008 || abs(self.yaw - yaw) > 0.003 {
            self.x = x
            self.z = z
            self.distance = distance
            self.yaw = yaw
        }
    }
}

struct CameraCommand {
    let x: Float
    let z: Float
    let distance: Float?
    let pitch: Float?
    let yaw: Float?
    let immediate: Bool
}

@MainActor
final class AppState: ObservableObject {
    @Published var selectedCategory: SightCategory = .all
    @Published var selectedSeason: SeasonKind = .winter
    @Published var timeOfDay: Double = 21.5
    @Published var autoDayCycle: Bool = false
    @Published var activeTransitLayers: Set<TransitLayer> = [.aviation, .maritime, .rail, .urban]

    @Published var showPlannerDrawer: Bool = true
    @Published var autoOrbit: Bool = false

    @Published var selectedSight: WaikikiSight? = WaikikiData.sight(by: "sky-city")
    @Published var itineraryIDs: [String] = WaikikiData.curatedTrip(for: .winter)

    // Dedicated high-frequency telemetry observed only by MiniMapRadarView (zero ContentView re-renders!)
    let telemetry = CameraTelemetry()

    // Camera command
    @Published var cameraCommand: CameraCommand? = nil
    @Published var cameraToken: UUID = UUID()

    @Published var isTouring: Bool = false
    private var tourTask: Task<Void, Never>?

    var isNightLighting: Bool {
        timeOfDay < 6.2 || timeOfDay > 19.3
    }

    var formattedClock: String {
        let h = Int(timeOfDay) % 24
        let m = Int((timeOfDay - Double(Int(timeOfDay))) * 60)
        return String(format: "%02d:%02d", h, m)
    }

    var itinerarySights: [WaikikiSight] {
        itineraryIDs.compactMap { WaikikiData.sight(by: $0) }
    }

    var itineraryLegs: [TransitLeg] {
        let s = itinerarySights
        guard s.count >= 2 else { return [] }
        return (0..<(s.count - 1)).map { WaikikiData.transitLeg(from: s[$0], to: s[$0 + 1]) }
    }

    func focusSight(_ sight: WaikikiSight) {
        stopTour()
        selectedSight = sight
        cameraCommand = CameraCommand(x: sight.x, z: sight.z, distance: sight.zoomDistance, pitch: -0.58, yaw: nil, immediate: false)
        cameraToken = UUID()
    }

    func focusRegion(_ region: MapRegionFocus) {
        stopTour()
        let p = region.cameraPreset
        cameraCommand = CameraCommand(x: p.x, z: p.z, distance: p.distance, pitch: p.pitch, yaw: p.yaw, immediate: false)
        cameraToken = UUID()
    }

    func jumpToMapPoint(x: Float, z: Float, immediate: Bool = true) {
        stopTour()
        // Update minimap indicator instantaneously before next render tick
        telemetry.x = x
        telemetry.z = z
        let nextDist: Float? = telemetry.distance > 95.0 ? 58.0 : nil
        if let d = nextDist { telemetry.distance = d }
        cameraCommand = CameraCommand(x: x, z: z, distance: nextDist, pitch: nil, yaw: nil, immediate: immediate)
        cameraToken = UUID()
    }

    func stepZoom(factor: Float) {
        stopTour()
        let nextDist = max(8.5, min(215.0, telemetry.distance * factor))
        cameraCommand = CameraCommand(x: telemetry.x, z: telemetry.z, distance: nextDist, pitch: nil, yaw: nil, immediate: false)
        cameraToken = UUID()
    }

    func toggleInItinerary(_ sight: WaikikiSight) {
        if let i = itineraryIDs.firstIndex(of: sight.id) {
            itineraryIDs.remove(at: i)
        } else {
            itineraryIDs.append(sight.id)
        }
    }

    func isInItinerary(_ id: String) -> Bool {
        itineraryIDs.contains(id)
    }

    func moveStop(at index: Int, offset: Int) {
        let dst = index + offset
        guard itineraryIDs.indices.contains(index), itineraryIDs.indices.contains(dst) else { return }
        itineraryIDs.swapAt(index, dst)
    }

    func applySeasonPreset(_ season: SeasonKind) {
        stopTour()
        selectedSeason = season
        itineraryIDs = WaikikiData.curatedTrip(for: season)
        if let first = itinerarySights.first {
            selectedSight = first
        }
    }

    func toggleTransitLayer(_ layer: TransitLayer) {
        if activeTransitLayers.contains(layer) {
            activeTransitLayers.remove(layer)
        } else {
            activeTransitLayers.insert(layer)
        }
    }

    func toggleTour() {
        if isTouring {
            stopTour()
            return
        }
        let stops = itinerarySights
        guard !stops.isEmpty else { return }
        isTouring = true
        autoOrbit = false
        tourTask = Task { [weak self] in
            guard let self = self else { return }
            for (idx, stop) in stops.enumerated() {
                if Task.isCancelled { break }
                self.selectedSight = stop
                let yawAngle = Float(idx) * 0.35 + 0.25
                self.cameraCommand = CameraCommand(
                    x: stop.x,
                    z: stop.z,
                    distance: stop.zoomDistance * 1.12,
                    pitch: -0.55,
                    yaw: yawAngle,
                    immediate: false
                )
                self.cameraToken = UUID()
                try? await Task.sleep(nanoseconds: 2_800_000_000)
            }
            if !Task.isCancelled {
                self.isTouring = false
                self.focusRegion(.fullNation)
            }
        }
    }

    func stopTour() {
        tourTask?.cancel()
        tourTask = nil
        isTouring = false
    }
}
