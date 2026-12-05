import AppKit
import Observation

/// Uygulama tercihleri: dil ve görünüm. UserDefaults'ta saklanır.
@Observable
final class AppSettings {
    static let shared = AppSettings()

    enum Language: String, CaseIterable, Identifiable {
        case system, turkish, english
        var id: String { rawValue }
    }

    enum Appearance: String, CaseIterable, Identifiable {
        case system, light, dark
        var id: String { rawValue }
    }

    var language: Language {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: "Language") }
    }

    var appearance: Appearance {
        didSet {
            UserDefaults.standard.set(appearance.rawValue, forKey: "Appearance")
            applyAppearance()
        }
    }

    private init() {
        let d = UserDefaults.standard
        language = Language(rawValue: d.string(forKey: "Language") ?? "") ?? .system
        appearance = Appearance(rawValue: d.string(forKey: "Appearance") ?? "") ?? .system
    }

    /// Arayüz İngilizce mi? "Sistem" seçiliyse macOS'un birincil diline bakılır.
    var isEnglish: Bool {
        switch language {
        case .turkish: return false
        case .english: return true
        case .system: return !(Locale.preferredLanguages.first ?? "en").lowercased().hasPrefix("tr")
        }
    }

    /// Görünümü tüm pencerelere uygular. `nil` = sistemi izle.
    func applyAppearance() {
        switch appearance {
        case .system: NSApp?.appearance = nil
        case .light: NSApp?.appearance = NSAppearance(named: .aqua)
        case .dark: NSApp?.appearance = NSAppearance(named: .darkAqua)
        }
    }
}

/// Etkin dile göre metin seçer: `L("Kaydet", "Save")`.
/// SwiftUI görünümleri `language` özelliğini okuduğu için dil değişince otomatik yenilenir.
func L(_ tr: String, _ en: String) -> String {
    AppSettings.shared.isEnglish ? en : tr
}

/// Yüzde biçimi: Türkçede "%85", İngilizcede "85%".
func percent(_ v: Int) -> String {
    AppSettings.shared.isEnglish ? "\(v)%" : "%\(v)"
}
