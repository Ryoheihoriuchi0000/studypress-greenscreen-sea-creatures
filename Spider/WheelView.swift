import SwiftUI
import UIKit
import os

enum Haptic {

    static func lift() { heavy(); record("lift") }
    static func tick() { heavy(); record("tick") }
    static func drop() { heavy(); record("drop") }
    static func handle() { rigid(); record("handle") }
    static func hover() { rigid(); record("hover") }
    static func tap() { rigid(); record("tap") }

    static func rigid() {
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
    }

    static func heavy() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
    }

    private static func record(_ kind: String) {
        #if DEBUG
        Logger(subsystem: "spider.haptics", category: "drag").notice("haptic \(kind, privacy: .public)")
        #endif
    }
}

extension Binding {

    func haptic() -> Binding<Value> {
        Binding(get: { wrappedValue }, set: { Haptic.tap(); wrappedValue = $0 })
    }
}

enum DragStep {
    static let seconds: TimeInterval = 600

    static func snap(_ date: Date) -> Date {
        Date(timeIntervalSinceReferenceDate: (date.timeIntervalSinceReferenceDate / seconds).rounded() * seconds)
    }

    typealias Span = (start: Date, end: Date)

    private static func overlaps(_ s: Date, _ e: Date, _ others: [Span]) -> [(Span, TimeInterval)] {
        others.compactMap { o in
            let ov = min(e, o.end).timeIntervalSince(max(s, o.start))
            return ov > 0 ? (o, ov) : nil
        }
    }

    static func beside(start: Date, length: TimeInterval, others: [Span]) -> Date {
        let hits = overlaps(start, start.addingTimeInterval(length), others)
        guard !hits.isEmpty, hits.allSatisfy({ $0.1 <= seconds }) else { return start }

        let moved: Date
        if let before = hits.filter({ $0.0.start < start }).max(by: { $0.0.end < $1.0.end }) {
            moved = before.0.end
        } else if let after = hits.min(by: { $0.0.start < $1.0.start }) {
            moved = after.0.start.addingTimeInterval(-length)
        } else {
            return start
        }
        return overlaps(moved, moved.addingTimeInterval(length), others).isEmpty ? moved : start
    }

    static func besideEnd(_ end: Date, start: Date, minLength: TimeInterval, others: [Span]) -> Date {
        let hits = overlaps(start, end, others)
        guard !hits.isEmpty, hits.allSatisfy({ $0.1 <= seconds }),
              let next = hits.filter({ $0.0.start > start }).min(by: { $0.0.start < $1.0.start }),
              next.0.start.timeIntervalSince(start) >= minLength else { return end }
        return next.0.start
    }

    static func besideStart(_ start: Date, end: Date, minLength: TimeInterval, others: [Span]) -> Date {
        let hits = overlaps(start, end, others)
        guard !hits.isEmpty, hits.allSatisfy({ $0.1 <= seconds }),
              let previous = hits.filter({ $0.0.end < end }).max(by: { $0.0.end < $1.0.end }),
              end.timeIntervalSince(previous.0.end) >= minLength else { return start }
        return previous.0.end
    }
}

struct WheelSelection {

    var occurrence: Occurrence
    var itemID: String
    var start: Date
    var end: Date
}

struct WatchDesign: Equatable {
    var frame: WatchFrame = .none
    var dial: WatchDial = .black

    static let off = WatchDesign()
    var isOn: Bool { frame != .none }

    static func shown(_ frame: WatchFrame, _ dial: WatchDial, plus: Bool) -> WatchDesign {
        plus ? WatchDesign(frame: frame, dial: dial) : .off
    }

    func scheme(or other: ColorScheme) -> ColorScheme { isOn ? dial.scheme : other }
}

enum WatchDial: String, CaseIterable, Identifiable {
    case black, white, champagne, gray, navy, sky, green, bordeaux, brown, salmon
    case enamel, pearl, guilloche, carbon, meteorite, marble, canvas, kraft, leather, walnut

    static let key = "app.watchDial"
    static let colors: [WatchDial] = [.black, .white, .champagne, .gray, .navy, .sky, .green, .bordeaux, .brown, .salmon]
    static let materials: [WatchDial] = [.enamel, .pearl, .guilloche, .carbon, .meteorite, .marble, .canvas, .kraft, .leather, .walnut]

    var id: String { rawValue }
    var imageName: String { "watch_dial_" + rawValue }
    var swatchName: String { imageName + "_s" }

    var title: LocalizedStringKey {
        switch self {
        case .black: "Black"
        case .white: "White"
        case .champagne: "Champagne"
        case .gray: "Gray"
        case .navy: "Navy"
        case .sky: "Sky Blue"
        case .green: "Green"
        case .bordeaux: "Bordeaux"
        case .brown: "Brown"
        case .salmon: "Salmon"
        case .enamel: "Enamel"
        case .pearl: "Mother of Pearl"
        case .guilloche: "Guilloché"
        case .carbon: "Carbon Fiber"
        case .meteorite: "Meteorite"
        case .marble: "Marble"
        case .canvas: "Canvas"
        case .kraft: "Kraft Paper"
        case .leather: "Leather"
        case .walnut: "Walnut"
        }
    }

    var ground: Color {
        func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r / 255, green: g / 255, blue: b / 255) }
        switch self {
        case .black: return rgb(35, 36, 38)
        case .white: return rgb(235, 237, 242)
        case .champagne: return rgb(236, 213, 167)
        case .gray: return rgb(86, 90, 97)
        case .navy: return rgb(34, 46, 82)
        case .sky: return rgb(156, 198, 227)
        case .green: return rgb(32, 64, 51)
        case .bordeaux: return rgb(78, 33, 40)
        case .brown: return rgb(78, 52, 39)
        case .salmon: return rgb(238, 176, 152)
        case .enamel: return rgb(232, 232, 226)
        case .pearl: return rgb(234, 237, 235)
        case .guilloche: return rgb(60, 65, 77)
        case .carbon: return rgb(58, 60, 63)
        case .meteorite: return rgb(66, 69, 75)
        case .marble: return rgb(221, 223, 225)
        case .canvas: return rgb(215, 207, 187)
        case .kraft: return rgb(187, 148, 107)
        case .leather: return rgb(100, 68, 53)
        case .walnut: return rgb(104, 82, 73)
        }
    }

    var scheme: ColorScheme { MetalTone(ground).light < 0.24 ? .dark : .light }
}

enum WatchFrame: String, CaseIterable, Identifiable {
    case none
    case silver, gold, rosegold, copper, graphite, black, blue, green, red, purple
    case walnut, oak, maple, cherry, rosewood, ebony, zebrawood, bamboo, burl, birch

    static let key = "app.watchFrame"
    static let metals: [WatchFrame] = [.silver, .gold, .rosegold, .copper, .graphite, .black, .blue, .green, .red, .purple]
    static let woods: [WatchFrame] = [.walnut, .oak, .maple, .cherry, .rosewood, .ebony, .zebrawood, .bamboo, .burl, .birch]

    static let fit: CGFloat = G.platter / 196

    var id: String { rawValue }
    var imageName: String { "watch_" + rawValue }

    var swatchName: String { "watch_" + rawValue + "_s" }

    var title: LocalizedStringKey {
        switch self {
        case .none: "Off"
        case .silver: "Silver"
        case .gold: "Gold"
        case .rosegold: "Rose Gold"
        case .copper: "Copper"
        case .graphite: "Graphite"
        case .black: "Black"
        case .blue: "Blue"
        case .green: "Green"
        case .red: "Red"
        case .purple: "Purple"
        case .walnut: "Walnut"
        case .oak: "Oak"
        case .maple: "Maple"
        case .cherry: "Cherry"
        case .rosewood: "Rosewood"
        case .ebony: "Ebony"
        case .zebrawood: "Zebrawood"
        case .bamboo: "Bamboo"
        case .burl: "Burl Wood"
        case .birch: "Birch"
        }
    }

    var side: Color {
        func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r / 255, green: g / 255, blue: b / 255) }
        switch self {
        case .none, .silver: return rgb(176, 179, 186)
        case .gold: return rgb(214, 162, 74)
        case .rosegold: return rgb(214, 146, 122)
        case .copper: return rgb(188, 98, 56)
        case .graphite: return rgb(92, 95, 102)
        case .black: return rgb(42, 43, 47)
        case .blue: return rgb(42, 84, 164)
        case .green: return rgb(36, 102, 72)
        case .red: return rgb(168, 32, 40)
        case .purple: return rgb(108, 74, 170)
        case .walnut: return rgb(96, 60, 38)
        case .oak: return rgb(150, 108, 64)
        case .maple: return rgb(220, 176, 118)
        case .cherry: return rgb(158, 84, 50)
        case .rosewood: return rgb(84, 34, 26)
        case .ebony: return rgb(36, 32, 31)
        case .zebrawood: return rgb(166, 126, 80)
        case .bamboo: return rgb(196, 160, 98)
        case .burl: return rgb(134, 80, 42)
        case .birch: return rgb(232, 214, 186)
        }
    }
}

struct WatchFace: View {
    let watch: WatchDesign
    let k: CGFloat

    var body: some View {
        ZStack {
            Image(watch.frame.imageName)
                .resizable()
                .interpolation(.high)
                .clipShape(Circle().inset(by: 0.7 * k))
            Image(watch.dial.imageName)
                .resizable()
                .interpolation(.high)
                .clipShape(Circle().inset(by: (G.center - 181) * k))
        }
            .frame(width: G.base * k, height: G.base * k)
            .shadow(color: .black.opacity(0.30), radius: 7 * k, x: 0, y: 4 * k)
    }
}

struct WatchFlip: ViewModifier, Animatable {
    let watch: WatchDesign
    let k: CGFloat

    let vertical: Bool
    var degrees: Double

    let forward: WheelPreview?
    let backward: WheelPreview?

    var animatableData: Double {
        get { degrees }
        set { degrees = newValue }
    }

    private static let halfDepth: CGFloat = 12
    private static let rim: CGFloat = 195.6

    private var axis: (x: CGFloat, y: CGFloat, z: CGFloat) { vertical ? (-1, 0, 0) : (0, 1, 0) }

    func body(content: Content) -> some View {
        let t = degrees * .pi / 180
        let front = cos(t) >= 0

        let shift = Self.halfDepth * k * CGFloat(sin(t))
        let turned = CGFloat(abs(sin(t)))
        ZStack {
            if degrees != 0 { caseSide(shift: front ? shift : -shift) }
            content
                .overlay { glint(turned) }
                .rotation3DEffect(.degrees(degrees), axis: axis, perspective: 0.25)
                .offset(slide(shift))
                .opacity(front ? 1 : 0)
            if degrees != 0, let back = degrees > 0 ? forward : backward {
                back
                    .overlay { glint(turned) }
                    .rotation3DEffect(.degrees(degrees + 180), axis: axis, perspective: 0.25)
                    .offset(slide(-shift))
                    .opacity(front ? 0 : 1)
            }
        }
    }

    private func slide(_ d: CGFloat) -> CGSize { vertical ? CGSize(width: 0, height: d) : CGSize(width: d, height: 0) }

    private func caseSide(shift: CGFloat) -> some View {
        let m = MetalTone(watch.frame.side)
        let fill = LinearGradient(colors: [m.mixed(-0.45), m.mixed(0.25), m.mixed(-0.10), m.mixed(-0.55), m.mixed(-0.25), m.mixed(-0.65)],
                                  startPoint: vertical ? .leading : .top, endPoint: vertical ? .trailing : .bottom)
        let d = Self.rim * 2 * k, w = abs(shift) * 2
        return ZStack {
            Circle().fill(fill).frame(width: d, height: d)
                .rotation3DEffect(.degrees(degrees), axis: axis, perspective: 0.25)
                .offset(slide(-shift))
            Rectangle().fill(fill).frame(width: vertical ? d : w, height: vertical ? w : d)
        }
    }

    private func glint(_ turned: CGFloat) -> some View {
        let d = Self.rim * 2 * k, x = -0.3 + turned * 1.6
        let band = LinearGradient(stops: [.init(color: .white.opacity(0), location: 0), .init(color: .white.opacity(0.34), location: 0.5),
                                          .init(color: .white.opacity(0), location: 1)],
                                  startPoint: UnitPoint(x: x - 0.28, y: x - 0.28), endPoint: UnitPoint(x: x + 0.28, y: x + 0.28))
        return ZStack {
            Circle().fill(Color.black.opacity(0.38 * Double(turned * turned)))
            Circle().fill(band).opacity(turned == 0 ? 0 : 1)
        }
        .frame(width: d, height: d)
        .allowsHitTesting(false)
    }
}

struct WheelPreview: View {
    let spec: WheelSpec
    let side: CGFloat
    let dimPast: Bool
    var dial: WidgetBackground = .automatic

    var watch: WatchDesign = .off

    var token = "preview"
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let k = side / G.base
        ZStack {
            if watch.isOn {
                WatchFace(watch: watch, k: k)
            } else if dial == .automatic {
                Color.clear.frame(width: G.platter * 2 * k, height: G.platter * 2 * k)
                    .glassPlate(in: Circle())
            } else {
                Circle().fill(dial.color)
                    .overlay { PatternFill(style: dial, square: true).clipShape(Circle()) }
                    .overlay(Circle().strokeBorder(Color(uiColor: .separator).opacity(0.5), lineWidth: 0.5))
                    .shadow(color: .black.opacity(0.14), radius: 10 * k, y: 2 * k)
                    .frame(width: G.platter * 2 * k, height: G.platter * 2 * k)
            }
            WheelBase(token: token, spec: spec, k: k, dimPast: dimPast, dial: dial, hiddenItemID: nil, watch: watch)
                .environment(\.colorScheme, watch.scheme(or: dial.scheme ?? colorScheme))
        }
        .frame(width: side, height: side)
        .allowsHitTesting(false)
    }
}

private struct WheelBase: View, Equatable {
    let token: String
    let spec: WheelSpec
    let k: CGFloat
    let dimPast: Bool
    let dial: WidgetBackground
    let hiddenItemID: String?

    var watch: WatchDesign = .off

    static func == (a: WheelBase, b: WheelBase) -> Bool {
        a.token == b.token && a.k == b.k && a.dimPast == b.dimPast && a.dial == b.dial && a.hiddenItemID == b.hiddenItemID && a.watch == b.watch
    }

    var body: some View {
        Canvas { ctx, _ in
            let painter = WheelPainter(spec: spec, k: k, dimPast: dimPast, hiddenItemID: hiddenItemID,
                                       surface: watch.isOn ? watch.dial.ground : (dial == .automatic ? nil : dial.color),
                                       titleFloor: WheelView.titleFloor, metal: watch.isOn)
            painter.drawBase(&ctx)
            #if DEBUG

            if !token.hasPrefix("preview"), UserDefaults.standard.bool(forKey: "SpiderShotRegions"), let b = spec.rollUntil, b > 0 {
                SampleWheelCard.drawRegions(&ctx, painter: painter, until: b, textScale: 2.2, arrows: true)
            }
            #endif
        }
    }
}

private struct OptionalFlip: ViewModifier {
    let flip: WatchFlip?

    func body(content: Content) -> some View {
        if let flip { content.modifier(flip) } else { content }
    }
}

struct WheelView: View {
    let token: String
    let spec: WheelSpec
    let side: CGFloat
    let dimPast: Bool

    var dial: WidgetBackground = .automatic
    @Binding var selection: WheelSelection?

    var dropPreview: SpiderEvent? = nil
    var onEvents: ([Occurrence]) -> Void

    var onEmpty: (Date, Bool) -> Void
    var onCommit: (Occurrence, Date, Date) -> Void

    var onSwipeChanged: (CGFloat) -> Void = { _ in }

    var onSwipeEnded: (CGFloat, CGFloat) -> Void = { _, _ in }

    var onPageChanged: (CGFloat) -> Void = { _ in }

    var onPageEnded: (CGFloat, CGFloat) -> Void = { _, _ in }

    var swipeOffset: CGFloat = 0
    var swipeProgress: CGFloat = 0

    var pageOffset: CGFloat = 0

    var watch: WatchDesign = .off

    var flip: WatchFlip? = nil

    private enum Mode {
        case pending
        case cancelled

        case swiping(origin: CGFloat)

        case paging(origin: CGFloat)
        case move(origStart: Date, origEnd: Date, startAngle: Double, accumulated: Double, lastAngle: Double)
        case resizeStart
        case resizeEnd
    }

    @State private var mode: Mode?
    @State private var touchStart: CGPoint = .zero

    @State private var selectedAtTouch = false
    @State private var longPressTask: Task<Void, Never>?

    @Environment(\.colorScheme) private var colorScheme
    private var k: CGFloat { side / G.base }
    private var painter: WheelPainter {
        WheelPainter(spec: spec, k: k, dimPast: dimPast,
                     surface: watch.isOn ? watch.dial.ground : (dial == .automatic ? nil : dial.color),
                     titleFloor: Self.titleFloor, metal: watch.isOn)
    }

    static var titleFloor: CGFloat { UIFont.preferredFont(forTextStyle: .body).pointSize * 0.52 }

    var body: some View {
        ZStack {
            if watch.isOn {
                WatchFace(watch: watch, k: k)
            } else if dial == .automatic {
                Color.clear
                    .frame(width: G.platter * 2 * k, height: G.platter * 2 * k)
                    .glassPlate(in: Circle())
            } else {
                Circle()
                    .fill(dial.color)
                    .overlay { PatternFill(style: dial, square: true).clipShape(Circle()) }
                    .overlay(Circle().strokeBorder(Color(uiColor: .separator).opacity(0.5), lineWidth: 0.5))
                    .shadow(color: .black.opacity(0.14), radius: 10 * k, y: 2 * k)
                    .frame(width: G.platter * 2 * k, height: G.platter * 2 * k)
            }
            WheelBase(token: token, spec: spec, k: k, dimPast: dimPast, dial: dial, hiddenItemID: selection?.itemID, watch: watch)
                .equatable()

                .environment(\.colorScheme, watch.scheme(or: dial.scheme ?? colorScheme))
            Canvas { ctx, _ in
                if let p = dropPreview {

                    var s = p.start, e = p.end
                    if let from = spec.rollFrom, s >= spec.interval.end {
                        s = spec.toCurrent(s)
                        e = min(spec.toCurrent(e), from)
                    }

                    s = max(s, spec.interval.start)
                    e = min(e, spec.interval.end)
                    if e > s, spec.scale == .year, spec.grid {

                        let cal = Calendar.spider
                        var frames: [(a0: Double, a1: Double, r0: CGFloat, r1: CGFloat)] = []
                        var day = cal.startOfDay(for: s)
                        let lastDay = cal.startOfDay(for: max(s, e.addingTimeInterval(-1)))
                        while day <= lastDay, frames.count < 400 {
                            if let f = spec.yearCellFrame(of: day) { frames.append(f) }
                            day = cal.date(byAdding: .day, value: 1, to: day)!
                        }
                        painter.drawDropPreviewCells(&ctx, frames: frames, color: Color(hex: p.colorHex) ?? .gray)
                        painter.drawHandOnTop(&ctx)
                    } else if e > s {
                        painter.drawDropPreview(&ctx, a0: spec.angle(s), a1: e >= spec.interval.end ? 360 : spec.angle(e),
                                                color: Color(hex: p.colorHex) ?? .gray)
                        painter.drawHandOnTop(&ctx)
                    }
                }
                guard let sel = selection, let item = spec.items.first(where: { $0.id == sel.itemID }) else { return }
                let (a0, a1) = selectionAngles(sel)
                painter.drawSelection(&ctx, item: item, a0: a0, a1: a1)
                painter.drawHandOnTop(&ctx)
            }
            .allowsHitTesting(false)
            .environment(\.colorScheme, watch.scheme(or: colorScheme))
        }

        .scaleEffect(flip == nil ? 1 - swipeProgress * 0.1 : 1)
        .opacity(flip == nil ? 1 - swipeProgress * 0.6 : 1)
        .offset(x: flip == nil ? pageOffset : 0, y: flip == nil ? swipeOffset : 0)
        .modifier(OptionalFlip(flip: flip))
        .frame(width: side, height: side)

        .contentShape(Rectangle().inset(by: !watch.isOn ? 0 : -side * (1 / WatchFrame.fit - 1) / 2))
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .local)
                .onChanged(changed)
                .onEnded(ended)
        )
        .accessibilityElement()
        .accessibilityLabel(Text(spec.centerBig + " " + spec.centerSmall))
    }

    private func polar(_ p: CGPoint) -> (CGFloat, Double) {
        let x = p.x / k - G.center, y = p.y / k - G.center
        var a = atan2(Double(x), Double(-y)) * 180 / .pi
        if a < 0 { a += 360 }
        return (hypot(x, y), a)
    }

    private func radius(of item: WheelItem) -> CGFloat {
        let (r0, r1) = spec.laneRadii(item)
        return (r0 + r1) / 2
    }

    private func items(atRadius r: CGFloat, angle a: Double) -> [WheelItem] {
        spec.items.filter { item in
            let (r0, r1) = spec.laneRadii(item)
            return item.a0 <= a && a <= item.a1 && r >= r0 && r <= r1
        }
    }

    private func hitItems(atRadius r: CGFloat, angle a: Double) -> [WheelItem] {
        let exact = items(atRadius: r, angle: a)
        if !exact.isEmpty { return exact }
        return spec.items.filter { item in
            let (r0, r1) = spec.laneRadii(item)
            return item.a0 - 2 <= a && a <= item.a1 + 2 && r >= r0 && r <= r1
        }
    }

    private func insideSelectionFrame(_ r: CGFloat, _ a: Double) -> Bool {
        guard let sel = selection, let item = spec.items.first(where: { $0.id == sel.itemID }) else { return false }
        let (r0, r1) = spec.laneRadii(item)
        let (a0, a1) = selectionAngles(sel)
        guard r >= r0 - 6 && r <= r1 + 6 else { return false }

        return (a >= a0 - 3 && a <= a1 + 3) || (a + 360 >= a0 - 3 && a + 360 <= a1 + 3)
    }

    private func selectionAngles(_ sel: WheelSelection) -> (Double, Double) {
        let a0 = spec.angle(sel.start)
        var a1 = spec.angle(sel.end)
        if a1 <= a0 { a1 += 360 }
        return (a0, a1)
    }

    private func neighbors(of sel: WheelSelection) -> [DragStep.Span] {
        spec.items.map(\.occurrence)
            .filter { !$0.allDay && $0.end > $0.start
                && !($0.event.id == sel.occurrence.event.id && $0.start == sel.occurrence.start) }
            .map { ($0.start, $0.end) }
    }

    private func snap(_ date: Date, allDay: Bool) -> Date {
        let cal = Calendar.spider
        if allDay || spec.scale == .year {
            return cal.startOfDay(for: date.addingTimeInterval(12 * 3600))
        }
        return DragStep.snap(date)
    }

    private func changed(_ v: DragGesture.Value) {
        let (r, a) = polar(v.location)
        guard let current = mode else {
            touchStart = v.startLocation
            selectedAtTouch = selection != nil

            if let sel = selection, let item = spec.items.first(where: { $0.id == sel.itemID }) {
                let rr = radius(of: item)
                let p = v.startLocation
                let h0 = painter.pt(rr, spec.angle(sel.start)), h1 = painter.pt(rr, spec.angle(sel.end))
                if hypot(p.x - h1.x, p.y - h1.y) < 24 { mode = .resizeEnd; return }
                if hypot(p.x - h0.x, p.y - h0.y) < 24 { mode = .resizeStart; return }

                let (r0, a0) = polar(v.startLocation)
                if insideSelectionFrame(r0, a0) {
                    mode = .move(origStart: sel.start, origEnd: sel.end, startAngle: a0, accumulated: 0, lastAngle: a0)
                    return
                }
            }
            mode = .pending
            scheduleLongPress(at: v.startLocation)
            return
        }
        switch current {
        case .pending:
            if hypot(v.location.x - touchStart.x, v.location.y - touchStart.y) > 10 {
                longPressTask?.cancel()

                let dx = v.translation.width, dy = v.translation.height
                selection = nil
                if abs(dy) > abs(dx) {
                    mode = .swiping(origin: dy)
                    onSwipeChanged(0)
                } else {
                    mode = .paging(origin: dx)
                    onPageChanged(0)
                }
            }
        case .cancelled:
            break
        case let .swiping(origin):
            onSwipeChanged(v.translation.height - origin)
        case let .paging(origin):
            onPageChanged(v.translation.width - origin)
        case let .move(origStart, origEnd, startAngle, accumulated, lastAngle):
            var d = a - lastAngle
            if d > 180 { d -= 360 }
            if d < -180 { d += 360 }
            let total = accumulated + d
            mode = .move(origStart: origStart, origEnd: origEnd, startAngle: startAngle, accumulated: total, lastAngle: a)
            guard var sel = selection else { return }
            let length = origEnd.timeIntervalSince(origStart)
            let allDay = sel.occurrence.allDay
            var start = snap(spec.date(at: spec.angle(origStart) + total), allDay: allDay)
            let range = spec.editRange
            start = max(range.start, min(start, range.end.addingTimeInterval(-length)))
            if !allDay { start = DragStep.beside(start: start, length: length, others: neighbors(of: sel)) }
            if start != sel.start {
                sel.start = start
                sel.end = start.addingTimeInterval(length)
                selection = sel
                Haptic.tick()
            }
        case .resizeStart, .resizeEnd:
            guard var sel = selection else { return }
            let allDay = sel.occurrence.allDay
            let minLength: TimeInterval = allDay || spec.scale == .year ? 86_400 : DragStep.seconds
            let t = snap(spec.date(at: a), allDay: allDay)
            if case .resizeStart = current {
                var start = min(t, sel.end.addingTimeInterval(-minLength))
                if !allDay { start = DragStep.besideStart(start, end: sel.end, minLength: minLength, others: neighbors(of: sel)) }
                if start != sel.start { sel.start = start; selection = sel; Haptic.handle() }
            } else {
                var end = max(t, sel.start.addingTimeInterval(minLength))
                if !allDay { end = DragStep.besideEnd(end, start: sel.start, minLength: minLength, others: neighbors(of: sel)) }
                if end != sel.end { sel.end = end; selection = sel; Haptic.handle() }
            }
        }
        _ = r
    }

    private func ended(_ v: DragGesture.Value) {
        longPressTask?.cancel()
        let finished = mode
        mode = nil
        switch finished {
        case .pending?:
            tap(at: v.location)
        case let .swiping(origin)?:
            onSwipeEnded(v.translation.height - origin, v.predictedEndTranslation.height - origin)
        case let .paging(origin)?:
            onPageEnded(v.translation.width - origin, v.predictedEndTranslation.width - origin)
        case .move?, .resizeStart?, .resizeEnd?:

            if let sel = selection, sel.start != sel.occurrence.start || sel.end != sel.occurrence.end {
                onCommit(sel.occurrence, sel.start, sel.end)
                Haptic.drop()
            } else if let sel = selection, case .move? = finished, selectedAtTouch,
                      hypot(v.location.x - touchStart.x, v.location.y - touchStart.y) < 10,
                      hypot(v.startLocation.x - v.location.x, v.startLocation.y - v.location.y) < 10 {

                selection = nil
                Haptic.tap()
                onEvents([sel.occurrence])
            }
        default:
            break
        }
    }

    private func scheduleLongPress(at p: CGPoint) {
        longPressTask?.cancel()
        longPressTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            guard !Task.isCancelled, case .pending? = mode else { return }
            let (r, a) = polar(p)

            guard let item = items(atRadius: r, angle: a).last, !item.occurrence.event.isExternal else { return }

            let oc = item.occurrence
            selection = WheelSelection(occurrence: oc, itemID: item.id, start: oc.start, end: oc.end)
            mode = .move(origStart: oc.start, origEnd: oc.end, startAngle: a, accumulated: 0, lastAngle: a)
            Haptic.lift()
        }
    }

    private func tap(at p: CGPoint) {
        let (r, a) = polar(p)

        let hits = hitItems(atRadius: r, angle: a).map(\.occurrence)
        if selection != nil {

            selection = nil
            return
        }

        if !hits.isEmpty {
            Haptic.tap()
            onEvents(hits)
            return
        }

        guard r > spec.hub else { return }
        switch spec.scale {
        case .day:
            if r <= G.dayOuter { Haptic.tap(); onEmpty(snap(spec.date(at: a), allDay: false), false) }
        case .week:

            if r <= G.monthOuter { Haptic.tap(); onEmpty(snap(spec.date(at: a), allDay: false), false) }
        case .year where spec.grid:
            if let d = spec.yearDate(radius: r, angle: a) { Haptic.tap(); onEmpty(d, true) }
        case .year, .month:
            if r <= G.monthOuter { Haptic.tap(); onEmpty(Calendar.spider.startOfDay(for: spec.date(at: a)), true) }
        }
    }
}
