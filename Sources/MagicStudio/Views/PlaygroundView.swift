import AppKit
import Observation
import SwiftUI

// MARK: - Model

@Observable
final class PlaygroundModel {
    struct LogEntry: Identifiable {
        let id = UUID()
        let time: Double
        let text: String
        let color: Color
    }

    var offset = CGSize.zero
    private(set) var velocity = CGVector.zero
    private(set) var velocityTime: Double = 0
    var peakSpeed: Double = 0
    var totalScroll: Double = 0
    var leftClicks = 0
    var rightClicks = 0
    var doubleClicks = 0
    var leftFlash: Double = -10
    var rightFlash: Double = -10
    var trail: [(point: CGPoint, time: Double)] = []
    var ripples: [(point: CGPoint, time: Double, color: Color)] = []
    var log: [LogEntry] = []

    private var gestureAccum = CGSize.zero
    private var gestureHadMomentum = false
    private var lastEventTimestamp: TimeInterval = 0
    private var endWork: DispatchWorkItem?

    static func now() -> Double { Date.timeIntervalSinceReferenceDate }

    /// Son olaydan bu yana sönümlenmiş hız (px/sn).
    func currentVelocity(at now: Double) -> CGVector {
        let k = exp(-6 * max(0, now - velocityTime))
        return CGVector(dx: velocity.dx * k, dy: velocity.dy * k)
    }

    func scroll(_ e: NSEvent) {
        let dx = e.scrollingDeltaX, dy = e.scrollingDeltaY
        guard dx != 0 || dy != 0 else { return }
        let now = Self.now()
        let dt = max(0.004, min(0.1, e.timestamp - lastEventTimestamp))
        lastEventTimestamp = e.timestamp

        offset.width += dx
        offset.height += dy
        totalScroll += hypot(dx, dy)

        let old = currentVelocity(at: now)
        velocity = CGVector(dx: old.dx * 0.5 + dx / dt * 0.5, dy: old.dy * 0.5 + dy / dt * 0.5)
        velocityTime = now
        peakSpeed = max(peakSpeed, hypot(velocity.dx, velocity.dy))

        gestureAccum.width += dx
        gestureAccum.height += dy
        if !e.momentumPhase.isEmpty { gestureHadMomentum = true }

        // Kısa bir sessizlikten sonra hareketi günlüğe yaz
        endWork?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.finishGesture() }
        endWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: work)
    }

    private func finishGesture() {
        let a = gestureAccum
        let length = hypot(a.width, a.height)
        defer { gestureAccum = .zero; gestureHadMomentum = false }
        guard length > 15 else { return }
        let horizontal = abs(a.width) > abs(a.height)
        let kind = horizontal ? L("Yatay kaydırma", "Horizontal scroll") : L("Dikey kaydırma", "Vertical scroll")
        let dir = horizontal
            ? (a.width > 0 ? L("sağa", "right") : L("sola", "left"))
            : (a.height > 0 ? L("aşağı", "down") : L("yukarı", "up"))
        var text = "\(kind) · \(dir) · \(Int(length)) px"
        if gestureHadMomentum { text += " · " + L("momentum", "momentum") }
        add(text, .accentColor)
    }

    func click(button: Int, count: Int, at p: CGPoint) {
        let now = Self.now()
        switch button {
        case 0 where count >= 2:
            doubleClicks += 1
            add(L("Çift tıklama", "Double click"), .green)
            ripples.append((p, now, .green))
        case 0:
            leftClicks += 1
            leftFlash = now
            add(L("Birincil tıklama", "Primary click"), .accentColor)
            ripples.append((p, now, .accentColor))
        case 1:
            rightClicks += 1
            rightFlash = now
            add(L("İkincil tıklama", "Secondary click"), .orange)
            ripples.append((p, now, .orange))
        default:
            add(L("Orta tıklama", "Middle click"), .yellow)
        }
        ripples.removeAll { now - $0.time > 0.7 }
    }

    func smartZoom() {
        add(L("Akıllı Yakınlaştırma (çift dokunma)", "Smart Zoom (double tap)"), .purple)
    }

    func move(to p: CGPoint) {
        let now = Self.now()
        trail.append((p, now))
        trail.removeAll { now - $0.time > 0.45 }
    }

    func reset() {
        offset = .zero; velocity = .zero; peakSpeed = 0; totalScroll = 0
        leftClicks = 0; rightClicks = 0; doubleClicks = 0
        trail = []; ripples = []; log = []
    }

    private func add(_ text: String, _ color: Color) {
        log.insert(LogEntry(time: Self.now(), text: text, color: color), at: 0)
        if log.count > 9 { log.removeLast(log.count - 9) }
    }
}

// MARK: - Olay yakalama (AppKit)

/// Kaydırma, tıklama, imleç ve Akıllı Yakınlaştırma olaylarını ham haliyle yakalar.
private struct EventCaptureView: NSViewRepresentable {
    let model: PlaygroundModel

    func makeNSView(context: Context) -> CaptureNSView {
        let v = CaptureNSView()
        v.model = model
        return v
    }

    func updateNSView(_ nsView: CaptureNSView, context: Context) {
        nsView.model = model
    }

    final class CaptureNSView: NSView {
        var model: PlaygroundModel?

        override var isFlipped: Bool { true }
        override var acceptsFirstResponder: Bool { true }
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

        override func updateTrackingAreas() {
            super.updateTrackingAreas()
            trackingAreas.forEach(removeTrackingArea)
            addTrackingArea(NSTrackingArea(
                rect: bounds,
                options: [.mouseMoved, .activeInKeyWindow, .inVisibleRect],
                owner: self))
        }

        private func point(_ e: NSEvent) -> CGPoint { convert(e.locationInWindow, from: nil) }

        override func scrollWheel(with e: NSEvent) { model?.scroll(e) }
        override func mouseMoved(with e: NSEvent) { model?.move(to: point(e)) }
        override func mouseDragged(with e: NSEvent) { model?.move(to: point(e)) }
        override func mouseDown(with e: NSEvent) { model?.click(button: 0, count: e.clickCount, at: point(e)) }
        override func rightMouseDown(with e: NSEvent) { model?.click(button: 1, count: 1, at: point(e)) }
        override func otherMouseDown(with e: NSEvent) { model?.click(button: 2, count: 1, at: point(e)) }
        override func smartMagnify(with e: NSEvent) { model?.smartZoom() }
    }
}

// MARK: - Görünüm

struct PlaygroundView: View {
    @State private var model = PlaygroundModel()

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            pad
            sidePanel.frame(width: 260)
        }
        .padding(20)
    }

    private var pad: some View {
        ZStack {
            TimelineView(.animation) { timeline in
                let now = timeline.date.timeIntervalSinceReferenceDate
                let v = model.currentVelocity(at: now)
                let speed = hypot(v.dx, v.dy)
                ZStack {
                    Canvas { ctx, size in draw(ctx, size: size, now: now, velocity: v, speed: speed) }
                    MagicMouseView(
                        left: flash(model.leftFlash, now),
                        right: flash(model.rightFlash, now),
                        touch: speed > 40 ? CGPoint(x: max(-1, min(1, v.dx / 1600)), y: max(-1, min(1, v.dy / 1600))) : nil
                    )
                    .frame(height: 220)
                    .allowsHitTesting(false)
                }
                .overlay(alignment: .bottomLeading) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(L("Anlık hız", "Live speed")).font(.caption).foregroundStyle(.secondary)
                        Text("\(Int(speed)) px/s").font(.title3.monospacedDigit())
                    }
                    .padding(14)
                }
                .overlay(alignment: .top) {
                    if model.totalScroll < 400 {
                        Text(L("İmleci buraya getirin; Magic Mouse ile kaydırın ve tıklayın",
                               "Move the pointer here, then scroll and click with your Magic Mouse"))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .padding(.top, 16)
                    }
                }
            }
            EventCaptureView(model: model)
        }
        .background(.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.separator))
    }

    private func flash(_ t: Double, _ now: Double) -> Double { max(0, 1 - (now - t) * 3) }

    private func draw(_ ctx: GraphicsContext, size: CGSize, now: Double, velocity v: CGVector, speed: Double) {
        // Kaydırmayla hareket eden ızgara: momentum gözle görülür
        let grid: CGFloat = 40
        let ox = model.offset.width.truncatingRemainder(dividingBy: grid)
        let oy = model.offset.height.truncatingRemainder(dividingBy: grid)
        var lines = Path()
        var x = ox < 0 ? ox + grid : ox
        while x < size.width { lines.move(to: CGPoint(x: x, y: 0)); lines.addLine(to: CGPoint(x: x, y: size.height)); x += grid }
        var y = oy < 0 ? oy + grid : oy
        while y < size.height { lines.move(to: CGPoint(x: 0, y: y)); lines.addLine(to: CGPoint(x: size.width, y: y)); y += grid }
        ctx.stroke(lines, with: .color(.secondary.opacity(0.15)), lineWidth: 1)

        // Hareket yönünü gösteren oklar
        let energy = min(1, speed / 2500)
        if energy > 0.03 {
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let d = CGVector(dx: v.dx / speed, dy: v.dy / speed)
            let n = CGVector(dx: -d.dy, dy: d.dx)
            for i in 0..<3 {
                let dist = 150 + CGFloat(i) * 24
                let tip = CGPoint(x: c.x + d.dx * dist, y: c.y + d.dy * dist)
                var p = Path()
                p.move(to: CGPoint(x: tip.x - d.dx * 12 + n.dx * 12, y: tip.y - d.dy * 12 + n.dy * 12))
                p.addLine(to: tip)
                p.addLine(to: CGPoint(x: tip.x - d.dx * 12 - n.dx * 12, y: tip.y - d.dy * 12 - n.dy * 12))
                ctx.stroke(p, with: .color(.accentColor.opacity(energy * (1 - Double(i) * 0.3))),
                           style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            }
        }

        // İmleç izi
        let pts = model.trail.filter { now - $0.time < 0.45 }
        if pts.count > 1 {
            for i in 1..<pts.count {
                let a = 1 - (now - pts[i].time) / 0.45
                var seg = Path()
                seg.move(to: pts[i - 1].point)
                seg.addLine(to: pts[i].point)
                ctx.stroke(seg, with: .color(.accentColor.opacity(a * 0.6)), style: StrokeStyle(lineWidth: 2.5 * a, lineCap: .round))
            }
        }

        // Tık dalgaları
        for r in model.ripples where now - r.time < 0.7 {
            let k = (now - r.time) / 0.7
            let radius = 8 + k * 50
            let rect = CGRect(x: r.point.x - radius, y: r.point.y - radius, width: radius * 2, height: radius * 2)
            ctx.stroke(Path(ellipseIn: rect), with: .color(r.color.opacity(1 - k)), lineWidth: 2 * (1 - k))
        }
    }

    private var sidePanel: some View {
        VStack(spacing: 12) {
            GroupBox(L("Kaydırma", "Scrolling")) {
                TimelineView(.animation(minimumInterval: 1 / 30)) { t in
                    let v = model.currentVelocity(at: t.date.timeIntervalSinceReferenceDate)
                    VStack(alignment: .leading, spacing: 8) {
                        VelocityBar(label: "X", value: v.dx)
                        VelocityBar(label: "Y", value: v.dy)
                        HStack {
                            Text("\(L("Zirve", "Peak")): \(Int(model.peakSpeed)) px/s")
                            Spacer()
                            Text("\(L("Toplam", "Total")): \(Int(model.totalScroll)) px")
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    .padding(4)
                }
            }

            GroupBox(L("Tıklamalar", "Clicks")) {
                HStack {
                    Counter(value: model.leftClicks, label: L("Sol", "Left"))
                    Divider()
                    Counter(value: model.rightClicks, label: L("Sağ", "Right"))
                    Divider()
                    Counter(value: model.doubleClicks, label: L("Çift", "Double"))
                }
                .padding(4)
            }

            GroupBox {
                TimelineView(.periodic(from: .now, by: 0.5)) { t in
                    let now = t.date.timeIntervalSinceReferenceDate
                    VStack(alignment: .leading, spacing: 6) {
                        if model.log.isEmpty {
                            Text(L("Henüz olay yok", "No events yet")).foregroundStyle(.secondary)
                        }
                        ForEach(model.log) { e in
                            HStack(spacing: 6) {
                                Circle().fill(e.color).frame(width: 6, height: 6)
                                Text(e.text).lineLimit(1)
                                Spacer()
                                Text(String(format: "%.1f %@", now - e.time, L("sn", "s")))
                                    .foregroundStyle(.secondary)
                                    .monospacedDigit()
                            }
                            .font(.callout)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(4)
                }
            } label: {
                HStack {
                    Text(L("Olay Günlüğü", "Event Log"))
                    Spacer()
                    Button(L("Sıfırla", "Reset")) { model.reset() }
                        .buttonStyle(.link)
                        .font(.callout)
                }
            }
            Spacer()
        }
    }
}

private struct VelocityBar: View {
    var label: String
    var value: Double

    var body: some View {
        HStack(spacing: 8) {
            Text(label).font(.caption.monospaced()).foregroundStyle(.secondary)
            GeometryReader { geo in
                let w = geo.size.width
                let k = max(-1, min(1, value / 2500))
                ZStack(alignment: .leading) {
                    Capsule().fill(.quaternary)
                    Capsule()
                        .fill(Color.accentColor)
                        .frame(width: abs(k) * w / 2)
                        .offset(x: k >= 0 ? w / 2 : w / 2 - abs(k) * w / 2)
                    Rectangle().fill(.secondary).frame(width: 1).offset(x: w / 2)
                }
            }
            .frame(height: 8)
            Text("\(Int(value))")
                .font(.caption.monospacedDigit())
                .frame(width: 46, alignment: .trailing)
        }
    }
}

private struct Counter: View {
    var value: Int
    var label: String

    var body: some View {
        VStack(spacing: 2) {
            Text("\(value)").font(.title2.monospacedDigit())
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
