import SwiftUI

struct MiniMapRadarView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject var telemetry: CameraTelemetry

    private let mapWidth: CGFloat = 176
    private let mapHeight: CGFloat = 218
    private let worldSpanX: CGFloat = 140.0 // -70 .. +70
    private let worldSpanZ: CGFloat = 182.0 // -90 .. +92

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                Circle()
                    .fill(WaikikiTheme.tealLight)
                    .frame(width: 6, height: 6)
                Text("RADAR")
                    .font(.system(size: 9.5, weight: .bold, design: .rounded))
                    .tracking(1.4)
                    .foregroundStyle(WaikikiTheme.ivory.opacity(0.9))
                Spacer()
                Text(zoomLabel)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(WaikikiTheme.goldLight)
            }
            .padding(.horizontal, 10)
            .padding(.top, 8)

            GeometryReader { geo in
                let size = geo.size
                let camX = telemetry.x
                let camZ = telemetry.z
                let camDist = telemetry.distance
                let camYaw = telemetry.yaw

                Canvas { ctx, canvasSize in
                    drawGrid(ctx: &ctx, size: canvasSize)
                    drawCoastlines(ctx: &ctx, size: canvasSize)
                    drawRiversAndHighways(ctx: &ctx, size: canvasSize)
                    drawRoute(ctx: &ctx, size: canvasSize)
                    drawSights(ctx: &ctx, size: canvasSize)
                    drawCameraViewport(
                        ctx: &ctx,
                        size: canvasSize,
                        camX: camX,
                        camZ: camZ,
                        camDist: camDist,
                        camYaw: camYaw
                    )
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let (wx, wz) = screenToWorld(value.location, in: size)
                            appState.jumpToMapPoint(x: wx, z: wz, immediate: true)
                        }
                )
            }
            .frame(width: mapWidth, height: mapHeight)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.white.opacity(0.10), lineWidth: 1)
            )
            .padding(.horizontal, 7)
            .padding(.bottom, 7)
        }
        .frame(width: mapWidth + 14)
        .waikikiGlass(cornerRadius: 16, highlight: WaikikiTheme.tealLight.opacity(0.30))
        .help("Click or drag anywhere on the continental radar to scrub the 3D camera immediately")
    }

    private var zoomLabel: String {
        let kmSpan = Int(max(18, Double(telemetry.distance) * 26.0))
        return "\(kmSpan) km"
    }

    private func layoutMetrics(for size: CGSize) -> (scale: CGFloat, offsetX: CGFloat, offsetY: CGFloat) {
        let pad: CGFloat = 7
        let availW = max(1, size.width - pad * 2)
        let availH = max(1, size.height - pad * 2)
        let scale = min(availW / worldSpanX, availH / worldSpanZ)
        let offsetX = (size.width - worldSpanX * scale) * 0.5
        let offsetY = (size.height - worldSpanZ * scale) * 0.5
        return (scale, offsetX, offsetY)
    }

    private func worldToScreen(x: CGFloat, z: CGFloat, in size: CGSize) -> CGPoint {
        let m = layoutMetrics(for: size)
        return CGPoint(
            x: m.offsetX + (x + 70.0) * m.scale,
            y: m.offsetY + (z + 90.0) * m.scale
        )
    }

    private func screenToWorld(_ pt: CGPoint, in size: CGSize) -> (Float, Float) {
        let m = layoutMetrics(for: size)
        let rawX = ((pt.x - m.offsetX) / m.scale) - 70.0
        let rawZ = ((pt.y - m.offsetY) / m.scale) - 90.0
        let clampedX = Float(max(-68.0, min(68.0, rawX)))
        let clampedZ = Float(max(-88.0, min(90.0, rawZ)))
        return (clampedX, clampedZ)
    }

    private func drawGrid(ctx: inout GraphicsContext, size: CGSize) {
        ctx.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .color(Color(red: 0.018, green: 0.055, blue: 0.115))
        )
        var grid = Path()
        for step in stride(from: CGFloat(0.2), through: 0.85, by: 0.2) {
            let x = size.width * step
            let y = size.height * step
            grid.move(to: CGPoint(x: x, y: 0))
            grid.addLine(to: CGPoint(x: x, y: size.height))
            grid.move(to: CGPoint(x: 0, y: y))
            grid.addLine(to: CGPoint(x: size.width, y: y))
        }
        ctx.stroke(grid, with: .color(WaikikiTheme.tealLight.opacity(0.09)), lineWidth: 0.6)
    }

    private func drawCoastlines(ctx: inout GraphicsContext, size: CGSize) {
        let season = appState.selectedSeason
        let wetlandIDs: Set<String> = ["br-mt", "br-ms"]
        let cerradoIDs: Set<String> = ["br-go", "br-df", "br-to", "br-mg"]
        let caatingaIDs: Set<String> = ["br-ma", "br-pi", "br-ce", "br-rn", "br-pb", "br-pe", "br-al", "br-se", "br-ba"]
        let southAlpineIDs: Set<String> = ["br-pr", "br-sc", "br-rs"]
        let atlanticIDs: Set<String> = ["br-es", "br-rj", "br-sp"]

        for region in GeographyData.regions {
            var path = Path()
            for loop in region.loops where loop.count >= 3 {
                let first = worldToScreen(x: loop[0].0, z: loop[0].1, in: size)
                path.move(to: first)
                for pt in loop.dropFirst() {
                    path.addLine(to: worldToScreen(x: pt.0, z: pt.1, in: size))
                }
                path.closeSubpath()
            }

            let fill: Color
            let stroke: Color
            if region.provinceKey == "waikiki" {
                switch season {
                case .winter: fill = Color(red: 0.18, green: 0.62, blue: 0.46).opacity(0.72)
                case .spring: fill = Color(red: 0.24, green: 0.64, blue: 0.42).opacity(0.70)
                case .summer: fill = Color(red: 0.14, green: 0.48, blue: 0.32).opacity(0.68)
                case .autumn: fill = Color(red: 0.34, green: 0.56, blue: 0.30).opacity(0.68)
                }
                stroke = WaikikiTheme.tealLight.opacity(0.88)
                ctx.stroke(path, with: .color(WaikikiTheme.tealLight.opacity(season == .winter ? 0.32 : 0.22)), lineWidth: 1.8)
            } else if region.provinceKey == "external" {
                fill = season == .autumn
                    ? Color(red: 0.58, green: 0.44, blue: 0.26).opacity(0.45)
                    : WaikikiTheme.mist.opacity(0.28)
                stroke = WaikikiTheme.mist.opacity(0.42)
            } else if wetlandIDs.contains(region.id) {
                fill = (season == .winter || season == .spring)
                    ? Color(red: 0.12, green: 0.58, blue: 0.56).opacity(0.66)
                    : (season == .autumn ? Color(red: 0.50, green: 0.54, blue: 0.26).opacity(0.56) : Color(red: 0.18, green: 0.50, blue: 0.38).opacity(0.56))
                stroke = WaikikiTheme.tealLight.opacity(0.52)
            } else if cerradoIDs.contains(region.id) {
                switch season {
                case .winter: fill = Color(red: 0.20, green: 0.52, blue: 0.28).opacity(0.58)
                case .spring: fill = Color(red: 0.38, green: 0.58, blue: 0.32).opacity(0.58)
                case .summer: fill = Color(red: 0.46, green: 0.52, blue: 0.28).opacity(0.54)
                case .autumn: fill = Color(red: 0.78, green: 0.60, blue: 0.22).opacity(0.64)
                }
                stroke = WaikikiTheme.goldLight.opacity(0.50)
            } else if caatingaIDs.contains(region.id) {
                fill = (season == .winter || season == .spring)
                    ? Color(red: 0.36, green: 0.54, blue: 0.30).opacity(0.55)
                    : (season == .autumn ? Color(red: 0.80, green: 0.58, blue: 0.28).opacity(0.62) : Color(red: 0.64, green: 0.56, blue: 0.34).opacity(0.52))
                stroke = WaikikiTheme.goldLight.opacity(0.52)
            } else if southAlpineIDs.contains(region.id) {
                fill = season == .summer
                    ? Color(red: 0.62, green: 0.80, blue: 0.90).opacity(0.68)
                    : (season == .autumn ? Color(red: 0.34, green: 0.56, blue: 0.32).opacity(0.58) : Color(red: 0.18, green: 0.48, blue: 0.34).opacity(0.58))
                stroke = season == .summer ? Color(red: 0.75, green: 0.90, blue: 1.0).opacity(0.75) : WaikikiTheme.emeraldLight.opacity(0.54)
            } else if atlanticIDs.contains(region.id) {
                fill = season == .autumn
                    ? Color(red: 0.38, green: 0.54, blue: 0.28).opacity(0.58)
                    : Color(red: 0.18, green: 0.48, blue: 0.34).opacity(0.58)
                stroke = WaikikiTheme.emeraldLight.opacity(0.54)
            } else {
                fill = season == .autumn
                    ? Color(red: 0.22, green: 0.44, blue: 0.24).opacity(0.62)
                    : Color(red: 0.10, green: 0.40, blue: 0.25).opacity(0.64)
                stroke = WaikikiTheme.emeraldLight.opacity(0.55)
            }

            ctx.fill(path, with: .color(fill))
            ctx.stroke(path, with: .color(stroke), lineWidth: 0.55)
        }
    }

    private func drawRiversAndHighways(ctx: inout GraphicsContext, size: CGSize) {
        let rivers: [[(CGFloat, CGFloat)]] = [
            [(-36, 4.5), (-26, 3.2), (-14.5, 1.9), (-5.0, 1.2), (2.5, 0.4), (9.5, -3.5), (15.5, -6.5), (20.5, -7.8)],
            [(-26, -10.5), (-21, -5.0), (-17.5, -1.2), (-14.5, 1.7)],
            [(15.5, 26.0), (16.2, 6.0), (16.9, -4.8)],
            [(25.0, 44.0), (27.5, 36.5), (31.5, 28.0), (35.5, 20.5), (47.2, 16.2)],
            [(-5.0, 25.0), (-4.2, 34.5), (-2.8, 45.0), (4.7, 62.9)],
            [(16.0, 44.0), (9.5, 56.5), (4.7, 62.9), (0.2, 77.0)]
        ]
        var rPath = Path()
        for r in rivers where r.count >= 2 {
            rPath.move(to: worldToScreen(x: r[0].0, z: r[0].1, in: size))
            for pt in r.dropFirst() {
                rPath.addLine(to: worldToScreen(x: pt.0, z: pt.1, in: size))
            }
        }
        ctx.stroke(rPath, with: .color(Color(red: 0.22, green: 0.78, blue: 0.94).opacity(0.62)), lineWidth: 0.85)

        let highways: [[(CGFloat, CGFloat)]] = [
            [(-46.0, -59.9), (-35.8, -60.8), (-31.1, -62.4), (-22.2, -58.4), (-14.5, -55.8), (-0.9, -51.0), (5.3, -41.4)],
            [(34.5, -42.5), (41.0, -40.8), (47.0, -38.8)],
            [(-16.7, -14.2), (-14.5, 1.7), (-4.2, 34.5), (19.9, 35.1), (18.6, 56.9), (4.7, 62.9), (8.5, 75.5)],
            [(16.9, -4.8), (28.5, -1.5), (35.2, 2.5), (46.2, 13.5), (40.6, 29.8), (31.1, 56.4)],
            [(16.9, -4.8), (19.9, 35.1), (24.8, 46.2), (31.1, 56.4)],
            [(18.6, 56.9), (31.1, 56.4)]
        ]
        var hPath = Path()
        for h in highways where h.count >= 2 {
            hPath.move(to: worldToScreen(x: h[0].0, z: h[0].1, in: size))
            for pt in h.dropFirst() {
                hPath.addLine(to: worldToScreen(x: pt.0, z: pt.1, in: size))
            }
        }
        ctx.stroke(hPath, with: .color(Color.white.opacity(0.28)), style: StrokeStyle(lineWidth: 0.65, lineCap: .round))
    }

    private func drawRoute(ctx: inout GraphicsContext, size: CGSize) {
        let stops = appState.itinerarySights
        guard stops.count >= 2 else { return }
        var routePath = Path()
        let first = worldToScreen(x: CGFloat(stops[0].x), z: CGFloat(stops[0].z), in: size)
        routePath.move(to: first)
        for s in stops.dropFirst() {
            routePath.addLine(to: worldToScreen(x: CGFloat(s.x), z: CGFloat(s.z), in: size))
        }
        ctx.stroke(routePath, with: .color(WaikikiTheme.goldLight.opacity(0.35)), lineWidth: 3.0)
        ctx.stroke(
            routePath,
            with: .color(WaikikiTheme.goldLight),
            style: StrokeStyle(lineWidth: 1.35, lineCap: .round, lineJoin: .round, dash: [3, 2])
        )
    }

    private func drawSights(ctx: inout GraphicsContext, size: CGSize) {
        let routeSet = Set(appState.itineraryIDs)
        let isFiltered = appState.selectedCategory != .all
        for sight in WaikikiData.sights {
            let p = worldToScreen(x: CGFloat(sight.x), z: CGFloat(sight.z), in: size)
            let isSelected = appState.selectedSight?.id == sight.id
            let inRoute = routeSet.contains(sight.id)
            let matchesFilter = isFiltered && sight.category == appState.selectedCategory

            if isSelected {
                let halo = CGRect(x: p.x - 5.2, y: p.y - 5.2, width: 10.4, height: 10.4)
                ctx.fill(Path(ellipseIn: halo), with: .color(WaikikiTheme.goldLight.opacity(0.28)))
                let rect = CGRect(x: p.x - 2.8, y: p.y - 2.8, width: 5.6, height: 5.6)
                ctx.fill(Path(ellipseIn: rect), with: .color(Color.white))
            } else if inRoute {
                let rect = CGRect(x: p.x - 2.1, y: p.y - 2.1, width: 4.2, height: 4.2)
                ctx.fill(Path(ellipseIn: rect), with: .color(WaikikiTheme.goldLight))
            } else if matchesFilter {
                let rect = CGRect(x: p.x - 1.7, y: p.y - 1.7, width: 3.4, height: 3.4)
                ctx.fill(Path(ellipseIn: rect), with: .color(sight.category.tint.opacity(0.88)))
            } else if !isFiltered {
                let rect = CGRect(x: p.x - 0.95, y: p.y - 0.95, width: 1.9, height: 1.9)
                ctx.fill(Path(ellipseIn: rect), with: .color(WaikikiTheme.ivory.opacity(0.32)))
            }
        }
    }

    private func drawCameraViewport(
        ctx: inout GraphicsContext,
        size: CGSize,
        camX: Float,
        camZ: Float,
        camDist: Float,
        camYaw: Float
    ) {
        let m = layoutMetrics(for: size)
        let center = worldToScreen(x: CGFloat(camX), z: CGFloat(camZ), in: size)
        let worldRadius = max(5.5, min(68.0, CGFloat(camDist) * 0.36))
        let pxRadius = max(6.0, worldRadius * m.scale)

        var rotated = ctx
        rotated.translateBy(x: center.x, y: center.y)
        rotated.rotate(by: .radians(Double(-camYaw)))

        let localBox = CGRect(
            x: -pxRadius,
            y: -pxRadius * 0.76,
            width: pxRadius * 2,
            height: pxRadius * 1.52
        )
        let shape = Path(roundedRect: localBox, cornerRadius: 4.5)
        rotated.fill(shape, with: .color(WaikikiTheme.tealLight.opacity(0.14)))
        rotated.stroke(shape, with: .color(Color.white.opacity(0.92)), lineWidth: 1.2)

        // Subtle forward heading tick on top edge of rotated frustum
        var tick = Path()
        tick.move(to: CGPoint(x: -3.5, y: -pxRadius * 0.76))
        tick.addLine(to: CGPoint(x: 0, y: -pxRadius * 0.76 - 3.8))
        tick.addLine(to: CGPoint(x: 3.5, y: -pxRadius * 0.76))
        rotated.fill(tick, with: .color(WaikikiTheme.goldLight))

        let dot = CGRect(x: center.x - 1.8, y: center.y - 1.8, width: 3.6, height: 3.6)
        ctx.fill(Path(ellipseIn: dot), with: .color(WaikikiTheme.goldLight))
    }
}
