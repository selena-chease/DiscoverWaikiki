import SwiftUI

enum SightCategory: String, CaseIterable, Identifiable {
    case all = "All"
    case architecture = "Architecture"
    case monuments = "Monuments"
    case nature = "Nature"
    case skiAndIslands = "Ski and Islands"
    case transit = "Transit Hubs"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .all: return "sparkles"
        case .architecture: return "building.2.fill"
        case .monuments: return "building.columns.fill"
        case .nature: return "leaf.fill"
        case .skiAndIslands: return "snowflake"
        case .transit: return "airplane"
        }
    }

    var tint: Color {
        switch self {
        case .all: return WaikikiTheme.ivory
        case .architecture: return WaikikiTheme.tealLight
        case .monuments: return WaikikiTheme.goldLight
        case .nature: return WaikikiTheme.emeraldLight
        case .skiAndIslands: return Color(red: 0.62, green: 0.86, blue: 1.0)
        case .transit: return Color(red: 0.98, green: 0.64, blue: 0.44)
        }
    }
}

enum MapRegionFocus: String, CaseIterable, Identifiable {
    case fullNation = "Full Map"
    case novaAurelia = "Nova Aurelia"
    case caribbean = "Caribbean"
    case haitiSki = "Haiti Alps"
    case amazonia = "Amazonia"
    case rioAndSouth = "Brazilia South"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .fullNation: return "globe.americas.fill"
        case .novaAurelia: return "building.2.fill"
        case .caribbean: return "sun.horizon.fill"
        case .haitiSki: return "mountain.2.fill"
        case .amazonia: return "leaf.fill"
        case .rioAndSouth: return "ferry.fill"
        }
    }

    // (x, z, distance, pitchRadians, yawRadians)
    var cameraPreset: (x: Float, z: Float, distance: Float, pitch: Float, yaw: Float) {
        switch self {
        case .fullNation: return (2.0, 2.0, 175.0, -0.78, 0.32)
        case .novaAurelia: return (-29.5, -57.5, 22.0, -0.60, 0.48)
        case .caribbean: return (-5.0, -52.0, 74.0, -0.68, 0.25)
        case .haitiSki: return (39.0, -41.0, 32.0, -0.58, -0.35)
        case .amazonia: return (-2.0, 4.0, 76.0, -0.68, 0.28)
        case .rioAndSouth: return (22.0, 56.0, 62.0, -0.64, 0.36)
        }
    }
}

enum TransitLayer: String, CaseIterable, Identifiable {
    case aviation = "Flights"
    case maritime = "Cruises and Ferries"
    case rail = "Maglev and Hyperloop"
    case urban = "City Metro and Cable"

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .aviation: return "Air"
        case .maritime: return "Sea"
        case .rail: return "Rail"
        case .urban: return "City"
        }
    }

    var icon: String {
        switch self {
        case .aviation: return "airplane"
        case .maritime: return "ferry.fill"
        case .rail: return "tram.tunnel.fill"
        case .urban: return "bus.fill"
        }
    }

    var color: Color {
        switch self {
        case .aviation: return WaikikiTheme.goldLight
        case .maritime: return WaikikiTheme.emeraldLight
        case .rail: return WaikikiTheme.tealLight
        case .urban: return Color(red: 0.72, green: 0.86, blue: 1.0)
        }
    }
}

enum Province: String, CaseIterable, Identifiable {
    case waikiki = "Waikiki"
    case amazonia = "Amazonia"
    case brazilia = "Brazilia"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .waikiki: return WaikikiTheme.tealLight
        case .amazonia: return WaikikiTheme.emeraldLight
        case .brazilia: return WaikikiTheme.goldLight
        }
    }
}

enum SeasonKind: String, CaseIterable, Identifiable {
    case winter = "Winter"
    case spring = "Spring"
    case summer = "Summer"
    case autumn = "Autumn"

    var id: String { rawValue }

    var months: String {
        switch self {
        case .winter: return "Dec–Feb"
        case .spring: return "Mar–May"
        case .summer: return "Jun–Aug"
        case .autumn: return "Sep–Nov"
        }
    }

    var icon: String {
        switch self {
        case .winter: return "sun.max.fill"
        case .spring: return "sparkles"
        case .summer: return "snowflake"
        case .autumn: return "wind"
        }
    }

    var accent: Color {
        switch self {
        case .winter: return WaikikiTheme.goldLight
        case .spring: return WaikikiTheme.tealLight
        case .summer: return Color(red: 0.56, green: 0.84, blue: 1.0)
        case .autumn: return WaikikiTheme.emeraldLight
        }
    }

    var compactHint: String {
        switch self {
        case .winter: return "28°C Dry Caribbean · Reefs and Islands Peak"
        case .spring: return "10 Mar National Day · Waterfalls and Heritage"
        case .summer: return "Andes and Haiti Powder · Dry Amazonia"
        case .autumn: return "Lençóis Turquoise Lagoons · Golden Savanna"
        }
    }
}

struct WaikikiSight: Identifiable, Hashable {
    let id: String
    let name: String
    let tagLine: String
    let category: SightCategory
    let province: Province
    let badge1: String
    let badge2: String
    let bestSeasons: [SeasonKind]
    let x: Float
    let y: Float
    let z: Float
    let zoomDistance: Float
    let accentHex: String
    let icon: String

    func isPeak(in season: SeasonKind) -> Bool {
        bestSeasons.contains(season)
    }
}

struct TransitLeg: Identifiable {
    let id: String
    let from: WaikikiSight
    let to: WaikikiSight
    let mode: String
    let icon: String
    let duration: String
    let layer: TransitLayer
}
