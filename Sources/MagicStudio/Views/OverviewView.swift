import SwiftUI

struct OverviewView: View {
    @Environment(DeviceMonitor.self) private var monitor

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            deviceCard
            Spacer()
        }
        .padding(24)
        .toolbar {
            ToolbarItem {
                Button {
                    monitor.refresh()
                } label: {
                    Label(L("Yenile", "Refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(monitor.isRefreshing)
                .help(L("Cihaz bilgilerini yenile", "Refresh device info"))
            }
        }
    }

    private var deviceCard: some View {
        HStack(spacing: 32) {
            MagicMouseView(dimmed: !(monitor.mouse?.connected ?? false))
                .frame(height: 170)
                .padding(.leading, 12)

            if let m = monitor.mouse {
                VStack(alignment: .leading, spacing: 6) {
                    Text(m.name)
                        .font(.title2.weight(.semibold))
                        .lineLimit(1)
                    Text(m.modelName)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 6) {
                        Circle().fill(m.connected ? .green : .red).frame(width: 8, height: 8)
                        Text(m.connected ? L("Bağlı", "Connected") : L("Bağlı değil", "Not connected"))
                    }
                    .padding(.top, 4)

                    HStack(spacing: 32) {
                        InfoItem(title: L("Sinyal", "Signal")) {
                            HStack(spacing: 8) {
                                SignalBars(rssi: m.rssi)
                                Text(m.rssi.map { "\($0) dBm" } ?? "—")
                            }
                        }
                        InfoItem(title: L("Bağlantı", "Connection")) {
                            Text(m.onCable ? L("Kablo", "Cable") : "Bluetooth")
                        }
                        InfoItem(title: L("Yazılım sürümü", "Firmware")) {
                            Text(m.firmware ?? "—").monospacedDigit()
                        }
                    }
                    .padding(.top, 14)
                }
                Spacer(minLength: 16)
                BatteryRing(percent: m.battery)
                    .frame(width: 120, height: 120)
                    .padding(.trailing, 8)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text(monitor.loaded ? L("Magic Mouse bulunamadı", "Magic Mouse not found") : L("Cihaz aranıyor…", "Searching for device…"))
                        .font(.title2.weight(.semibold))
                    Text(L("Bluetooth'un açık olduğundan ve farenin eşleştirildiğinden emin olun.",
                           "Make sure Bluetooth is on and the mouse is paired."))
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.separator))
    }
}

private struct InfoItem<Content: View>: View {
    var title: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            content
        }
    }
}
