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
            switch region.provinceKey {
            case "waikiki":
                fill = WaikikiTheme.tealLight.opacity(0.46)
                stroke = WaikikiTheme.tealLight.opacity(0.82)
            case "amazonia":
                fill = WaikikiTheme.emeraldLight.opacity(0.32)
                stroke = WaikikiTheme.emeraldLight.opacity(0.58)
            case "brazilia":
                fill = WaikikiTheme.goldLight.opacity(0.28)
                stroke = WaikikiTheme.goldLight.opacity(0.52)
            default:
                fill = WaikikiTheme.mist.opacity(0.22)
                stroke = WaikikiTheme.mist.opacity(0.38)
            }

            ctx.fill(path, with: .color(fill))
            ctx.stroke(path, with: .color(stroke), lineWidth: 0.55)
        }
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
        for sight in WaikikiData.sights {
            let p = worldToScreen(x: CGFloat(sight.x), z: CGFloat(sight.z), in: size)
            let isSelected = appState.selectedSight?.id == sight.id
            let inRoute = routeSet.contains(sight.id)
            let matches = appState.selectedCategory == .all || sight.category == appState.selectedCategory

            let r: CGFloat = isSelected ? 3.5 : (inRoute ? 2.5 : (matches ? 1.7 : 1.0))
            let rect = CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)

            if isSelected {
                let halo = CGRect(x: p.x - 6.5, y: p.y - 6.5, width: 13, height: 13)
                ctx.fill(Path(ellipseIn: halo), with: .color(WaikikiTheme.goldLight.opacity(0.28)))
                ctx.fill(Path(ellipseIn: rect), with: .color(Color.white))
            } else if inRoute {
                ctx.fill(Path(ellipseIn: rect), with: .color(WaikikiTheme.goldLight))
            } else {
                let col = matches ? sight.category.tint.opacity(0.85) : WaikikiTheme.mist.opacity(0.25)
                ctx.fill(Path(ellipseIn: rect), with: .color(col))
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
