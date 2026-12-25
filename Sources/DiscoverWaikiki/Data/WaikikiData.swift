import Foundation

enum WaikikiData {
    // 28 Real-Scale Sights positioned on actual extracted coastlines (X: -70..+70, Z: -90..+92)
    static let sights: [WaikikiSight] = [
        // MARK: - Nova Aurelia and Western Waikiki Capital Cluster
        WaikikiSight(
            id: "sky-city",
            name: "Sky City",
            tagLine: "956 m world's tallest tower and 6,600-light bay fountain",
            category: .architecture,
            province: .waikiki,
            badge1: "956 m · 220 Fl",
            badge2: "Free Metro L1",
            bestSeasons: [.winter, .spring, .autumn],
            x: -29.9, y: 5.8, z: -56.9,
            zoomDistance: 15.5,
            accentHex: "#20a4c8",
            icon: "building.2.fill"
        ),
        WaikikiSight(
            id: "mega-pyramid",
            name: "Mega Pyramid City",
            tagLine: "300 m solar-glass legislative ziggurat and hanging gardens",
            category: .architecture,
            province: .waikiki,
            badge1: "300 m · 120 MW",
            badge2: "Hyperloop · 4m",
            bestSeasons: [.winter, .spring],
            x: -26.8, y: 3.6, z: -60.0,
            zoomDistance: 16.0,
            accentHex: "#f5c46e",
            icon: "pyramid.fill"
        ),
        WaikikiSight(
            id: "infinity-tower",
            name: "Infinity Tower",
            tagLine: "420 m · 90° helical twisted glass tower on the lagoon",
            category: .architecture,
            province: .waikiki,
            badge1: "420 m · 90° Twist",
            badge2: "Tram Route 3",
            bestSeasons: [.winter, .spring, .autumn],
            x: -32.2, y: 3.9, z: -57.6,
            zoomDistance: 14.5,
            accentHex: "#6ba4d9",
            icon: "hurricane"
        ),
        WaikikiSight(
            id: "commercial-wgc",
            name: "Exchange and Skybridge",
            tagLine: "650 m Stock Exchange and World Government Skybridge Oasis",
            category: .architecture,
            province: .waikiki,
            badge1: "650 m · WNX",
            badge2: "Metro L1/L2",
            bestSeasons: [.winter, .spring, .autumn],
            x: -31.1, y: 4.5, z: -62.4,
            zoomDistance: 16.0,
            accentHex: "#2a8c83",
            icon: "chart.bar.fill"
        ),
        WaikikiSight(
            id: "clock-opera",
            name: "Clock Tower and Royal Opera",
            tagLine: "Coral-limestone belfry, Ducal Palace and acoustic Opera sails",
            category: .architecture,
            province: .waikiki,
            badge1: "210 m · Marina",
            badge2: "Water Taxi A",
            bestSeasons: [.winter, .spring],
            x: -28.2, y: 2.8, z: -56.1,
            zoomDistance: 14.5,
            accentHex: "#f5c46e",
            icon: "music.note.house.fill"
        ),
        WaikikiSight(
            id: "palm-island",
            name: "Palm Island and Hotel Khalifa",
            tagLine: "16-frond limestone island, coral breakwater and subsea rail",
            category: .skiAndIslands,
            province: .waikiki,
            badge1: "250 km/h Subsea",
            badge2: "Elevated Rail",
            bestSeasons: [.winter, .spring, .autumn],
            x: -32.6, y: 1.8, z: -52.4,
            zoomDistance: 16.5,
            accentHex: "#20a4c8",
            icon: "water.waves"
        ),
        WaikikiSight(
            id: "world-islands",
            name: "World Islands and Chameleon",
            tagLine: "130 continent-shaped isles, cable cars and marine labs",
            category: .skiAndIslands,
            province: .waikiki,
            badge1: "130 Isles",
            badge2: "Water Taxis",
            bestSeasons: [.winter, .spring, .autumn],
            x: -25.8, y: 1.6, z: -51.8,
            zoomDistance: 17.5,
            accentHex: "#88d49e",
            icon: "map.fill"
        ),

        // MARK: - Historic Monuments across Waikiki
        WaikikiSight(
            id: "aztec-pyramid",
            name: "Aztec Step Pyramid",
            tagLine: "2,000-year-old 24 m solstice-aligned terraced sanctuary",
            category: .monuments,
            province: .waikiki,
            badge1: "256 BC · 24 m",
            badge2: "Heritage Tram",
            bestSeasons: [.winter, .spring],
            x: -35.8, y: 2.4, z: -60.8,
            zoomDistance: 15.0,
            accentHex: "#c28a29",
            icon: "triangle.fill"
        ),
        WaikikiSight(
            id: "roman-quarter",
            name: "Roman Temple and 12-Gate Wall",
            tagLine: "100 color-shifting columns, Imperial Palace and intact wall",
            category: .monuments,
            province: .waikiki,
            badge1: "12 AD · UNESCO",
            badge2: "Old Forum Tram",
            bestSeasons: [.winter, .spring, .autumn],
            x: -33.6, y: 2.3, z: -62.9,
            zoomDistance: 15.5,
            accentHex: "#f5c46e",
            icon: "building.columns.fill"
        ),
        WaikikiSight(
            id: "william-castle",
            name: "William IV English Palace",
            tagLine: "76-room turreted castle estate and botanical parterres",
            category: .monuments,
            province: .waikiki,
            badge1: "76 State Rooms",
            badge2: "Coastal Rail",
            bestSeasons: [.winter, .spring, .autumn],
            x: -0.9, y: 2.5, z: -51.0,
            zoomDistance: 16.5,
            accentHex: "#88d49e",
            icon: "crown.fill"
        ),

        // MARK: - Caribbean Natural Wonders and Gateways
        WaikikiSight(
            id: "florida-maglev",
            name: "Miami–Waikiki Subsea Maglev",
            tagLine: "500 km/h undersea tunnel linking Florida straight to Waikiki",
            category: .transit,
            province: .waikiki,
            badge1: "500 km/h · 42m",
            badge2: "Every 20 min",
            bestSeasons: [.winter, .spring, .summer, .autumn],
            x: -26.6, y: 2.2, z: -76.2,
            zoomDistance: 26.0,
            accentHex: "#20a4c8",
            icon: "tram.tunnel.fill"
        ),
        WaikikiSight(
            id: "aurelia-airport",
            name: "Nova Aurelia Intl and Spaceport",
            tagLine: "6-continent air hub, orbital launch pad and 15s biometric gates",
            category: .transit,
            province: .waikiki,
            badge1: "15s Biometric",
            badge2: "Hyperloop Link",
            bestSeasons: [.winter, .spring, .summer, .autumn],
            x: -22.2, y: 2.4, z: -58.4,
            zoomDistance: 18.0,
            accentHex: "#6ba4d9",
            icon: "airplane.departure"
        ),
        WaikikiSight(
            id: "vinales-mogotes",
            name: "Viñales Karst Mogotes",
            tagLine: "420 m Jurassic limestone domes, royal palms and cave rivers",
            category: .nature,
            province: .waikiki,
            badge1: "420 m · 180/Day",
            badge2: "West Rail · 55m",
            bestSeasons: [.winter, .spring],
            x: -46.0, y: 2.7, z: -59.9,
            zoomDistance: 18.0,
            accentHex: "#4e8b5a",
            icon: "mountain.2.fill"
        ),
        WaikikiSight(
            id: "el-nicho",
            name: "El Nicho Travertine Falls",
            tagLine: "Stepped crystal pools inside Escambray cloud forests",
            category: .nature,
            province: .waikiki,
            badge1: "820 m · 110/Day",
            badge2: "Central Maglev",
            bestSeasons: [.winter, .spring],
            x: -14.5, y: 2.4, z: -55.8,
            zoomDistance: 17.5,
            accentHex: "#20a4c8",
            icon: "drop.fill"
        ),
        WaikikiSight(
            id: "blue-abyss",
            name: "Blue Abyss Oceanic Sinkhole",
            tagLine: "202 m circular indigo marine chasm and coral gardens",
            category: .nature,
            province: .waikiki,
            badge1: "-202 m · 40/Day",
            badge2: "Eco-Catamaran",
            bestSeasons: [.winter, .spring, .summer],
            x: 2.0, y: 1.4, z: -37.5,
            zoomDistance: 17.5,
            accentHex: "#20a4c8",
            icon: "drop.circle.fill"
        ),
        WaikikiSight(
            id: "kingston-cruise",
            name: "Kingston and Santiago Harbors",
            tagLine: "Deep-water Caribbean cruise terminals and yacht basins",
            category: .transit,
            province: .waikiki,
            badge1: "24/7 Liners",
            badge2: "Island Ferries",
            bestSeasons: [.winter, .spring],
            x: 8.6, y: 2.0, z: -33.0,
            zoomDistance: 20.0,
            accentHex: "#88d49e",
            icon: "ferry.fill"
        ),
        WaikikiSight(
            id: "haiti-glacier",
            name: "Haiti Glacier Ski Paradise",
            tagLine: "3,180 m sea-to-summit railway: morning powder, afternoon surf",
            category: .skiAndIslands,
            province: .waikiki,
            badge1: "3,180 m · 3S Lift",
            badge2: "45m Climb Rail",
            bestSeasons: [.summer, .winter],
            x: 34.5, y: 5.0, z: -42.5,
            zoomDistance: 20.0,
            accentHex: "#b8d7f2",
            icon: "snowflake"
        ),
        WaikikiSight(
            id: "lago-enriquillo",
            name: "Lago Enriquillo and Punta Cana",
            tagLine: "-45 m hypersaline flamingo rift lake and white coral coast",
            category: .nature,
            province: .waikiki,
            badge1: "-45 m · 90/Day",
            badge2: "East Island Rail",
            bestSeasons: [.winter, .spring],
            x: 47.0, y: 2.0, z: -38.8,
            zoomDistance: 20.0,
            accentHex: "#f5c46e",
            icon: "bird.fill"
        ),

        // MARK: - Amazonia Province (Real South American Coordinates)
        WaikikiSight(
            id: "mount-roraima",
            name: "Mount Roraima Cloud Mesa",
            tagLine: "2,810 m sheer pink-quartzite tepui cliffs and cloud waterfalls",
            category: .nature,
            province: .amazonia,
            badge1: "2,810 m · 50/Day",
            badge2: "Boa Vista Hop",
            bestSeasons: [.summer, .autumn],
            x: -16.7, y: 5.4, z: -14.2,
            zoomDistance: 21.0,
            accentHex: "#c95a41",
            icon: "cloud.fog.fill"
        ),
        WaikikiSight(
            id: "manaus-encontro",
            name: "Manaus and Encontro Waters",
            tagLine: "Two-toned river confluence, Anavilhanas 400 isles and air hub",
            category: .transit,
            province: .amazonia,
            badge1: "400 Isles · 75/Day",
            badge2: "2h40m Jet · Skiffs",
            bestSeasons: [.summer, .autumn],
            x: -14.5, y: 2.6, z: 1.7,
            zoomDistance: 22.0,
            accentHex: "#4e8b5a",
            icon: "ferry.fill"
        ),
        WaikikiSight(
            id: "belem-delta",
            name: "Belém and Amazon Delta Port",
            tagLine: "Atlantic-Amazon river liner gateway and bio-vault domes",
            category: .transit,
            province: .amazonia,
            badge1: "River Liners",
            badge2: "North Maglev",
            bestSeasons: [.summer, .autumn],
            x: 16.9, y: 2.4, z: -4.8,
            zoomDistance: 21.0,
            accentHex: "#20a4c8",
            icon: "ferry.fill"
        ),
        WaikikiSight(
            id: "lencois-dunes",
            name: "Lençóis Quartz Dune Lagoons",
            tagLine: "1,550 km² dazzling white dunes and turquoise rainwater pools",
            category: .nature,
            province: .amazonia,
            badge1: "1,550 km² · 120/Day",
            badge2: "Coastal Flight",
            bestSeasons: [.summer, .autumn],
            x: 28.5, y: 2.0, z: -1.5,
            zoomDistance: 20.0,
            accentHex: "#f5c46e",
            icon: "sun.horizon.fill"
        ),
        WaikikiSight(
            id: "pantanal",
            name: "Pantanal Imperial Wetland",
            tagLine: "195,000 km² mirror lagoons with jaguars and jabiru storks",
            category: .nature,
            province: .amazonia,
            badge1: "195k km²",
            badge2: "Electric Skiffs",
            bestSeasons: [.summer, .autumn],
            x: -4.2, y: 2.0, z: 34.5,
            zoomDistance: 22.0,
            accentHex: "#88d49e",
            icon: "leaf.fill"
        ),

        // MARK: - Brazilia Province (Real South American Coordinates)
        WaikikiSight(
            id: "chapada-grotto",
            name: "Chapada Crystal Grotto",
            tagLine: "1,120 m sandstone mesas and cobalt sunbeam cavern lake",
            category: .nature,
            province: .brazilia,
            badge1: "1,120 m · 65/Day",
            badge2: "Salvador Rail",
            bestSeasons: [.summer, .autumn],
            x: 37.5, y: 3.4, z: 29.5,
            zoomDistance: 20.0,
            accentHex: "#20a4c8",
            icon: "diamond.fill"
        ),
        WaikikiSight(
            id: "brasilia-cerrado",
            name: "Brasília and Cerrado Savanna",
            tagLine: "Modernist highland civic axis and golden flowering ipê plateau",
            category: .architecture,
            province: .brazilia,
            badge1: "Highland Hub",
            badge2: "Central Maglev",
            bestSeasons: [.summer, .autumn],
            x: 19.9, y: 3.4, z: 35.1,
            zoomDistance: 20.0,
            accentHex: "#f5c46e",
            icon: "building.columns.fill"
        ),
        WaikikiSight(
            id: "rio-disneyland",
            name: "Rio Harbor and Rio Disneyland",
            tagLine: "Copacabana Palace, cruise berths, Miapolis and theme park",
            category: .architecture,
            province: .brazilia,
            badge1: "Air · Sea · Rail",
            badge2: "24/7 Free Metro",
            bestSeasons: [.winter, .spring, .autumn],
            x: 31.1, y: 3.6, z: 56.4,
            zoomDistance: 19.0,
            accentHex: "#f5c46e",
            icon: "sparkles"
        ),
        WaikikiSight(
            id: "sao-paulo",
            name: "São Paulo Megacity Hub",
            tagLine: "Southern industrial skyline and high-speed maglev nexus",
            category: .transit,
            province: .brazilia,
            badge1: "48% GDP Engine",
            badge2: "Maglev Spine",
            bestSeasons: [.spring, .summer, .autumn],
            x: 18.6, y: 4.2, z: 56.9,
            zoomDistance: 19.0,
            accentHex: "#6ba4d9",
            icon: "tram.fill"
        ),
        WaikikiSight(
            id: "esmeralda-falls",
            name: "Rio Esmeralda Cataracts",
            tagLine: "180 m basalt horseshoe waterfalls and rainbow canyon skywalk",
            category: .nature,
            province: .brazilia,
            badge1: "180 m · 250/Day",
            badge2: "South Rail Spur",
            bestSeasons: [.spring, .autumn],
            x: 4.7, y: 3.0, z: 62.9,
            zoomDistance: 19.0,
            accentHex: "#2a8c83",
            icon: "drop.triangle.fill"
        ),
        WaikikiSight(
            id: "andes-val-daurelia",
            name: "Andes Val d'Aurelia Ski Peaks",
            tagLine: "3,200 m alpine palace, geothermal lagoon and sky observatory",
            category: .skiAndIslands,
            province: .brazilia,
            badge1: "3,200 m · 3S Lift",
            badge2: "Alpine Express",
            bestSeasons: [.summer],
            x: 8.5, y: 5.8, z: 75.5,
            zoomDistance: 21.0,
            accentHex: "#b8d7f2",
            icon: "snowflake"
        )
    ]

    static func sight(by id: String) -> WaikikiSight? {
        sights.first { $0.id == id }
    }

    static func transitLeg(from a: WaikikiSight, to b: WaikikiSight) -> TransitLeg {
        let ids = Set([a.id, b.id])
        let dist = hypot(a.x - b.x, a.z - b.z)

        if ids.contains("florida-maglev") && dist < 30 {
            return TransitLeg(id: "\(a.id)-\(b.id)", from: a, to: b, mode: "Undersea Maglev", icon: "tram.tunnel.fill", duration: "42m", layer: .rail)
        }
        if dist < 5.5 && a.province == .waikiki && b.province == .waikiki {
            if ids.contains("palm-island") || ids.contains("world-islands") {
                return TransitLeg(id: "\(a.id)-\(b.id)", from: a, to: b, mode: "Subsea Rail / Water Taxi", icon: "ferry.fill", duration: "10m", layer: .maritime)
            }
            if ids.contains("mega-pyramid") {
                return TransitLeg(id: "\(a.id)-\(b.id)", from: a, to: b, mode: "Public Hyperloop", icon: "bolt.horizontal.fill", duration: "4m", layer: .rail)
            }
            return TransitLeg(id: "\(a.id)-\(b.id)", from: a, to: b, mode: "Free 24/7 Metro", icon: "bus.fill", duration: "8m", layer: .urban)
        }
        if ids.contains("haiti-glacier") && dist < 24 {
            return TransitLeg(id: "\(a.id)-\(b.id)", from: a, to: b, mode: "Sea-to-Summit Rail", icon: "tram.fill", duration: "45m", layer: .rail)
        }
        if ids.contains("blue-abyss") || ids.contains("kingston-cruise") {
            if dist < 42 {
                return TransitLeg(id: "\(a.id)-\(b.id)", from: a, to: b, mode: "Caribbean Cruise / Ferry", icon: "ferry.fill", duration: "1h 50m", layer: .maritime)
            }
        }
        if a.province == b.province {
            switch a.province {
            case .waikiki:
                return TransitLeg(id: "\(a.id)-\(b.id)", from: a, to: b, mode: "Island Maglev", icon: "tram.tunnel.fill", duration: "48m", layer: .rail)
            case .amazonia:
                return TransitLeg(id: "\(a.id)-\(b.id)", from: a, to: b, mode: "River Liner / Eco-Hop", icon: "ferry.fill", duration: "1h 25m", layer: .maritime)
            case .brazilia:
                return TransitLeg(id: "\(a.id)-\(b.id)", from: a, to: b, mode: "High-Speed Maglev", icon: "tram.fill", duration: "55m", layer: .rail)
            }
        }
        let hours = max(1.5, Double(dist) / 38.0)
        let hInt = Int(hours)
        let mInt = Int((hours - Double(hInt)) * 60)
        return TransitLeg(id: "\(a.id)-\(b.id)", from: a, to: b, mode: "Express Jet", icon: "airplane", duration: "\(hInt)h \(max(10, mInt))m", layer: .aviation)
    }

    static func curatedTrip(for season: SeasonKind) -> [String] {
        switch season {
        case .winter:
            return ["florida-maglev", "sky-city", "roman-quarter", "palm-island", "blue-abyss", "haiti-glacier"]
        case .spring:
            return ["aurelia-airport", "mega-pyramid", "aztec-pyramid", "vinales-mogotes", "esmeralda-falls", "rio-disneyland"]
        case .summer:
            return ["aurelia-airport", "haiti-glacier", "mount-roraima", "manaus-encontro", "pantanal", "andes-val-daurelia"]
        case .autumn:
            return ["sky-city", "world-islands", "belem-delta", "lencois-dunes", "chapada-grotto", "rio-disneyland"]
        }
    }
}
