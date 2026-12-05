import SwiftUI

/// Üstten görünüşlü Magic Mouse çizimi.
struct MagicMouseView: View {
    var left: Double = 0
    var right: Double = 0
    /// Parmak konumu, -1...1 aralığında. `nil` ise dokunma yok.
    var touch: CGPoint? = nil
    var dimmed = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let shape = RoundedRectangle(cornerRadius: w * 0.49, style: .continuous)
            ZStack {
                shape
                    .fill(LinearGradient(
                        colors: dimmed ? [Color(white: 0.72), Color(white: 0.62)] : [Color(white: 0.985), Color(white: 0.9)],
                        startPoint: .top, endPoint: .bottom))
                    .shadow(color: .black.opacity(0.18), radius: w * 0.12, y: w * 0.08)

                // Sol / sağ tık vurguları (üst bölümün yarıları)
                HStack(spacing: 0) {
                    Color.accentColor.opacity(0.35 * left)
                    Color.accentColor.opacity(0.35 * right)
                }
                .frame(height: h * 0.44)
                .frame(maxHeight: .infinity, alignment: .top)
                .clipShape(shape)

                // Orta ayrım çizgisi
                Rectangle()
                    .fill(.black.opacity(0.12))
                    .frame(width: 1, height: h * 0.29)
                    .position(x: w / 2, y: h * 0.05 + h * 0.145)

                shape.strokeBorder(.black.opacity(0.12), lineWidth: 1)

                if let t = touch {
                    let p = CGPoint(x: w / 2 + t.x * w * 0.28, y: h * 0.42 + t.y * h * 0.26)
                    Circle().fill(Color.accentColor.opacity(0.25)).frame(width: w * 0.17).position(p)
                    Circle().fill(Color.accentColor).frame(width: w * 0.1).position(p)
                }
            }
        }
        .aspectRatio(0.56, contentMode: .fit)
    }
}

/// İnce, tek renkli pil halkası (normalde yeşil, azalınca sarı/kırmızı).
struct BatteryRing: View {
    var percent: Int?
    var lineWidth: CGFloat = 6

    var body: some View {
        let value = Double(percent ?? 0) / 100
        ZStack {
            Circle().stroke(.quaternary, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: value)
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.8), value: value)
            VStack(spacing: 0) {
                Text(percent.map(AppSettingsPercent.format) ?? "—")
                    .font(.system(size: 24, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                Text(L("Pil", "Battery"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var color: Color {
        switch percent ?? 100 {
        case ...10: return .red
        case ...20: return .yellow
        default: return .green
        }
    }
}

enum AppSettingsPercent {
    static func format(_ v: Int) -> String { percent(v) }
}

/// Dört çubuklu sinyal göstergesi.
struct SignalBars: View {
    var rssi: Int?

    var body: some View {
        let level: Int = {
            guard let r = rssi else { return 0 }
            if r > -55 { return 4 }
            if r > -65 { return 3 }
            if r > -75 { return 2 }
            return 1
        }()
        HStack(alignment: .bottom, spacing: 2) {
            ForEach(0..<4) { i in
                RoundedRectangle(cornerRadius: 1)
                    .fill(i < level ? Color.primary : Color.secondary.opacity(0.3))
                    .frame(width: 4, height: 5 + CGFloat(i) * 3.5)
            }
        }
    }
}

/// Sistem Ayarları'ndaki gibi: renkli kare içinde simge + başlık + açıklama.
struct SettingLabel: View {
    var symbol: String
    var title: String
    var detail: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Color.accentColor.gradient, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
