import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    var staticSceneImage: NSImage? = nil
    @State private var searchQuery: String = ""

    private let dayCycleTimer = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            if let snapshot = staticSceneImage {
                Image(nsImage: snapshot)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fill)
                    .ignoresSafeArea()
            } else {
                // Full-Window Real-Scale 3D Continent & Archipelago Flyover Map
                IsometricSceneView(
                    timeOfDay: appState.timeOfDay,
                    season: appState.selectedSeason,
                    selectedCategory: appState.selectedCategory,
                    activeTransitLayers: appState.activeTransitLayers,
                    selectedSight: appState.selectedSight,
                    itinerarySights: appState.itinerarySights,
                    autoOrbit: appState.autoOrbit,
                    cameraCommand: appState.cameraCommand,
                    cameraToken: appState.cameraToken,
                    telemetry: appState.telemetry,
                    onSelectSight: { sight in
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                            appState.selectedSight = sight
                        }
                    }
                )
                .ignoresSafeArea()
            }

            // Subtle top vignette so macOS traffic lights & top pills read effortlessly over bright noon water
            VStack {
                LinearGradient(
                    colors: [Color.black.opacity(0.38), Color.clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 82)
                .allowsHitTesting(false)
                Spacer()
            }
            .ignoresSafeArea()

            // Floating Native macOS Map HUD
            VStack(spacing: 12) {
                topControlBar
                    .padding(.top, 10)
                    .padding(.leading, 80)
                    .padding(.trailing, 14)

                HStack(alignment: .bottom, spacing: 14) {
                    if appState.showPlannerDrawer {
                        leftTripDock
                            .transition(.move(edge: .leading).combined(with: .opacity))
                    }

                    Spacer(minLength: 8)

                    if let sight = appState.selectedSight {
                        selectedSightCallout(sight)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

                    Spacer(minLength: 8)

                    rightMapControls
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .padding(.horizontal, 14)
                .padding(.bottom, 14)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(WaikikiTheme.abyss)
        .onReceive(dayCycleTimer) { _ in
            guard appState.autoDayCycle else { return }
            let next = appState.timeOfDay + 0.055
            appState.timeOfDay = next >= 24.0 ? next - 24.0 : next
        }
    }

    // MARK: - Top Floating Bar
    private var topControlBar: some View {
        HStack(spacing: 8) {
            Button {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                    appState.showPlannerDrawer.toggle()
                }
            } label: {
                Image(systemName: "sidebar.left")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(appState.showPlannerDrawer ? WaikikiTheme.goldLight : WaikikiTheme.ivory)
                    .frame(width: 30, height: 28)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(appState.showPlannerDrawer ? WaikikiTheme.gold.opacity(0.24) : Color.white.opacity(0.07))
                    )
            }
            .buttonStyle(.plain)
            .help("Toggle Travel Route Dock")

            // Sight Category Filter Pills
            HStack(spacing: 3) {
                ForEach(SightCategory.allCases) { cat in
                    let active = appState.selectedCategory == cat
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            appState.selectedCategory = cat
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: cat.icon)
                                .font(.system(size: 10.5, weight: .semibold))
                            Text(shortCategoryTitle(cat))
                                .font(.system(size: 11.5, weight: active ? .bold : .medium, design: .rounded))
                        }
                        .foregroundStyle(active ? WaikikiTheme.abyss : WaikikiTheme.ivory.opacity(0.88))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(
                            Capsule()
                                .fill(active ? cat.tint : Color.clear)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .waikikiGlass(cornerRadius: 18)

            Spacer(minLength: 6)

            // Season Pills
            HStack(spacing: 3) {
                ForEach(SeasonKind.allCases) { season in
                    let active = appState.selectedSeason == season
                    Button {
                        withAnimation(.easeInOut(duration: 0.22)) {
                            appState.selectedSeason = season
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: season.icon)
                                .font(.system(size: 10.5, weight: .semibold))
                            Text(season.rawValue)
                                .font(.system(size: 11.5, weight: active ? .bold : .medium, design: .rounded))
                        }
                        .foregroundStyle(active ? WaikikiTheme.abyss : WaikikiTheme.ivory.opacity(0.86))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(
                            Capsule()
                                .fill(active ? season.accent : Color.clear)
                        )
                    }
                    .buttonStyle(.plain)
                    .help("\(season.rawValue) (\(season.months)): \(season.compactHint)")
                }
            }
            .padding(3)
            .waikikiGlass(cornerRadius: 18)

            // Live 24h Solar & Night Cycle Scrubber
            HStack(spacing: 7) {
                Button {
                    appState.autoDayCycle.toggle()
                } label: {
                    Image(systemName: appState.autoDayCycle ? "pause.circle.fill" : timeIcon)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(appState.isNightLighting ? WaikikiTheme.goldLight : Color(red: 1.0, green: 0.84, blue: 0.36))
                }
                .buttonStyle(.plain)
                .help("Animate 24-Hour Sun and City Lights Cycle (⌘L)")

                Slider(value: $appState.timeOfDay, in: 0...23.95)
                    .controlSize(.mini)
                    .frame(width: 78)
                    .tint(appState.isNightLighting ? WaikikiTheme.tealLight : WaikikiTheme.goldLight)

                Button {
                    appState.autoDayCycle = false
                    withAnimation(.easeInOut(duration: 0.25)) {
                        if appState.timeOfDay < 15.0 {
                            appState.timeOfDay = 18.2 // Golden Sunset
                        } else if appState.timeOfDay < 20.0 {
                            appState.timeOfDay = 21.8 // Lagoon Night
                        } else {
                            appState.timeOfDay = 12.0 // Tropical Noon
                        }
                    }
                } label: {
                    Text(appState.formattedClock)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(WaikikiTheme.ivory)
                }
                .buttonStyle(.plain)
                .help("Click to cycle Noon · Sunset · Night")
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .waikikiGlass(cornerRadius: 18)
        }
    }

    private var timeIcon: String {
        if appState.timeOfDay >= 6.2 && appState.timeOfDay < 17.2 {
            return "sun.max.fill"
        } else if appState.timeOfDay >= 17.2 && appState.timeOfDay <= 19.3 {
            return "sunset.fill"
        } else {
            return "moon.stars.fill"
        }
    }

    private func shortCategoryTitle(_ cat: SightCategory) -> String {
        switch cat {
        case .all: return "All"
        case .architecture: return "Skyline"
        case .monuments: return "History"
        case .nature: return "Nature"
        case .skiAndIslands: return "Ski and Isles"
        case .transit: return "Hubs"
        }
    }

    // MARK: - Left Compact Travel Planner Dock
    private var leftTripDock: some View {
        VStack(alignment: .leading, spacing: 10) {
            // 6 Quick Region Fly-To Tiles
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 5), GridItem(.flexible(), spacing: 5), GridItem(.flexible(), spacing: 5)], spacing: 5) {
                ForEach(MapRegionFocus.allCases) { region in
                    Button {
                        appState.focusRegion(region)
                    } label: {
                        VStack(spacing: 3) {
                            Image(systemName: region.icon)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(WaikikiTheme.tealLight)
                            Text(region.rawValue)
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .foregroundStyle(WaikikiTheme.ivory)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(Color.white.opacity(0.055))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .stroke(Color.white.opacity(0.08), lineWidth: 0.8)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            Divider().overlay(Color.white.opacity(0.10))

            // Active Trip Route Header
            HStack(spacing: 6) {
                Label("TRIP ROUTE", systemImage: "point.topleft.down.curvedto.point.bottomright.up.fill")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .tracking(1.1)
                    .foregroundStyle(WaikikiTheme.goldLight)

                Text("\(appState.itinerarySights.count)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(WaikikiTheme.abyss)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1.5)
                    .background(Capsule().fill(WaikikiTheme.goldLight))

                Spacer()

                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                        appState.applySeasonPreset(appState.selectedSeason)
                    }
                } label: {
                    Image(systemName: "wand.and.stars")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(appState.selectedSeason.accent)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Color.white.opacity(0.08)))
                }
                .buttonStyle(.plain)
                .help("Load Recommended \(appState.selectedSeason.rawValue) Route")

                Button {
                    appState.toggleTour()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: appState.isTouring ? "stop.fill" : "play.fill")
                            .font(.system(size: 9.5, weight: .bold))
                        Text(appState.isTouring ? "Stop" : "Fly")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(WaikikiTheme.abyss)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4.5)
                    .background(
                        Capsule()
                            .fill(appState.isTouring ? WaikikiTheme.coral : WaikikiTheme.goldLight)
                    )
                }
                .buttonStyle(.plain)
                .help("Fly 3D Camera Along Your Trip Route (⌘T)")
            }

            // Route Stops & Live Multi-Modal Transit Legs
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 3) {
                    let stops = appState.itinerarySights
                    let legs = appState.itineraryLegs

                    if stops.isEmpty {
                        Text("Click + on any sight below or tap a 3D landmark to build your route.")
                            .font(.system(size: 11))
                            .foregroundStyle(WaikikiTheme.mist.opacity(0.75))
                            .padding(.vertical, 10)
                    } else {
                        ForEach(Array(stops.enumerated()), id: \.element.id) { idx, stop in
                            routeStopRow(index: idx, total: stops.count, sight: stop)

                            if idx < legs.count {
                                transitLegRow(legs[idx])
                            }
                        }
                    }
                }
            }
            .frame(maxHeight: 230)

            Divider().overlay(Color.white.opacity(0.10))

            // Quick Search & Sight Explorer List
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 11))
                    .foregroundStyle(WaikikiTheme.mist.opacity(0.7))
                TextField("Find landmark or island…", text: $searchQuery)
                    .textFieldStyle(.plain)
                    .font(.system(size: 11.5))
                    .foregroundStyle(WaikikiTheme.ivory)
                if !searchQuery.isEmpty {
                    Button {
                        searchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(WaikikiTheme.mist.opacity(0.7))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5.5)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.black.opacity(0.24))
            )

            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: 4) {
                    ForEach(filteredSights) { sight in
                        sightPickerRow(sight)
                    }
                }
            }
            .frame(maxHeight: .infinity)
        }
        .padding(11)
        .frame(width: 282)
        .frame(maxHeight: .infinity)
        .waikikiGlass(cornerRadius: 18)
    }

    private var filteredSights: [WaikikiSight] {
        WaikikiData.sights.filter { s in
            let catOK = appState.selectedCategory == .all || s.category == appState.selectedCategory
            if !catOK { return false }
            let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
            if q.isEmpty { return true }
            return s.name.localizedCaseInsensitiveContains(q)
                || s.province.rawValue.localizedCaseInsensitiveContains(q)
                || s.badge1.localizedCaseInsensitiveContains(q)
        }
    }

    private func routeStopRow(index: Int, total: Int, sight: WaikikiSight) -> some View {
        let isSelected = appState.selectedSight?.id == sight.id
        return HStack(spacing: 7) {
            Text("\(index + 1)")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(WaikikiTheme.abyss)
                .frame(width: 17, height: 17)
                .background(Circle().fill(WaikikiTheme.goldLight))

            Button {
                appState.focusSight(sight)
            } label: {
                HStack(spacing: 5) {
                    Text(sight.name)
                        .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(isSelected ? WaikikiTheme.goldLight : WaikikiTheme.ivory)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                }
            }
            .buttonStyle(.plain)

            HStack(spacing: 2) {
                if index > 0 {
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            appState.moveStop(at: index, offset: -1)
                        }
                    } label: {
                        Image(systemName: "chevron.up")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(WaikikiTheme.mist)
                            .frame(width: 16, height: 16)
                    }
                    .buttonStyle(.plain)
                }
                if index < total - 1 {
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            appState.moveStop(at: index, offset: 1)
                        }
                    } label: {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(WaikikiTheme.mist)
                            .frame(width: 16, height: 16)
                    }
                    .buttonStyle(.plain)
                }
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        appState.toggleInItinerary(sight)
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(WaikikiTheme.mist.opacity(0.8))
                        .frame(width: 16, height: 16)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isSelected ? WaikikiTheme.gold.opacity(0.20) : Color.white.opacity(0.05))
        )
    }

    private func transitLegRow(_ leg: TransitLeg) -> some View {
        HStack(spacing: 6) {
            Rectangle()
                .fill(leg.layer.color.opacity(0.55))
                .frame(width: 1.5, height: 14)
                .padding(.leading, 14)

            Image(systemName: leg.icon)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(leg.layer.color)

            Text(leg.mode)
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(WaikikiTheme.mist)
                .lineLimit(1)

            Spacer()

            Text(leg.duration)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(leg.layer.color)
        }
        .padding(.trailing, 6)
    }

    private func sightPickerRow(_ sight: WaikikiSight) -> some View {
        let isSelected = appState.selectedSight?.id == sight.id
        let inRoute = appState.isInItinerary(sight.id)
        let isPeak = sight.isPeak(in: appState.selectedSeason)

        return HStack(spacing: 7) {
            Button {
                appState.focusSight(sight)
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: sight.icon)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(sight.category.tint)
                        .frame(width: 20, height: 20)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(sight.category.tint.opacity(0.15))
                        )

                    VStack(alignment: .leading, spacing: 1) {
                        HStack(spacing: 4) {
                            Text(sight.name)
                                .font(.system(size: 11.5, weight: .medium, design: .rounded))
                                .foregroundStyle(isSelected ? WaikikiTheme.goldLight : WaikikiTheme.ivory)
                                .lineLimit(1)
                            if isPeak {
                                Circle()
                                    .fill(appState.selectedSeason.accent)
                                    .frame(width: 5, height: 5)
                                    .help("Peak in \(appState.selectedSeason.rawValue)")
                            }
                        }
                        Text("\(sight.province.rawValue) · \(sight.badge1)")
                            .font(.system(size: 9.5))
                            .foregroundStyle(WaikikiTheme.mist.opacity(0.75))
                            .lineLimit(1)
                    }
                    Spacer(minLength: 2)
                }
            }
            .buttonStyle(.plain)

            Button {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.82)) {
                    appState.toggleInItinerary(sight)
                }
            } label: {
                Image(systemName: inRoute ? "checkmark.circle.fill" : "plus.circle")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(inRoute ? WaikikiTheme.goldLight : WaikikiTheme.mist.opacity(0.75))
            }
            .buttonStyle(.plain)
            .help(inRoute ? "Remove from Trip Route" : "Add to Trip Route")
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4.5)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isSelected ? Color.white.opacity(0.10) : Color.clear)
        )
    }

    // MARK: - Bottom-Center Compact Sight Callout (Visual & Crisp)
    private func selectedSightCallout(_ sight: WaikikiSight) -> some View {
        let inRoute = appState.isInItinerary(sight.id)
        let peak = sight.isPeak(in: appState.selectedSeason)

        return HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(sight.category.tint.opacity(0.18))
                    .frame(width: 42, height: 42)
                Image(systemName: sight.icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(sight.category.tint)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(sight.name)
                        .font(.system(size: 14.5, weight: .bold, design: .rounded))
                        .foregroundStyle(WaikikiTheme.ivory)
                        .lineLimit(1)

                    Text(sight.province.rawValue.uppercased())
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .tracking(0.8)
                        .foregroundStyle(sight.province.color)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(sight.province.color.opacity(0.16)))

                    if peak {
                        HStack(spacing: 3) {
                            Image(systemName: appState.selectedSeason.icon)
                                .font(.system(size: 8.5, weight: .bold))
                            Text("PEAK")
                                .font(.system(size: 8.5, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(WaikikiTheme.abyss)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(appState.selectedSeason.accent))
                    }
                }

                Text(sight.tagLine)
                    .font(.system(size: 11.5))
                    .foregroundStyle(WaikikiTheme.mist)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    microBadge(sight.badge1, tint: WaikikiTheme.goldLight)
                    microBadge(sight.badge2, tint: WaikikiTheme.tealLight)
                }
            }

            Spacer(minLength: 4)

            VStack(spacing: 5) {
                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.82)) {
                        appState.toggleInItinerary(sight)
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: inRoute ? "checkmark" : "plus")
                            .font(.system(size: 10, weight: .bold))
                        Text(inRoute ? "In Route" : "Add Stop")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(inRoute ? WaikikiTheme.goldLight : WaikikiTheme.abyss)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5.5)
                    .background(
                        Capsule()
                            .fill(inRoute ? WaikikiTheme.gold.opacity(0.22) : WaikikiTheme.goldLight)
                    )
                    .overlay(
                        Capsule()
                            .stroke(WaikikiTheme.goldLight.opacity(inRoute ? 0.55 : 0), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)

                HStack(spacing: 5) {
                    Button {
                        appState.focusSight(sight)
                    } label: {
                        Image(systemName: "scope")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(WaikikiTheme.ivory)
                            .frame(width: 26, height: 22)
                            .background(Capsule().fill(Color.white.opacity(0.09)))
                    }
                    .buttonStyle(.plain)
                    .help("Zoom Close to 3D Structure")

                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            appState.selectedSight = nil
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(WaikikiTheme.mist)
                            .frame(width: 26, height: 22)
                            .background(Capsule().fill(Color.white.opacity(0.07)))
                    }
                    .buttonStyle(.plain)
                    .help("Dismiss")
                }
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .frame(maxWidth: 495)
        .waikikiGlass(cornerRadius: 18, highlight: sight.category.tint.opacity(0.35))
    }

    private func microBadge(_ text: String, tint: Color) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold, design: .rounded))
            .foregroundStyle(tint)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(Capsule().fill(tint.opacity(0.13)))
    }

    // MARK: - Right Floating Transit Toggles, Camera Controls & Radar
    private var rightMapControls: some View {
        VStack(alignment: .trailing, spacing: 10) {
            // Live Animated 3D Transit Layer Toggles
            VStack(spacing: 4) {
                ForEach(TransitLayer.allCases) { layer in
                    let on = appState.activeTransitLayers.contains(layer)
                    Button {
                        appState.toggleTransitLayer(layer)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: layer.icon)
                                .font(.system(size: 11, weight: .semibold))
                                .frame(width: 14)
                            Text(layer.shortLabel)
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                        }
                        .foregroundStyle(on ? WaikikiTheme.abyss : WaikikiTheme.mist)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5.5)
                        .frame(width: 72, alignment: .leading)
                        .background(
                            Capsule()
                                .fill(on ? layer.color : Color.white.opacity(0.06))
                        )
                    }
                    .buttonStyle(.plain)
                    .help("Toggle Live 3D \(layer.rawValue)")
                }
            }
            .padding(5)
            .waikikiGlass(cornerRadius: 16)

            // Camera Quick Tool Strip
            HStack(spacing: 4) {
                mapIconButton(icon: "plus", active: false, help: "Zoom In") {
                    appState.stepZoom(factor: 0.68)
                }
                mapIconButton(icon: "minus", active: false, help: "Zoom Out") {
                    appState.stepZoom(factor: 1.45)
                }
                mapIconButton(icon: "rotate.3d", active: appState.autoOrbit, help: "Toggle 3D Auto-Orbit (⌘O)") {
                    appState.autoOrbit.toggle()
                }
                mapIconButton(icon: "globe.americas.fill", active: false, help: "Full Waikiki Continent View (⌘0)") {
                    appState.focusRegion(.fullNation)
                }
            }
            .padding(5)
            .waikikiGlass(cornerRadius: 14)

            // Interactive Vector Coastline Radar Mini-Map
            MiniMapRadarView(telemetry: appState.telemetry)
        }
    }

    private func mapIconButton(icon: String, active: Bool, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(active ? WaikikiTheme.abyss : WaikikiTheme.ivory)
                .frame(width: 31, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(active ? WaikikiTheme.goldLight : Color.white.opacity(0.07))
                )
        }
        .buttonStyle(.plain)
        .help(help)
    }
}
