import SwiftUI

@main
struct MagicStudioApp: App {
    @State private var settings = AppSettings.shared
    @State private var monitor = DeviceMonitor()
    @State private var mouseSettings = MouseSettingsStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(settings)
                .environment(monitor)
                .environment(mouseSettings)
                .frame(minWidth: 860, minHeight: 560)
                .onAppear {
                    settings.applyAppearance()
                    monitor.start()
                }
        }
        .defaultSize(width: 1040, height: 680)

        Settings {
            SettingsView()
                .environment(settings)
        }
    }
}
