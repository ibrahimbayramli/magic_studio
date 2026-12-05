import SwiftUI

/// Ayarlar penceresi (⌘,): dil ve görünüm.
struct SettingsView: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var s = settings

        Form {
            Picker(L("Dil", "Language"), selection: $s.language) {
                Text(L("Sistem", "System")).tag(AppSettings.Language.system)
                Text("Türkçe").tag(AppSettings.Language.turkish)
                Text("English").tag(AppSettings.Language.english)
            }
            Picker(L("Görünüm", "Appearance"), selection: $s.appearance) {
                Text(L("Sistem", "System")).tag(AppSettings.Appearance.system)
                Text(L("Açık", "Light")).tag(AppSettings.Appearance.light)
                Text(L("Koyu", "Dark")).tag(AppSettings.Appearance.dark)
            }
            .pickerStyle(.segmented)
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize()
    }
}
