import Foundation
import Observation

/// macOS'un Magic Mouse ayarları. `defaults` ile okunur ve yazılır;
/// Sistem Ayarları › Fare ekranındaki seçeneklerle aynı anahtarlardır.
@Observable
final class MouseSettingsStore {
    enum ClickMode: String, CaseIterable, Identifiable {
        case off = "OneButton"
        case right = "TwoButton"
        case left = "TwoButtonSwapped"
        var id: String { rawValue }
    }

    var clickMode: ClickMode = .right
    var smartZoom = true
    var missionControl = true
    var swipePages = true
    var swipeApps = true
    var naturalScroll = true
    var momentum = true
    var horizontalScroll = true
    var tracking: Double = 1.0
    var scrollSpeed: Double = 0.3125

    /// Son yazma işleminin sonucu (arayüzde kısa bildirim için)
    var lastMessage: String?

    private static let mouseDomains = [
        "com.apple.AppleMultitouchMouse",
        "com.apple.driver.AppleBluetoothMultitouch.mouse",
    ]
    private static let global = "NSGlobalDomain"

    init() { load() }

    // MARK: Okuma

    func load() {
        let m = Self.mouseDomains[0]
        clickMode = read(m, "MouseButtonMode").flatMap(ClickMode.init(rawValue:)) ?? .right
        smartZoom = readInt(m, "MouseOneFingerDoubleTapGesture").map { $0 != 0 } ?? true
        missionControl = readInt(m, "MouseTwoFingerDoubleTapGesture").map { $0 != 0 } ?? true
        swipeApps = readInt(m, "MouseTwoFingerHorizSwipeGesture").map { $0 != 0 } ?? true
        momentum = readInt(m, "MouseMomentumScroll").map { $0 != 0 } ?? true
        horizontalScroll = readInt(m, "MouseHorizontalScroll").map { $0 != 0 } ?? true
        swipePages = readBool(Self.global, "AppleEnableMouseSwipeNavigateWithScrolls") ?? true
        naturalScroll = readBool(Self.global, "com.apple.swipescrolldirection") ?? true
        tracking = readDouble(Self.global, "com.apple.mouse.scaling") ?? 1.0
        scrollSpeed = readDouble(Self.global, "com.apple.scrollwheel.scaling") ?? 0.3125
    }

    // MARK: Yazma (her ayar değiştiğinde ilgili anahtar yazılır)

    func save(_ field: PartialKeyPath<MouseSettingsStore>) {
        switch field {
        case \.clickMode: writeMouse("MouseButtonMode", "-string", clickMode.rawValue)
        case \.smartZoom: writeMouse("MouseOneFingerDoubleTapGesture", "-int", smartZoom ? "1" : "0")
        case \.missionControl: writeMouse("MouseTwoFingerDoubleTapGesture", "-int", missionControl ? "3" : "0")
        case \.swipeApps: writeMouse("MouseTwoFingerHorizSwipeGesture", "-int", swipeApps ? "2" : "0")
        case \.momentum: writeMouse("MouseMomentumScroll", "-int", momentum ? "1" : "0")
        case \.horizontalScroll: writeMouse("MouseHorizontalScroll", "-int", horizontalScroll ? "1" : "0")
        case \.swipePages: write(Self.global, "AppleEnableMouseSwipeNavigateWithScrolls", "-bool", swipePages ? "true" : "false")
        case \.naturalScroll: write(Self.global, "com.apple.swipescrolldirection", "-bool", naturalScroll ? "true" : "false")
        case \.tracking: write(Self.global, "com.apple.mouse.scaling", "-float", String(format: "%.4f", tracking))
        case \.scrollSpeed: write(Self.global, "com.apple.scrollwheel.scaling", "-float", String(format: "%.4f", scrollSpeed))
        default: return
        }
        activate()
        lastMessage = L("Ayarlar kaydedildi", "Settings saved")
    }

    func resetToDefaults() {
        clickMode = .right
        smartZoom = true; missionControl = true; swipePages = true; swipeApps = true
        naturalScroll = true; momentum = true; horizontalScroll = true
        tracking = 1.0; scrollSpeed = 0.3125
        let all: [PartialKeyPath<MouseSettingsStore>] = [
            \.clickMode, \.smartZoom, \.missionControl, \.swipePages, \.swipeApps,
            \.naturalScroll, \.momentum, \.horizontalScroll, \.tracking, \.scrollSpeed,
        ]
        all.forEach(save)
    }

    // MARK: Yardımcılar

    private func read(_ domain: String, _ key: String) -> String? {
        let r = runCommand("/usr/bin/defaults", ["read", domain, key])
        guard r.success else { return nil }
        return String(decoding: r.output, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    }
    private func readInt(_ d: String, _ k: String) -> Int? { read(d, k).flatMap(Int.init) }
    private func readDouble(_ d: String, _ k: String) -> Double? { read(d, k).flatMap(Double.init) }
    private func readBool(_ d: String, _ k: String) -> Bool? {
        switch read(d, k) {
        case "1", "true", "YES": return true
        case "0", "false", "NO": return false
        default: return nil
        }
    }

    private func write(_ domain: String, _ key: String, _ type: String, _ value: String) {
        runCommand("/usr/bin/defaults", ["write", domain, key, type, value])
    }

    private func writeMouse(_ key: String, _ type: String, _ value: String) {
        Self.mouseDomains.forEach { write($0, key, type, value) }
    }

    /// Değişikliklerin oturumu kapatmadan uygulanmasını dener.
    private func activate() {
        let tool = "/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings"
        guard FileManager.default.fileExists(atPath: tool) else { return }
        DispatchQueue.global(qos: .utility).async { runCommand(tool, ["-u"]) }
    }
}
