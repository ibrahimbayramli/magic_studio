import SwiftUI

enum Page: String, CaseIterable, Identifiable {
    case overview, gestures, playground
    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: return L("Genel Bakış", "Overview")
        case .gestures: return L("Hareketler", "Gestures")
        case .playground: return L("Test Alanı", "Playground")
        }
    }

    var symbol: String {
        switch self {
        case .overview: return "computermouse"
        case .gestures: return "hand.draw"
        case .playground: return "scope"
        }
    }
}

struct ContentView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(DeviceMonitor.self) private var monitor
    @State private var page: Page? = .overview

    var body: some View {
        // `language` okunur ki dil değişince tüm pencere yenilensin
        let _ = settings.language

        NavigationSplitView {
            List(Page.allCases, selection: $page) { p in
                Label(p.title, systemImage: p.symbol).tag(p)
            }
            .navigationSplitViewColumnWidth(min: 190, ideal: 210, max: 260)
            .safeAreaInset(edge: .bottom) {
                VStack(alignment: .leading, spacing: 12) {
                    SidebarPreferences()
                    Divider()
                    SidebarDeviceStatus()
                }
                .padding(12)
            }
        } detail: {
            Group {
                switch page ?? .overview {
                case .overview: OverviewView()
                case .gestures: GesturesView()
                case .playground: PlaygroundView()
                }
            }
            .navigationTitle((page ?? .overview).title)
        }
        .overlay(alignment: .bottom) { UpdateBanner() }
    }
}

/// Kenar çubuğunda görünüm ve dil seçimi (aynı ayarlar ⌘, penceresinde de var).
private struct SidebarPreferences: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var s = settings
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: "circle.lefthalf.filled")
                    .foregroundStyle(.secondary)
                    .frame(width: 16)
                    .help(L("Görünüm", "Appearance"))
                Picker(L("Görünüm", "Appearance"), selection: $s.appearance) {
                    Text(L("Sistem", "System")).tag(AppSettings.Appearance.system)
                    Text(L("Açık", "Light")).tag(AppSettings.Appearance.light)
                    Text(L("Koyu", "Dark")).tag(AppSettings.Appearance.dark)
                }
                .labelsHidden()
            }
            HStack(spacing: 8) {
                Image(systemName: "globe")
                    .foregroundStyle(.secondary)
                    .frame(width: 16)
                    .help(L("Dil", "Language"))
                Picker(L("Dil", "Language"), selection: $s.language) {
                    Text(L("Sistem dili", "System language")).tag(AppSettings.Language.system)
                    Text("Türkçe").tag(AppSettings.Language.turkish)
                    Text("English").tag(AppSettings.Language.english)
                }
                .labelsHidden()
            }
        }
        .pickerStyle(.menu)
        .controlSize(.small)
    }
}

/// Kenar çubuğunun altındaki küçük cihaz durumu.
private struct SidebarDeviceStatus: View {
    @Environment(DeviceMonitor.self) private var monitor

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "computermouse.fill")
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 2) {
                if let m = monitor.mouse {
                    Text(m.name).font(.callout).lineLimit(1)
                    HStack(spacing: 4) {
                        Circle().fill(m.connected ? .green : .red).frame(width: 6, height: 6)
                        Text(m.connected ? L("Bağlı", "Connected") : L("Bağlı değil", "Not connected"))
                        if let b = m.battery { Text("· \(percent(b))") }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                } else {
                    Text(monitor.loaded ? L("Magic Mouse yok", "No Magic Mouse") : L("Aranıyor…", "Searching…"))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

/// Yazılım sürümü değiştiğinde birkaç saniye görünen bildirim.
private struct UpdateBanner: View {
    @Environment(DeviceMonitor.self) private var monitor

    var body: some View {
        if let text = monitor.banner {
            Label(text, systemImage: "checkmark.circle.fill")
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.regularMaterial, in: Capsule())
                .padding(.bottom, 20)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .task {
                    try? await Task.sleep(for: .seconds(4))
                    withAnimation { monitor.banner = nil }
                }
        }
    }
}
