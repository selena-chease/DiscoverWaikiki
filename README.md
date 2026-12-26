# Discover Waikiki

**Discover Waikiki** is a native macOS 3D interactive travel atlas and multi-modal route planner for the **Sovereign Nation of Waikiki**—spanning the Caribbean archipelago (**Waikiki Province**), the equatorial rainforest basin (**Amazonia Province**), and the southern highlands, megacities, and Andean peaks (**Brazilia Province**).

Built with **SwiftUI**, **SceneKit**, and **Metal** for macOS 14+, it combines a 120 Hz spring-damped flyover camera with procedurally textured biomes, dynamic 4-season terrain and weather, a continuous 24-hour sun and city-lights cycle, inter-city highways and railways, realistic 3D vehicles, and an interactive trip route planner.

![Nova Aurelia Metropolis at Night](screenshots/01-nova-aurelia-night.png)

---

## App Screenshots

### Full Continental & Archipelago Flyover (Spring Bloom · Collapsed Dock)
All menus and HUD panels stay pinned cleanly to the screen edges even when the left planner dock is collapsed, giving an unobstructed North-up view across the Caribbean, Amazonia, and Brazilia.

![Continental Overview at Tropical Noon](screenshots/02-continental-overview-day.png)

### Multi-Stop Trip Route & Golden Autumn Savanna (Golden Sunset)
Build custom itineraries or load curated seasonal routes with automatic multi-modal transit legs, golden 3D route arcs, and articulated bullet trains running on ballasted steel tracks.

![Brazilia South & Trip Route at Sunset](screenshots/03-rio-brasilia-golden-sunset.png)

### Seasonal Alpine Powder & Live Snowfall (Summer / Austral Winter)
Selecting **Summer (Jun–Aug)** blankets the Southern Andean Cordillera and Southern Highlands in winter snowfields, frosts Araucaria pine forests, and triggers live alpine snowfall flurries around Val d'Aurelia's 3S gondola cableway.

![Andes Val d'Aurelia Ski Peaks in Summer Powder](screenshots/04-andes-ski-summer-powder.png)

### Amazonia Rainforest, Encontro Waters & Mount Roraima (Wet Season)
Explore the two-toned *Encontro das Águas* river confluence at Manaus (ink-black Rio Negro flowing alongside the sandy-ochre Solimões), catamaran river ferries, and Mount Roraima's cloud-ringed quartzite mesa.

![Amazonia Manaus Encontro Waters & Mount Roraima](screenshots/05-amazonia-encontro-roraima.png)

---

## Features

### 1. Real-Scale 3D Geography, Terrain & Coastlines
- **32 Extruded Geographic Regions**: Real-scale coastlines across Cuba, Jamaica, Hispaniola, the Bahamas, Florida, and 27 South American states, rendered with tangent-space normal-mapped terrain relief.
- **Layered Coasts & Reefs**: Golden sandy beach terraces, chamfered coastal and highland cliffs, island surf foam rings, shallow turquoise barrier reef shelves, coral atolls/cays, working seaports with gantry cranes and moored sailboats, and 6 headland lighthouses with rotating night searchlight cones.
- **Sculpted Elevation & Mountain Ranges**: Stepped interior highland plateaus (*Guiana Highlands*, *Planalto Central*, *Serra do Espinhaço*, *Southern Highlands*) and faceted 3D mountain ranges (*Sierra Maestra*, *Escambray*, *Blue Mountains*, *Cordillera Central*, *Serra da Mantiqueira*, *Serra do Mar*, and the *Andean Cordillera*).
- **Continental & Island River Systems**: Alluvial-banked river splines across the Amazon/Solimões, Rio Negro (*Encontro das Águas*), Madeira, Tapajós, Xingu, Tocantins-Araguaia, São Francisco, Paraguay, Paraná–Uruguay, Lake Paranoá, and Caribbean island rivers.

### 2. Dynamic 4-Season Nature & Biome Engine
Switching between **Winter**, **Spring**, **Summer**, and **Autumn** transforms terrain textures, 3D vegetation, snowlines, and hydrology across both hemispheres (and updates the radar mini-map to match):
- **Winter (Dec–Feb)**: Vivid dry-season Caribbean turquoise reefs, northern winter snowpack on Haiti Glacier, and peak southern rainy-season flooding across Amazonia and the Pantanal inland sea.
- **Spring (Mar–May)**: Flowering pink Tabebuia, Royal Poinciana, violet Jacaranda, and golden Ipê tree canopies, plus surging waterfall curtains and billowing mist at Rio Esmeralda and El Nicho.
- **Summer (Jun–Aug)**: Peak Austral winter snowpack and live falling snow flurries across the Andes and Haiti Alps, snow-frosted Southern Highlands and Araucaria conifers, and dry-season exposed golden river sandbars in Amazonia.
- **Autumn (Sep–Nov)**: Blazing golden-amber Cerrado savanna, sun-baked copper Caatinga dunes, brimming crystal-turquoise rainwater lagoons in Lençóis Maranhenses, and russet autumn foliage in northern subtropical groves.

### 3. Live 24-Hour Solar & Night Lighting Cycle
- Scrub smoothly from `00:00` to `23:59`, click the clock badge to cycle **Tropical Noon → Golden Sunset → Lagoon Night**, or press play (`⌘L`) for continuous solar animation.
- Dynamically modulates directional sun shadows, sky and horizon fog, counter-scrolling normal-mapped ocean colors, illuminated city street grids, skyscraper window facades, vehicle cabin lights, and lighthouse beams.

### 4. Realistic Multi-Modal Transport & Inter-City Road Network
- **Highways & Cable-Stayed Bridges (`Road`)**: Paved asphalt highways with lane markings, curbs, seamless junctions, and cable-stayed island bridges connecting cities across Cuba, Hispaniola, Amazonia, and Brazilia, populated with two-way cars, transit coaches, and freight semi-trucks.
- **Trains, Tracks & Subsea Maglev (`Rail`)**: Articulated multi-car high-speed trains with aerodynamic nose cones, bogies, headlights, and taillights running on ballasted sleeper tracks, concrete maglev guideways, glass-canopy rail stations, and a translucent ribbed **Miami–Waikiki Subsea Tunnel**.
- **Commercial Aviation (`Air`)**: Swept-wing airliners with winglets, under-wing turbofan engines, and port/starboard navigation lights climbing and descending along 3D flight arcs between **Nova Aurelia Intl & Orbital Spaceport** and regional airports.
- **Maritime Fleet (`Sea`)**: Multi-deck ocean cruise liners (tapered V-bows, red waterlines, lit balcony decks, top-deck pools, twin funnels, and stern wakes), intermodal container cargo ships, and twin-hull catamaran river ferries.

### 5. 28 Detailed Landmarks & Populated Urban Skylines
- **13 Urban Districts** with illuminated street grids, stepped modern glass towers, and terracotta-roofed colonial quarters (*Nova Aurelia / Havana*, *Miami*, *Santiago*, *Kingston*, *Santo Domingo*, *Manaus*, *Belém*, *Fortaleza*, *Recife*, *Salvador*, *Belo Horizonte*, *São Paulo*, and *Rio de Janeiro*).
- **Signature Landmarks** including the 956 m *Sky City* & musical fountain, *Mega Pyramid City*, *Infinity Tower*, *Palm Island* frond villas & Atlantis wings, *Roman 12-Gate Fortified Quarter*, *Aztec Step Pyramid*, *Nova Aurelia Orbital Spaceport* with rocket gantry, *Brasília Plano Piloto* & *JK Bridge*, *Rio Corcovado Christ the Redeemer*, *Sugarloaf* & *Val d'Aurelia* tensioned aerial cableways, and *Rio Esmeralda Cataracts*.

### 6. Interactive Trip Route Planner & Topographic Radar
- **Trip Route Builder**: Starts clean with an empty route by default—click `+` on any sight, tap any 3D landmark, or click the magic wand to load a curated seasonal itinerary. Reorder stops to compute live multi-modal transit durations and press **Fly** (`⌘T`) for an automated 3D camera tour.
- **Vector Radar Mini-Map**: Displays real-time camera viewport position, zoom span in km, heading frustum, seasonal biome fills, rivers, and highways. Click or drag anywhere on the radar to scrub the 3D camera instantaneously.

---

## Controls & Keyboard Shortcuts

| Action | Input / Shortcut |
| :--- | :--- |
| **Pan Map** | Left-click + drag, `W` `A` `S` `D`, or Arrow keys |
| **Rotate / Tilt Camera** | Right-click + drag, `⌥ Option` + drag, or `⌘ Command` + drag |
| **Zoom (Cursor-Anchored)** | Trackpad pinch, scroll wheel, `+` / `-` keys, or HUD zoom buttons |
| **Select & Focus Landmark** | Click any 3D building/crystal beacon or select from the left explorer |
| **Instant Radar Scrub** | Click or drag anywhere inside the bottom-right **RADAR** mini-map |
| **Full Waikiki Map** | `⌘0` |
| **Region Presets** | `⌘1` Nova Aurelia · `⌘2` Caribbean · `⌘3` Haiti Alps · `⌘4` Amazonia · `⌘5` Brazilia South |
| **Fly Trip Route Tour** | `⌘T` |
| **Toggle 3D Auto-Orbit** | `⌘O` |
| **Animate 24h Sun Cycle** | `⌘L` |
| **Toggle Left Route Dock** | `⌥⌘S` (or top-left sidebar button) |

---

## Building & Running

### Requirements
- **macOS 14.0 (Sonoma)** or newer
- **Swift 5.9+** / Xcode Command Line Tools

### Build Native `.app` Bundle
```bash
./build_app.sh
open DiscoverWaikiki.app
```

### Run Directly via Swift Package Manager
```bash
swift run -c release
```

### Regenerate Retina App Screenshots
```bash
./DiscoverWaikiki.app/Contents/MacOS/DiscoverWaikiki --export-screenshots ./screenshots
```

---

## Project Structure

```text
DiscoverWaikiki/
├── Package.swift
├── build_app.sh                  # Release build & macOS .app bundle packager (.icns + Info.plist)
├── generate_icon.swift           # Native macOS squircle AppIcon generator
├── screenshots/                  # 2x Retina showcase screenshots
└── Sources/DiscoverWaikiki/
    ├── DiscoverWaikikiApp.swift  # App entry point, window configuration & menu commands
    ├── Data/
    │   ├── GeographyData.swift   # 32 real-scale regional coastline polygon loops & elevations
    │   └── WaikikiData.swift     # 28 landmarks, multi-modal transit leg solver & seasonal presets
    ├── Models/
    │   └── WaikikiModels.swift   # Categories, provinces, seasons, transit layers & camera presets
    ├── Scene3D/
    │   ├── IsometricSceneView.swift  # 120 Hz spring-damped Metal FlyoverSCNView & input controller
    │   ├── TextureFactory.swift      # Procedural facades, normal maps, asphalt, tracks & seasonal biomes
    │   └── WaikikiSceneBuilder.swift # 3D world, terrain, rivers, cities, landmarks & animated vehicles
    ├── State/
    │   └── AppState.swift        # Observable app state, itinerary manager, tour flight & telemetry
    ├── Theme/
    │   └── WaikikiTheme.swift    # Color palette & native translucent glass HUD modifiers
    └── Views/
        ├── ContentView.swift         # Edge-pinned floating HUD, top pills, route dock & sight callout
        ├── MiniMapRadarView.swift    # Interactive seasonal biome, river & highway radar mini-map
        └── ScreenshotExporter.swift  # Deterministic Metal 4x-MSAA + NSHostingView screenshot exporter
```
