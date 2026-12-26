import SwiftUI
import AppKit

@main
struct DiscoverWaikikiApp: App {
    @StateObject private var appState = AppState()

    init() {
        let args = CommandLine.arguments
        if let idx = args.firstIndex(of: "--export-screenshots"), idx + 1 < args.count {
            let outDir = args[idx + 1]
            NSApplication.shared.setActivationPolicy(.accessory)
            DispatchQueue.main.async {
                ScreenshotExporter.exportAll(to: outDir)
                exit(0)
            }
            return
        }

        NSApplication.shared.setActivationPolicy(.regular)
        if let iconURL = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
           let iconImage = NSImage(contentsOf: iconURL) {
            NSApplication.shared.applicationIconImage = iconImage
        }
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    var body: some Scene {
        WindowGroup("Discover Waikiki") {
            ContentView()
                .environmentObject(appState)
                .frame(minWidth: 1120, minHeight: 720)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1480, height: 920)
        .commands {
            CommandMenu("Waikiki Map") {
                Button("Full Waikiki Map") { appState.focusRegion(.fullNation) }
                    .keyboardShortcut("0", modifiers: .command)
                Button("Nova Aurelia Metropolis") { appState.focusRegion(.novaAurelia) }
                    .keyboardShortcut("1", modifiers: .command)
                Button("Caribbean Archipelago") { appState.focusRegion(.caribbean) }
                    .keyboardShortcut("2", modifiers: .command)
                Button("Haiti Glacier Alps") { appState.focusRegion(.haitiSki) }
                    .keyboardShortcut("3", modifiers: .command)
                Button("Amazonia Province") { appState.focusRegion(.amazonia) }
                    .keyboardShortcut("4", modifiers: .command)
                Button("Brazilia South and Andes") { appState.focusRegion(.rioAndSouth) }
                    .keyboardShortcut("5", modifiers: .command)
                Divider()
                Button("Fly Trip Route") { appState.toggleTour() }
                    .keyboardShortcut("t", modifiers: .command)
                Button("Toggle Auto-Orbit") { appState.autoOrbit.toggle() }
                    .keyboardShortcut("o", modifiers: .command)
                Button("Animate 24h Sun Cycle") { appState.autoDayCycle.toggle() }
                    .keyboardShortcut("l", modifiers: .command)
                Button("Toggle Route Dock") { appState.showPlannerDrawer.toggle() }
                    .keyboardShortcut("s", modifiers: [.command, .option])
            }
        }
    }
}
