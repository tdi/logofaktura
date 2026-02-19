import AppKit
import SwiftUI

@main
struct LogoFakturaApp: App {
    var body: some Scene {
        WindowGroup {
            MainView()
        }
        .defaultSize(width: 420, height: 520)

        Settings {
            SettingsView()
        }
    }
}
