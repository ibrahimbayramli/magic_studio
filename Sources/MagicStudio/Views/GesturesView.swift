import SwiftUI

struct GesturesView: View {
    @Environment(MouseSettingsStore.self) private var store

    var body: some View {
        @Bindable var s = store

        Form {
            Section(L("Tıklama ve Dokunma", "Click & Touch")) {
                Picker(selection: binding(\.clickMode)) {
                    Text(L("Kapalı", "Off")).tag(MouseSettingsStore.ClickMode.off)
                    Text(L("Sağ tarafa tıkla", "Click on Right Side")).tag(MouseSettingsStore.ClickMode.right)
                    Text(L("Sol tarafa tıkla", "Click on Left Side")).tag(MouseSettingsStore.ClickMode.left)
                } label: {
                    SettingLabel(symbol: "computermouse",
                                 title: L("İkincil Tıklama", "Secondary Click"),
                                 detail: L("Farenin bir tarafına tıklayarak içerik menüsünü açın",
                                           "Click one side of the mouse to open the context menu"))
                }
                .pickerStyle(.menu)

                toggle(\.smartZoom, "plus.magnifyingglass",
                       L("Akıllı Yakınlaştırma", "Smart Zoom"),
                       L("Tek parmakla çift dokunarak yakınlaştırın", "Double-tap with one finger to zoom"))
                toggle(\.missionControl, "rectangle.3.group",
                       "Mission Control",
                       L("İki parmakla çift dokunarak tüm pencereleri görün", "Double-tap with two fingers to see all windows"))
                toggle(\.swipePages, "arrow.left.arrow.right",
                       L("Sayfalar Arasında Kaydır", "Swipe Between Pages"),
                       L("Tek parmakla sola veya sağa kaydırın", "Swipe left or right with one finger"))
                toggle(\.swipeApps, "rectangle.on.rectangle",
                       L("Tam Ekran Uygulamalar Arasında Kaydır", "Swipe Between Full-Screen Apps"),
                       L("İki parmakla sola veya sağa kaydırın", "Swipe left or right with two fingers"))
            }

            Section(L("Kaydırma ve İmleç", "Scrolling & Pointer")) {
                toggle(\.naturalScroll, "arrow.up.arrow.down",
                       L("Doğal Kaydırma", "Natural Scrolling"),
                       L("İçerik parmağınızın hareket yönünü izler", "Content follows your finger"))
                toggle(\.momentum, "wind",
                       L("Momentum ile Kaydırma", "Momentum Scrolling"),
                       L("Parmağınızı kaldırınca kaydırma bir süre devam eder", "Scrolling continues briefly after lifting your finger"))
                toggle(\.horizontalScroll, "arrow.left.and.right",
                       L("Yatay Kaydırma", "Horizontal Scrolling"),
                       L("Fare yüzeyinde sola / sağa kaydırmaya izin ver", "Allow scrolling left / right"))

                LabeledContent {
                    Slider(value: $s.tracking, in: 0...3) { editing in
                        if !editing { store.save(\.tracking) }
                    }
                    .frame(width: 220)
                } label: {
                    SettingLabel(symbol: "cursorarrow.motionlines",
                                 title: L("İmleç Hızı", "Tracking Speed"),
                                 detail: L("İmlecin ne kadar hızlı hareket ettiği", "How fast the pointer moves"))
                }

                LabeledContent {
                    Slider(value: $s.scrollSpeed, in: 0...max(1, store.scrollSpeed)) { editing in
                        if !editing { store.save(\.scrollSpeed) }
                    }
                    .frame(width: 220)
                } label: {
                    SettingLabel(symbol: "speedometer",
                                 title: L("Kaydırma Hızı", "Scrolling Speed"),
                                 detail: L("Sayfaların ne kadar hızlı kaydığı", "How fast pages scroll"))
                }
            }

            Section {
                HStack {
                    Button(L("Sistemden Yeniden Oku", "Reload from System")) { store.load() }
                    Button(L("macOS Varsayılanları", "macOS Defaults")) { store.resetToDefaults() }
                }
            } footer: {
                Text(L("Bazı değişiklikler için fareyi kapatıp açmanız veya oturumu yeniden açmanız gerekebilir.",
                       "Some changes may require turning the mouse off and on, or logging out and back in."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    /// Değişince hemen diske yazan bağlama.
    private func binding<T>(_ key: ReferenceWritableKeyPath<MouseSettingsStore, T>) -> Binding<T> {
        Binding(
            get: { store[keyPath: key] },
            set: { store[keyPath: key] = $0; store.save(key) }
        )
    }

    private func toggle(_ key: ReferenceWritableKeyPath<MouseSettingsStore, Bool>,
                        _ symbol: String, _ title: String, _ detail: String) -> some View {
        Toggle(isOn: binding(key)) {
            SettingLabel(symbol: symbol, title: title, detail: detail)
        }
        .toggleStyle(.switch)
    }
}
