import AppKit

enum AppIconLoader {
    static func load() -> NSImage? {
        // Load from asset catalog -- works both in Xcode and standalone .app
        if let icon = NSImage(named: "AppIcon") {
            return icon
        }
        // Fallback: load from bundle resources
        if let url = Bundle.main.url(forResource: "appicon", withExtension: "png"),
           let image = NSImage(contentsOf: url) {
            return image
        }
        return nil
    }
}
