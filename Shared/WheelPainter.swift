import SwiftUI
import WidgetKit
import UIKit

enum TitleWidthCache {
    nonisolated(unsafe) static var perPoint: [String: CGFloat] = [:]
    static func trim() { if perPoint.count > 2000 { perPoint.removeAll() } }
}

struct WheelPainter {
    let spec: WheelSpec
    let k: CGFloat
    var dimPast = true

    var hiddenItemID: String?

    var surface: Color?

    var handLabel = SharedStore.handLabel

    var titleFloor: CGFloat?

    var mono = false

    var turn: Double = 0

    var upperHalf = false

    var metal = false

    private var ground: Color { surface ?? Self.background }

    private var darkDial: Bool { MetalTone(ground).light < 0.24 }

    private var mark: Color {
        guard metal else { return Self.red }
        let red = MetalTone(Self.red), base = MetalTone(ground)
        if red.contrast(base) >= (darkDial ? 3.2 : 2.6) { return Self.red }
        return [red.mixed(0.42), red.mixed(-0.36)].max { MetalTone($0).contrast(base) < MetalTone($1).contrast(base) } ?? Self.red
    }

    private var oneLineFloor: CGFloat { min(titleFloor ?? 8 * k, 8 * k) }

    private func tone(_ color: Color, _ a: Double) -> Color { mono ? .white.opacity(a) : color }

    static let separator = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.24) : .separator })
    static let secondary = Color(uiColor: .secondaryLabel)
    static let fill = Color(uiColor: .tertiarySystemFill)
    static let fill2 = Color(uiColor: .quaternarySystemFill)

    static let rollBlue = Color(red: 0x40 / 255, green: 0xA9 / 255, blue: 1)
    static let red = Color(uiColor: UIColor { _ in UIColor(red: 1, green: 0x3b / 255, blue: 0x30 / 255, alpha: 1) })
    static let background = Color(uiColor: .systemBackground)
    static let dim = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 0, alpha: 0.45) : UIColor(white: 0, alpha: 0.07) })

    static let pastLine = Color(uiColor: .secondaryLabel)

    private var dims: Bool { dimPast }

    private var dimFrom: Double { spec.rollUntil ?? 0 }

    private var dimFullUntil: Double {

        spec.unitStarts.map(spec.angle)
            .map { spec.pastUntil > 360 && $0 < dimFrom ? $0 + 360 : $0 }
            .filter { $0 <= spec.pastUntil + 0.000_1 }.max() ?? 0
    }

    func pt(_ r: CGFloat, _ a: Double) -> CGPoint {
        let t = (a + turn) * .pi / 180
        return CGPoint(x: (G.center + r * CGFloat(sin(t))) * k, y: (G.center - r * CGFloat(cos(t))) * k)
    }

    func arc(_ r: CGFloat, _ a0: Double, _ a1: Double) -> Path {
        Path { p in
            let steps = max(1, Int(ceil((a1 - a0) / 1.5)))
            for i in 0...steps {
                let q = pt(r, a0 + (a1 - a0) * Double(i) / Double(steps))
                if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
            }
        }
    }

    func sector(_ r0: CGFloat, _ r1: CGFloat, _ a0: Double, _ a1: Double) -> Path {
        Path { p in
            let steps = max(1, Int(ceil((a1 - a0) / 1.5)))
            for i in 0...steps {
                let q = pt(r1, a0 + (a1 - a0) * Double(i) / Double(steps))
                if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
            }
            for i in stride(from: steps, through: 0, by: -1) {
                p.addLine(to: pt(r0, a0 + (a1 - a0) * Double(i) / Double(steps)))
            }
            p.closeSubpath()
        }
    }

    func circle(_ r: CGFloat) -> Path {
        let c = G.center * k
        return Path(ellipseIn: CGRect(x: c - r * k, y: c - r * k, width: r * 2 * k, height: r * 2 * k))
    }

    func line(_ r0: CGFloat, _ r1: CGFloat, _ a: Double) -> Path {
        Path { p in p.move(to: pt(r0, a)); p.addLine(to: pt(r1, a)) }
    }

    func dot(_ p: CGPoint, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
    }

    func drawBase(_ ctx: inout GraphicsContext) {
        TitleWidthCache.trim()
        if metal { drawMinuteTrack(&ctx) }
        switch spec.scale {
        case .year where spec.grid: drawYearCalendar(&ctx)
        case .year, .month, .week: drawMonthFrame(&ctx)
        case .day: drawDayFrame(&ctx)
        }
        if !spec.grid { drawPie(&ctx) }

        drawRollHand(&ctx)
        if metal {
            var raised = ctx
            raised.addFilter(.shadow(color: darkDial ? .black.opacity(0.7) : .white.opacity(0.55), radius: 0.5 * k, x: 0, y: 0.8 * k))
            raised.drawLayer { layer in drawLabels(&layer) }
        } else {
            drawLabels(&ctx)
        }
        drawCenter(&ctx)

        var hub = ctx
        hub.clip(to: circle(spec.hub + 1))
        drawRollHand(&hub)
        if !mono { drawNow(&ctx) }
    }

    func drawNow(_ ctx: inout GraphicsContext) {

        if let (a0, a1) = spec.todaySlot {
            var c = ctx
            if metal { c.addFilter(.shadow(color: .black.opacity(0.6), radius: 1.2 * k, x: 0, y: 1.4 * k)) }
            c.stroke(sector(0, G.monthTodayOuter, a0 + 0.3, a1 - 0.3), with: .color(Self.red),
                     style: StrokeStyle(lineWidth: 2 * k, lineJoin: .round))
        }
        drawNowHand(&ctx)
        drawPivot(&ctx)
    }

    func drawHandOnTop(_ ctx: inout GraphicsContext) {
        drawNowHand(&ctx)
        drawPivot(&ctx)
    }

    private func drawNowHand(_ ctx: inout GraphicsContext) {
        if let a = spec.nowAngle, spec.scale == .day || spec.scale == .week || (spec.scale == .year && !spec.grid) {
            let outer = spec.scale == .day ? G.dayOuter : G.monthOuter
            if metal {
                drawMetalHand(&ctx, angle: a, to: outer, tip: true)
                if handLabel { drawHandLabel(&ctx, angle: a, outer: outer) }
                return
            }
            ctx.stroke(line(-Self.handTail, outer, a), with: .color(Self.red), style: StrokeStyle(lineWidth: 1.5 * k, lineCap: .round))
            ctx.fill(dot(pt(outer, a), 3.6 * k), with: .color(Self.red))
            if handLabel { drawHandLabel(&ctx, angle: a, outer: outer) }
        } else if let (a, r) = gridHand {
            if metal { drawMetalHand(&ctx, angle: a, to: r, tip: false); return }

            ctx.stroke(line(-Self.handTail, r, a), with: .color(Self.red), style: StrokeStyle(lineWidth: 1.2 * k, lineCap: .round))
        }
    }

    static let handTail: CGFloat = 9

    private var gridHand: (Double, CGFloat)? {
        guard spec.scale == .year, spec.grid, let cell = spec.yearCells.first(where: { $0.today }) else { return nil }
        return (cell.a0, cell.r1 - 0.4)
    }

    private func drawYearCalendar(_ ctx: inout GraphicsContext) {
        if metal { drawSunkenMiddle(&ctx) }
        for a in spec.spokes {

            ctx.stroke(line(spec.hub, G.yearCalInner - 2, a), with: .color(tone(Self.separator, 0.5)), lineWidth: max(0.8, 0.8 * k))
        }

        func font(_ cell: YearCell) -> Font {
            let size = (cell.r0 <= G.yearCalInner + 0.01 ? 6.7 : 7.2) * k
            return .system(size: size, weight: cell.today ? .bold : .medium)
        }
        for cell in spec.yearCells {
            let a0 = cell.a0 + 0.25, a1 = cell.a1 - 0.25
            let r0 = cell.r0 + 0.4, r1 = cell.r1 - 0.4
            let path = sector(r0, r1, a0, a1)

            let shown = cell.colors.prefix(3)
            if shown.isEmpty {

                if cell.monthIndex % 2 == 1 {
                    if metal {

                        ctx.fill(path, with: sheen(darkDial ? [0.25, 0.18, 0.12] : [0.05, 0.08, 0.13]))
                        ctx.stroke(path, with: .color(darkDial ? .white.opacity(0.16) : .black.opacity(0.14)), lineWidth: 0.5 * k)
                    } else {
                        ctx.fill(path, with: .color(tone(Self.fill2, 0.08)))
                    }
                }
            }
            let faded = dims && cell.past && !cell.today
            if !shown.isEmpty {
                let step = (a1 - a0) / Double(shown.count)
                for (i, color) in shown.enumerated() {
                    let part = sector(r0, r1, a0 + step * Double(i), a0 + step * Double(i + 1))

                    if faded { pastEvent(&ctx, part) } else { fillEvent(&ctx, part, color: color) }
                }
                if cell.colors.count > 3 {
                    ctx.fill(dot(pt(r1 - 2, a1 - Double(2 / r1) * 180 / .pi), 1.1 * k), with: .color(tone(Self.secondary, 0.5)))
                }
            }

            if faded && shown.isEmpty { ctx.fill(path, with: .color(tone(Self.dim, 0))) }

            let todayFill = cell.today
            if todayFill && metal {
                ctx.fill(path, with: brushed(Self.red, at: pt((r0 + r1) / 2, (a0 + a1) / 2)))
                ctx.stroke(path, with: steel, style: StrokeStyle(lineWidth: 1.5 * k, lineJoin: .round))
            } else if todayFill {
                ctx.fill(path, with: .color(tone(Self.red, 1)))
                ctx.stroke(path, with: .color(tone(Self.red, 1)), style: StrokeStyle(lineWidth: 1.6 * k, lineJoin: .round))
            }
            let mid = (cell.a0 + cell.a1) / 2
            let p = pt((cell.r0 + cell.r1) / 2, mid)

            var color: Color = cell.past ? tone(Self.secondary, 0.35) : (cell.today || cell.sunday ? tone(mark, 1) : tone(Self.eventName, 0.5))

            if metal, !shown.isEmpty, !faded { color = MetalTone(shown[shown.count / 2]).ink }
            let text = ctx.resolve(Text("\(cell.day)").font(font(cell)).foregroundStyle(todayFill ? Color.white : color))
            var c = ctx
            c.translateBy(x: p.x, y: p.y)
            c.opacity = faded && shown.isEmpty ? 0.55 : 1

            if todayFill && mono { c.blendMode = .destinationOut }
            c.draw(text, at: .zero)
        }
    }

    private func drawMonthFrame(_ ctx: inout GraphicsContext) {
        if dims && spec.pastUntil > dimFrom {
            ctx.fill(sector(spec.hub, G.monthOuter, dimFrom, spec.pastUntil), with: .color(tone(Self.dim, 0)))

            if dimFullUntil > dimFrom {
                ctx.fill(sector(G.monthOuter, G.monthTodayOuter, dimFrom, dimFullUntil), with: .color(tone(Self.dim, 0)))
            }
        }

        for start in spec.unitStarts {
            ctx.stroke(line(G.monthOuter - 5, G.monthTodayOuter, spec.angle(start)), with: .color(tone(Self.separator, 0.5)), lineWidth: max(0.8, 0.8 * k))
        }

        if spec.scale == .week {
            for start in spec.unitStarts {
                for h in stride(from: 3, to: 24, by: 3) {

                    let a = spec.angle(start.addingTimeInterval(Double(h) * 3600))
                    ctx.stroke(line(G.monthOuter - (h % 6 == 0 ? 8 : 4), G.monthOuter, a), with: .color(tone(Self.secondary, h % 6 == 0 ? 0.5 : 0.35)),
                               style: StrokeStyle(lineWidth: max(0.8, k * 0.8), lineCap: .round))
                }
            }
        }
        ctx.stroke(circle(G.monthOuter), with: metal ? steel : .color(tone(Self.separator, 0.5)), lineWidth: max(0.8, 0.8 * k))
    }

    private func drawDayFrame(_ ctx: inout GraphicsContext) {
        if dims && spec.pastUntil > dimFrom {
            ctx.fill(sector(spec.hub, G.dayOuter, dimFrom, spec.pastUntil), with: .color(tone(Self.dim, 0)))
        }

        for q in 0..<48 {
            let a = Double(q) / 48 * 360
            let hour = q % 2 == 0
            ctx.stroke(line(G.dayOuter - (hour ? 10 : 5), G.dayOuter, a),
                       with: .color(hour ? tone(Self.secondary, 0.5) : tone(Self.separator, 0.35)),
                       style: StrokeStyle(lineWidth: max(1, k) * (hour ? 1.1 : 0.8), lineCap: .round))
        }
        ctx.stroke(circle(G.dayOuter), with: metal ? steel : .color(tone(Self.separator, 0.5)), lineWidth: max(0.8, 0.8 * k))
    }

    private func drawPie(_ ctx: inout GraphicsContext) {

        let thread = tone(Self.separator, 0.35)
        for i in 0...4 {
            ctx.stroke(circle(spec.hole + (G.pieOuter - spec.hole) * CGFloat(i) / 4), with: .color(thread), lineWidth: max(0.8, 0.8 * k))
        }
        let cuts: [Double] = spec.scale == .day ? (0..<24).map { Double($0) * 15 } : spec.unitStarts.map(spec.angle)
        for a in cuts {
            ctx.stroke(line(spec.hole, G.pieOuter, a), with: .color(thread), lineWidth: max(0.8, 0.8 * k))
        }
        let thinSpans = thinLayout()

        let fadesPast = dims && spec.pastUntil > dimFrom
        func finished(_ item: WheelItem) -> Bool { fadesPast && item.occurrence.end <= spec.now }
        func drawWedges(_ c: inout GraphicsContext) {
            for item in spec.items where item.a1 > item.a0 && item.id != hiddenItemID {
                let (r0, r1) = spec.laneRadii(item)
                let thin = thinSpans[item.id]
                let path = sector(r0, r1, thin?.0 ?? item.a0, thin?.1 ?? item.a1)
                if finished(item) { pastEvent(&c, path) } else { fillEvent(&c, path, color: item.color) }
            }
        }
        if metal {

            var raised = ctx
            raised.addFilter(.shadow(color: .black.opacity(darkDial ? 0.55 : 0.38), radius: 1.6 * k, x: 0, y: 1.3 * k))
            raised.drawLayer { layer in drawWedges(&layer) }
        } else {
            drawWedges(&ctx)
        }
        for item in spec.items where item.id != hiddenItemID {
            let (r0, r1) = spec.laneRadii(item)
            guard let (a0, a1) = visibleSpan(item.a0, item.a1) else { continue }
            drawTitle(&ctx, item.title, r0: r0, r1: r1, a0: a0, a1: a1,
                      color: finished(item) ? tone(Self.pastLine, 0.5) : (metal ? MetalTone(item.color).ink : tone(Self.eventName, 1)))
        }
    }

    private func visibleSpan(_ a0: Double, _ a1: Double) -> (Double, Double)? {
        guard upperHalf else { return (a0, a1) }

        let from = ((a0 + turn + 90).truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
        let to = from + a1 - a0
        let parts = [(max(from, 0), min(to, 180)), (max(from, 360), min(to, 540))].filter { $0.1 > $0.0 }
        guard let part = parts.max(by: { $0.1 - $0.0 < $1.1 - $1.0 }) else { return nil }
        return (a0 + part.0 - from, a0 + part.1 - from)
    }

    private func thinLayout() -> [String: (Double, Double)] {
        var result: [String: (Double, Double)] = [:]
        let items = spec.items.filter { $0.a1 > $0.a0 && $0.id != hiddenItemID }
        func minSpan(_ item: WheelItem) -> Double {
            let (r0, r1) = spec.laneRadii(item)
            return Double(3.5 / ((r0 + r1) / 2)) * 180 / .pi
        }
        let thin = items.filter { $0.a1 - $0.a0 < minSpan($0) }

        let byLane = Dictionary(grouping: thin) { item -> String in
            let (r0, r1) = spec.laneRadii(item)
            return "\(r0)-\(r1)"
        }
        for (_, lane) in byLane {
            let sorted = lane.sorted { $0.a0 < $1.a0 }
            var cluster: [WheelItem] = []
            func flush() {
                guard let first = cluster.first else { return }
                let w = minSpan(first)
                let lo = cluster.map(\.a0).min()!, hi = cluster.map(\.a1).max()!
                var total = max(hi - lo, w * Double(cluster.count))
                var start = (lo + hi) / 2 - total / 2

                let mid = (lo + hi) / 2
                let cuts = spec.unitStarts.map(spec.angle).sorted()
                if let u0 = cuts.last(where: { $0 <= mid }) {
                    let u1 = cuts.first(where: { $0 > mid }) ?? 360
                    total = min(total, (u1 - u0) * 0.92)
                    start = min(max(mid - total / 2, u0 + (u1 - u0) * 0.04), u1 - (u1 - u0) * 0.04 - total)
                }
                let step = total / Double(cluster.count)
                for (i, item) in cluster.enumerated() {
                    result[item.id] = (start + step * Double(i), start + step * Double(i + 1))
                }
                cluster.removeAll()
            }
            for item in sorted {
                if let last = cluster.last {

                    let w = minSpan(item)
                    let reach = max(cluster.map(\.a1).max()!, (cluster.first!.a0 + cluster.map(\.a1).max()!) / 2 + w * Double(cluster.count) / 2)
                    if item.a0 - w / 2 > reach { flush() }
                    _ = last
                }
                cluster.append(item)
            }
            flush()
        }
        return result
    }

    static let eventFill = 0.38
    static let eventEdge = 0.55

    static let eventName = Color.primary

    private func fillEvent(_ ctx: inout GraphicsContext, _ path: Path, color: Color) {
        if metal {
            let box = path.boundingRect
            let c = CGPoint(x: box.midX, y: box.midY)
            ctx.fill(path, with: brushed(color, at: c))
            drawGrain(ctx, in: path, from: c, reach: hypot(box.width, box.height) / 2)
            ctx.stroke(path, with: .color(MetalTone(color).mixed(0.32)), style: StrokeStyle(lineWidth: 0.9 * k, lineJoin: .round))
            return
        }

        ctx.fill(path, with: .color(mono ? .white.opacity(0.3) : color.opacity(Self.eventFill)))
        ctx.stroke(path, with: .color(mono ? .white : color.opacity(Self.eventEdge)), style: StrokeStyle(lineWidth: 1.2 * k, lineJoin: .round))
    }

    private func pastEvent(_ ctx: inout GraphicsContext, _ path: Path) {
        ctx.stroke(path, with: .color(tone(Self.pastLine, 0.5)), style: StrokeStyle(lineWidth: 1.2 * k, lineJoin: .round))
    }

    static let levelTitleSpan: Double = 40

    private func drawTitle(_ ctx: inout GraphicsContext, _ title: String, r0: CGFloat, r1: CGFloat, a0: Double, a1: Double, color: Color) {
        let mid = (r0 + r1) / 2
        let radial = (r1 - r0) * k
        let along = mid * k * CGFloat((a1 - a0) * .pi / 180)
        let base: CGFloat = 12.5 * k
        if a1 - a0 >= Self.levelTitleSpan, drawLevelTitle(&ctx, title, r0: r0, r1: r1, a0: a0, a1: a1, base: base, color: color) { return }

        let span = CGFloat((a1 - a0) * .pi / 180)
        let alongRadius = titleLayout(&ctx, title, length: radial, thick: { w in (r1 * k - 3 * k - w) * span }, base: base)
        let alongArc = titleLayout(&ctx, title, length: along, thick: { _ in radial }, base: base)
        let useArc: Bool
        switch (alongRadius, alongArc) {
        case (nil, nil): return
        case (nil, _): useArc = true
        case (_, nil): useArc = false

        case (_?, _?): useArc = along > radial
        }
        let a = (a0 + a1) / 2
        let norm = ((a + turn).truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
        if !useArc, let (size, lines, widest) = alongRadius {

            let p = pt(max(mid, r1 - (3 * k + widest / 2) / k), a)
            var c = ctx
            c.translateBy(x: p.x, y: p.y)
            c.rotate(by: .degrees(norm < 180 ? a + turn - 90 : a + turn + 90))
            for (i, line) in lines.enumerated() {
                let dy = (CGFloat(i) - CGFloat(lines.count - 1) / 2) * size * 1.12
                c.draw(titleText(&c, line, size: size, color: color), at: CGPoint(x: 0, y: dy))
            }
        } else if let (size, lines, _) = alongArc {

            let upper = norm < 90 || norm > 270
            let block = CGFloat(lines.count) * size * 1.12 / k
            let center = max(mid, r1 - 2 - block / 2)
            for (i, line) in lines.enumerated() {
                let offset = (CGFloat(lines.count - 1) / 2 - CGFloat(i)) * size * 1.12 / k
                let r = center + (upper ? offset : -offset)
                let glyphs = line.map { ch -> (GraphicsContext.ResolvedText, Double) in
                    let t = titleText(&ctx, String(ch), size: size, color: color)
                    return (t, Double(t.measure(in: CGSize(width: 500, height: 500)).width / (r * k)) * 180 / .pi)
                }
                let total = glyphs.reduce(0) { $0 + $1.1 }
                var cursor = upper ? a - total / 2 : a + total / 2
                for (t, da) in glyphs {
                    let center = upper ? cursor + da / 2 : cursor - da / 2
                    let p = pt(r, center)
                    var g = ctx
                    g.translateBy(x: p.x, y: p.y)
                    g.rotate(by: .degrees(upper ? center + turn : center + turn - 180))
                    g.draw(t, at: .zero, anchor: .center)
                    cursor = upper ? cursor + da : cursor - da
                }
            }
        }
    }

    private func drawLevelTitle(_ ctx: inout GraphicsContext, _ title: String, r0: CGFloat, r1: CGFloat, a0: Double, a1: Double,
                                base: CGFloat, color: Color) -> Bool {
        let span = a1 - a0

        guard span > 0, span < 359.9 else { return false }

        let phi = span / 2 * .pi / 180
        let rc = 2 / 3 * (pow(r1, 3) - pow(r0, 3)) / (r1 * r1 - r0 * r0) * CGFloat(sin(phi) / phi)
        let a = (a0 + a1) / 2
        let center = pt(rc, a)
        let origin = pt(0, 0)

        func fits(_ w: CGFloat, _ h: CGFloat) -> Bool {
            let m: CGFloat = 2
            for i in 0...6 {
                let t = CGFloat(i) / 6
                for q in [CGPoint(x: -w / 2 + w * t, y: -h / 2), CGPoint(x: -w / 2 + w * t, y: h / 2),
                          CGPoint(x: -w / 2, y: -h / 2 + h * t), CGPoint(x: w / 2, y: -h / 2 + h * t)] {
                    let dx = (center.x + q.x - origin.x) / k, dy = (center.y + q.y - origin.y) / k
                    let r = (dx * dx + dy * dy).squareRoot()
                    guard r >= r0 + m, r <= r1 - m else { return false }
                    var ang = atan2(Double(dx), Double(-dy)) * 180 / .pi - turn
                    ang = ((ang - a0).truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
                    let am = Double(m / r) * 180 / .pi
                    guard ang >= am, ang <= span - am else { return false }
                }
            }
            return true
        }
        let floor = oneLineFloor

        for count in [1] {
            let lines = TitleWrap.split(title, into: count)
            var size = base
            while size >= floor {

                let height = CGFloat(lines.count) * size * 1.12
                guard fits(estimatedWidest(&ctx, lines, size: size) * 0.97, height) else { size -= 0.5 * k; continue }
                let widest = lines.map { titleText(&ctx, $0, size: size).measure(in: CGSize(width: 10_000, height: 500)).width }.max() ?? 0
                if fits(widest, height) {
                    for (i, line) in lines.enumerated() {
                        let dy = (CGFloat(i) - CGFloat(lines.count - 1) / 2) * size * 1.12
                        ctx.draw(titleText(&ctx, line, size: size, color: color), at: CGPoint(x: center.x, y: center.y + dy))
                    }
                    return true
                }
                size -= 0.5 * k
            }
        }
        return false
    }

    private func estimatedWidest(_ ctx: inout GraphicsContext, _ lines: [String], size: CGFloat) -> CGFloat {
        lines.map { line in
            let per: CGFloat

            let key = metal ? "m|" + line : line
            if let known = TitleWidthCache.perPoint[key] {
                per = known
            } else {
                per = titleText(&ctx, line, size: 10).measure(in: CGSize(width: 10_000, height: 500)).width / 10
                TitleWidthCache.perPoint[key] = per
            }
            return per * size
        }.max() ?? 0
    }

    private func titleText(_ ctx: inout GraphicsContext, _ s: String, size: CGFloat, color: Color = .primary) -> GraphicsContext.ResolvedText {
        ctx.resolve(Text(s).font(.system(size: size, weight: metal ? .semibold : .regular)).foregroundStyle(color))
    }

    private func titleLayout(_ ctx: inout GraphicsContext, _ title: String, length: CGFloat, thick: (CGFloat) -> CGFloat, base: CGFloat) -> (size: CGFloat, lines: [String], widest: CGFloat)? {
        guard length > 6 * k, thick(0) > 6 * k else { return nil }

        let one = oneLineFloor
        let wrapped = (titleFloor ?? 8 * k) * 5 / 8

        func largest(_ count: Int, from start: CGFloat, floor: CGFloat) -> (size: CGFloat, lines: [String], widest: CGFloat)? {
            let lines = TitleWrap.split(title, into: count)
            var size = start
            while size >= floor {
                if CGFloat(count) * size * 1.12 <= thick(0) - 3 * k {

                    let guess = estimatedWidest(&ctx, lines, size: size) * 0.97
                    guard guess <= length - 6 * k, CGFloat(count) * size * 1.12 <= thick(guess) - 3 * k else { size -= 0.5 * k; continue }
                    let widest = lines.map { titleText(&ctx, $0, size: size).measure(in: CGSize(width: 10_000, height: 500)).width }.max() ?? 0
                    if widest <= length - 6 * k, CGFloat(count) * size * 1.12 <= thick(widest) - 3 * k { return (size, lines, widest) }
                }
                size -= 0.5 * k
            }
            return nil
        }
        if let fit = largest(1, from: base, floor: one) { return fit }

        let options = [largest(1, from: one, floor: wrapped), largest(2, from: base, floor: wrapped), largest(3, from: base, floor: wrapped)].compactMap { $0 }
        return options.max { $0.size < $1.size }
    }

    private func drawLabels(_ ctx: inout GraphicsContext) {
        for l in spec.labels {
            if upperHalf {
                let screen = ((l.angle + turn).truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
                if screen > 90.5 && screen < 269.5 { continue }
            }
            if l.today, let (a, _) = gridHand {
                drawMonthAlongHand(&ctx, l, handAngle: a)
                continue
            }
            var p = pt(l.radius, l.angle)

            if upperHalf, l.dy != 0 { p.y -= max(0, p.y - (G.center - 3.5) * k) }
            p.y += l.dy * k
            let size: CGFloat
            let weight: Font.Weight
            let color: Color
            switch spec.scale {
            case .year where spec.grid:

                let monthPast = gridHand.map { l.angle >= (spec.rollUntil ?? 0) && l.angle + 15 < $0.0 } ?? false
                size = 9.5; weight = l.today ? .bold : .medium; color = l.today ? tone(mark, 1) : (monthPast ? tone(Self.secondary, 0.35) : tone(.primary, 0.5))
            case .year:
                size = 11; weight = l.today ? .bold : .medium; color = l.today ? tone(mark, 1) : tone(.primary, 0.5)
            case .month, .week:

                size = l.small ? 8 : 10
                weight = l.today ? .bold : .medium
                color = l.today || (l.small && l.weekend) ? tone(mark, 1) : tone(.primary, 0.5)
            case .day:

                size = l.small ? 9 : 12
                weight = .semibold
                color = tone(.primary, 0.5)
            }

            let faded = dims && spec.scale != .day && !spec.grid && l.angle >= dimFrom && l.angle < dimFullUntil
            var c = ctx
            c.opacity = faded ? 0.55 : 1
            if l.along {

                var deg = ((l.angle + turn).truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
                var pieces: [(Text, CGFloat)] = []
                func add(_ str: String, _ font: Font, _ col: Color) {
                    for ch in str {
                        let t = Text(String(ch)).font(font).foregroundColor(col)
                        pieces.append((t, c.resolve(t).measure(in: CGSize(width: 1000, height: 1000)).width))
                    }
                }
                if let runs = l.runs {
                    for r in runs {
                        add(r.text, .system(size: size * k, weight: r.mark ? .bold : weight), r.mark ? mark : tone(.primary, 0.5))
                    }
                } else {
                    add(l.text, .system(size: size * k, weight: weight), color)
                }
                let total = pieces.reduce(CGFloat(0)) { $0 + $1.1 }
                let radius = max(l.radius * k, 1)

                if upperHalf {
                    let limit = 91.5 - Double(total / 2 / radius) * 180 / .pi
                    let signed = deg > 180 ? deg - 360 : deg
                    deg = (min(max(signed, -limit), limit) + 360).truncatingRemainder(dividingBy: 360)
                }
                let flip = deg > 90 && deg < 270
                var run = -total / 2
                for (t, w) in pieces {
                    let off = (run + w / 2) / radius * 180 / .pi
                    let phi = flip ? deg - Double(off) : deg + Double(off)
                    var q = pt(l.radius, phi - turn)
                    q.y += l.dy * k
                    var cc = c
                    cc.translateBy(x: q.x, y: q.y)
                    cc.rotate(by: .degrees(flip ? phi + 180 : phi))
                    cc.draw(t, at: .zero)
                    run += w
                }
            } else {
                c.draw(Text(l.text).font(.system(size: size * k, weight: weight)).foregroundStyle(color), at: p)
            }
        }
    }

    private func drawMonthAlongHand(_ ctx: inout GraphicsContext, _ l: WheelLabel, handAngle a: Double) {
        let cal = Calendar.current
        let days = cal.range(of: .day, in: .month, for: spec.now)?.count ?? 30
        let ahead = cal.component(.day, from: spec.now) * 2 <= days
        let r = G.yearMonthLabel - 8
        let gap: CGFloat = 8
        let side = Double(gap / r) * 180 / .pi * (ahead ? 1 : -1)
        let p = pt(r, a + side)

        let deg = ((a + turn).truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
        let rotation = deg <= 180 ? deg - 90 : deg + 90
        let text = ctx.resolve(Text(l.text).font(.system(size: 9.5 * k, weight: .bold)).foregroundStyle(tone(mark, 1)))
        var c = ctx
        c.translateBy(x: p.x, y: p.y)
        c.rotate(by: .degrees(rotation))
        c.draw(text, at: .zero)
    }

    private func drawHandLabel(_ ctx: inout GraphicsContext, angle a: Double, outer: CGFloat) {
        let string = spec.scale == .day || spec.scale == .week ? Fmt.time(spec.now) : Fmt.dayWeekday(spec.now)
        let size: CGFloat = 10 * k
        let text = ctx.resolve(Text(string).font(.system(size: size, weight: .bold)).monospacedDigit().foregroundStyle(mark))
        let w = text.measure(in: CGSize(width: 500 * k, height: 100 * k)).width
        let center = pt(outer - 8 - w / 2 / k, a)
        let deg = ((a + turn).truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
        var c = ctx
        c.translateBy(x: center.x, y: center.y)
        c.rotate(by: .degrees(deg <= 180 ? deg - 90 : deg + 90))

        c.draw(text, at: CGPoint(x: 0, y: -2 * k), anchor: .bottom)
    }

    private func drawRollHand(_ ctx: inout GraphicsContext) {

        let style = StrokeStyle(lineWidth: 1.2 * k, lineCap: .round, lineJoin: .round, dash: [4 * k, 3 * k])

        guard !upperHalf, let from = spec.rollFrom, from > spec.interval.start else { return }
        if spec.scale == .year && spec.grid {
            guard let (column, row) = spec.rollCell else { return }
            let band = (G.yearCalOuter - G.yearCalInner) / 7
            let a0 = (spec.warp?.forward(Double(column) / Double(spec.yearColumns) * 360 - spec.yearTurn)) ?? (Double(column) / Double(spec.yearColumns) * 360 - spec.yearTurn)
            let a1 = (spec.warp?.forward(Double(column + 1) / Double(spec.yearColumns) * 360 - spec.yearTurn)) ?? (Double(column + 1) / Double(spec.yearColumns) * 360 - spec.yearTurn)
            let r = G.yearCalInner + CGFloat(row) * band
            let step = Path { p in
                p.move(to: pt(0, 0))
                p.addLine(to: pt(G.yearCalInner, a1))
                p.addLine(to: pt(r, a1))
                for i in 1...8 { p.addLine(to: pt(r, a1 - (a1 - a0) * Double(i) / 8)) }
                p.addLine(to: pt(G.platter - 1, a0))
            }
            ctx.stroke(step, with: .color(tone(Self.rollBlue, 0.5)), style: style)
            return
        }
        guard let b = spec.rollUntil else { return }

        if spec.scale == .day, let now = spec.nowAngle, abs(now - b) < 0.01 { return }

        let outer = spec.scale == .day ? G.dayOuter : G.platter - 1
        ctx.stroke(line(0, outer, b), with: .color(tone(Self.rollBlue, 0.5)), style: style)
    }

    private func drawCenter(_ ctx: inout GraphicsContext) {
        if metal {

            ctx.fill(circle(spec.hub + 1), with: steel)
            ctx.fill(circle(spec.hub - 1.2), with: .color(.black))
            return
        }
        let disc = circle(spec.hub)
        ctx.fill(disc, with: .color(tone(ground, 0)))
        ctx.stroke(disc, with: .color(tone(Self.separator, 0.5)), lineWidth: max(0.8, 0.8 * k))
    }

    private func drawPivot(_ ctx: inout GraphicsContext) {
        let hand = spec.nowAngle != nil && (spec.scale == .day || spec.scale == .week || (spec.scale == .year && !spec.grid)) || gridHand != nil
        if metal {
            var c = ctx
            c.addFilter(.shadow(color: .black.opacity(0.6), radius: 1.2 * k, x: 0, y: 1.2 * k))
            c.fill(dot(pt(0, 0), 4.8 * k), with: steel)
            let pin = hand || spec.todaySlot != nil ? Self.red : Self.plate
            let top = CGPoint(x: pt(0, 0).x - 0.9 * k, y: pt(0, 0).y - 1.1 * k)
            ctx.fill(dot(pt(0, 0), 3 * k), with: .radialGradient(Gradient(colors: [MetalTone(pin).mixed(0.45), MetalTone(pin).mixed(-0.15)]),
                                                              center: top, startRadius: 0, endRadius: 3.6 * k))
            return
        }
        ctx.fill(dot(pt(0, 0), 3 * k), with: .color(hand || spec.todaySlot != nil ? Self.red : Self.secondary))
    }

    static let plate = Color(red: 84 / 255, green: 87 / 255, blue: 94 / 255)

    private var steel: GraphicsContext.Shading {
        let r = 176 * k * 0.72, c = pt(0, 0)
        return .linearGradient(Gradient(colors: [Color(white: 0.96), Color(white: 0.56), Color(white: 0.80), Color(white: 0.46)]),
                               startPoint: CGPoint(x: c.x - r, y: c.y - r), endPoint: CGPoint(x: c.x + r, y: c.y + r))
    }

    private func brushed(_ color: Color, at p: CGPoint) -> GraphicsContext.Shading {
        let m = MetalTone(color)
        let light = m.mixed(0.10), dark = m.mixed(-0.34), mid = m.mixed(-0.14)
        return .conicGradient(Gradient(colors: [light, mid, dark, mid, light, mid, dark, mid, light]), center: p, angle: .degrees(-128))
    }

    private func drawGrain(_ ctx: GraphicsContext, in area: Path, from c: CGPoint, reach: CGFloat) {
        var rays = [Path(), Path(), Path()]
        for i in 0..<300 {
            let seed = (i * 7919 + 13) % 97
            let t = (Double(i) * 1.2 + Double(seed % 10) * 0.08) * .pi / 180
            let from = reach * CGFloat(seed % 7) * 0.02
            var ray = Path()
            ray.move(to: CGPoint(x: c.x + CGFloat(cos(t)) * from, y: c.y + CGFloat(sin(t)) * from))
            ray.addLine(to: CGPoint(x: c.x + CGFloat(cos(t)) * reach, y: c.y + CGFloat(sin(t)) * reach))
            rays[seed % 3].addPath(ray)
        }
        var inside = ctx
        inside.clip(to: area)
        for (ray, color) in zip(rays, [Color.black.opacity(0.10), .white.opacity(0.07), .black.opacity(0.05)]) {
            inside.stroke(ray, with: .color(color), lineWidth: 0.45 * k)
        }
    }

    private func sheen(_ a: [Double], dark: Bool? = nil) -> GraphicsContext.Shading {
        let base: Color = (dark ?? darkDial) ? .white : .black
        let c = [0, 1, 2, 1, 0, 1, 2, 1, 0].map { base.opacity(a[$0]) }
        return .conicGradient(Gradient(colors: c), center: pt(0, 0), angle: .degrees(-128))
    }

    private func drawMinuteTrack(_ ctx: inout GraphicsContext) {
        func tick(_ a: Double, _ color: Color, _ w: CGFloat) {
            ctx.stroke(line(177.3, 180.3, a), with: .color(color), lineWidth: w * k)
        }
        let count: Int
        switch spec.scale {
        case .year: count = spec.grid ? spec.yearColumns : 48
        case .month: count = max(1, spec.unitStarts.count) * 2
        case .week: count = 56
        case .day: count = 96
        }
        let turned = spec.scale == .year && spec.grid ? spec.yearTurn : 0
        for i in 0..<max(1, count) { tick(Double(i) / Double(max(1, count)) * 360 - turned, darkDial ? .white.opacity(0.8) : .black.opacity(0.7), 0.6) }
        if let (a, _) = gridHand { tick(a, mark, 1.2) }
    }

    private func drawSunkenMiddle(_ ctx: inout GraphicsContext) {
        ctx.fill(circle(70), with: sheen(darkDial ? [0.02, 0.14, 0.26] : [0.02, 0.05, 0.09], dark: false))
        ctx.stroke(circle(70.2), with: steel, lineWidth: 1.5 * k)
    }

    private func drawMetalHand(_ ctx: inout GraphicsContext, angle a: Double, to end: CGFloat, tip: Bool) {
        let c = pt(0, 0), t = (a + turn) * .pi / 180

        func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            let s = CGFloat(sin(t)), o = CGFloat(cos(t))
            return CGPoint(x: c.x + (y * s + x * o) * k, y: c.y + (x * s - y * o) * k)
        }
        let outline: [(y: CGFloat, w: CGFloat)] = [(-16, 1.5), (-9, 1.9), (0, 2.0), (end * 0.45, 1.05), (end, 0.55)]
        func half(_ side: CGFloat) -> Path {
            Path { p in
                p.move(to: at(0, outline[0].y))
                for q in outline { p.addLine(to: at(side * q.w, q.y)) }
                p.addLine(to: at(0, end))
                p.closeSubpath()
            }
        }
        let red = MetalTone(Self.red)

        let facing = sin(t) + cos(t) < 0
        var raised = ctx
        raised.addFilter(.shadow(color: .black.opacity(0.55), radius: 1.5 * k, x: 1.0 * k, y: 2.2 * k))
        raised.drawLayer { layer in
            layer.fill(half(-1), with: .color(red.mixed(facing ? -0.28 : 0.10)))
            layer.fill(half(1), with: .color(red.mixed(facing ? 0.10 : -0.28)))
            if tip {
                let p = pt(end, a)
                layer.fill(dot(p, 3.8 * k), with: .radialGradient(Gradient(colors: [red.mixed(0.5), red.mixed(-0.12), red.mixed(-0.35)]),
                                                                 center: CGPoint(x: p.x - 1.2 * k, y: p.y - 1.4 * k), startRadius: 0, endRadius: 5 * k))
            }
        }
    }

    func drawSelection(_ ctx: inout GraphicsContext, item: WheelItem, a0: Double, a1: Double) {
        let (r0, r1) = spec.laneRadii(item)
        let path = sector(r0, r1, a0, a1)

        ctx.fill(path, with: .color(ground))
        fillEvent(&ctx, path, color: item.color)

        drawTitle(&ctx, item.title, r0: r0, r1: r1, a0: a0, a1: a1, color: metal ? MetalTone(item.color).ink : Self.eventName)
        ctx.stroke(sector(r0 - 4, r1 + 4, a0 - 1.5, a1 + 1.5), with: .color(.primary),
                   style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
        for a in [a0, a1] { drawHandle(&ctx, pt((r0 + r1) / 2, a), color: item.color) }
    }

    func drawDropPreview(_ ctx: inout GraphicsContext, a0: Double, a1: Double, color: Color) {
        let a1 = max(a1, a0 + 0.8)

        ctx.fill(sector(spec.hole, G.pieOuter, a0, a1), with: .color(color.opacity(0.55)))
        ctx.stroke(sector(spec.hole, G.pieOuter, a0, a1), with: .color(.primary),
                   style: StrokeStyle(lineWidth: 2 * k, dash: [5 * k, 3 * k]))
    }

    func drawDropPreviewCells(_ ctx: inout GraphicsContext, frames: [(a0: Double, a1: Double, r0: CGFloat, r1: CGFloat)], color: Color) {
        var path = Path()
        for f in frames { path.addPath(sector(f.r0, f.r1, f.a0, f.a1)) }
        ctx.fill(path, with: .color(color.opacity(0.55)))
        ctx.stroke(path, with: .color(.primary), style: StrokeStyle(lineWidth: 2 * k, dash: [5 * k, 3 * k]))
    }

    private func drawHandle(_ ctx: inout GraphicsContext, _ p: CGPoint, color: Color) {
        var c = ctx
        c.addFilter(.shadow(color: .black.opacity(0.3), radius: 2, y: 1))
        c.fill(dot(p, 8 * k), with: .color(.white))
        ctx.stroke(dot(p, 8 * k), with: .color(color), lineWidth: 3 * k)
    }
}

struct MetalTone {
    let r: Double, g: Double, b: Double

    init(_ color: Color) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        (self.r, self.g, self.b) = (Double(r), Double(g), Double(b))
    }

    func mixed(_ t: Double) -> Color {
        let to = t > 0 ? 1.0 : 0.0, k = abs(t)
        return Color(red: r + (to - r) * k, green: g + (to - g) * k, blue: b + (to - b) * k)
    }

    var light: Double {
        func linear(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
    }

    func contrast(_ other: MetalTone) -> Double { (max(light, other.light) + 0.05) / (min(light, other.light) + 0.05) }

    var ink: Color { light > 0.52 ? Color(white: 0.08) : .white }
}

enum TitleWrap {
    private enum Kind { case hiragana, katakana, kanji, other }

    private static func kind(_ ch: Character) -> Kind {
        guard let v = ch.unicodeScalars.first?.value else { return .other }
        switch v {
        case 0x3040...0x309F: return .hiragana
        case 0x30A0...0x30FF: return .katakana
        case 0x4E00...0x9FFF, 0x3400...0x4DBF: return .kanji
        default: return .other
        }
    }

    static func split(_ s: String, into count: Int) -> [String] {
        let chars = Array(s)
        guard count > 1, chars.count > 1 else { return [s] }
        var cuts = Set<Int>()
        var run = 0
        for i in 1..<chars.count {
            let a = kind(chars[i - 1]), b = kind(chars[i])
            if a != b || chars[i - 1] == " " { cuts.insert(i) }
            run = a == .kanji ? run + 1 : 0
            if a == .kanji && b == .kanji && run % 2 == 0 { cuts.insert(i) }
        }
        if cuts.isEmpty { cuts = Set(1..<chars.count) }

        var result: [String] = []
        var start = 0
        for n in 1..<count {
            let target = Double(chars.count) * Double(n) / Double(count)
            guard let cut = cuts.filter({ $0 > start && $0 < chars.count }).min(by: { abs(Double($0) - target) < abs(Double($1) - target) }) else { break }
            result.append(String(chars[start..<cut]).trimmingCharacters(in: .whitespaces))
            start = cut
        }
        result.append(String(chars[start...]).trimmingCharacters(in: .whitespaces))
        return result
    }
}

struct WheelEntry: TimelineEntry {
    let date: Date
    let spec: WheelSpec?
    let plus: Bool
    let dimPast: Bool
    var background: WidgetBackground = .automatic
    var dial: WidgetBackground = .automatic

    var upcoming: [Occurrence] = []

    var handLabel: Bool? = nil
}

struct WheelWidgetView: View {
    let entry: WheelEntry

    var sampleKind: Kind? = nil

    var corners = true

    var half = false
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.widgetFamily) private var widgetFamily

    @Environment(\.widgetRenderingMode) private var renderingMode

    enum Kind { case small, medium, large, extraLarge, portrait, half }

    static let paywallURL = URL(string: "timespinner://plus")!

    static func openURL(scale: Scale?) -> URL? {
        scale.flatMap { URL(string: "timespinner://open?scale=\($0.rawValue)") }
    }

    static func openScale(from url: URL) -> Scale? {
        guard url.scheme == "timespinner", url.host == "open" else { return nil }
        let raw = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "scale" }?.value
        return raw.flatMap(Scale.init(rawValue:))
    }

    private var kind: Kind {
        if let sampleKind { return sampleKind }
        if half { return .half }
        switch widgetFamily {
        case .systemSmall: return .small
        case .systemMedium: return .medium
        case .systemLarge: return .large
        case .systemExtraLarge: return .extraLarge
        default: return .portrait
        }
    }

    var body: some View {
        let _ = sampleKind == nil ? WidgetTrace.note("render \(entry.spec?.scale.rawValue ?? "-") \(widgetFamily)") : ()
        GeometryReader { geo in
            Group {
                switch kind {
                case .small:
                    dial(min(geo.size.width, geo.size.height) - 16)
                        .frame(width: geo.size.width, height: geo.size.height)
                        .overlay { arcCorners(diameter: min(geo.size.width, geo.size.height) - 16, size: 9) }
                case .medium, .extraLarge:
                    let d = geo.size.height - 16
                    HStack(spacing: 0) {
                        dial(d).frame(width: d + 16, height: geo.size.height)
                            .overlay { arcCorners(diameter: d, size: kind == .extraLarge ? 17 : 9) }

                        list(rows: kind == .extraLarge ? max(5, Int((geo.size.height - 24 + 8) / 39.5)) : 4,
                             columns: kind == .extraLarge ? 2 : 1, big: kind == .extraLarge, skip: 3)
                            .padding(.vertical, 12).padding(.trailing, 14).padding(.leading, 4)
                    }
                case .large:
                    largeLayout(geo.size)
                case .half:
                    halfLayout(geo.size)
                case .portrait:

                    let d = geo.size.width - 16
                    VStack(spacing: 0) {
                        dial(d).frame(width: geo.size.width, height: d + 16)
                            .overlay { arcCorners(diameter: d, size: 17) }

                        list(rows: max(4, Int((geo.size.height - (d + 16) - 14 + 8) / 39.5)), columns: 2, big: true, skip: 3)
                            .padding(.horizontal, 16).padding(.bottom, 14)
                    }
                }
            }
            .overlay { lock }

            .id("\(entry.date.timeIntervalSince1970)|\(entry.spec?.scale.rawValue ?? "")")
            .transition(.identity)
            .contentTransition(.identity)
            .transaction { $0.animation = nil; $0.disablesAnimations = true }
        }
        .environment(\.locale, Localizer.locale)
        .environment(\.colorScheme, entry.background.scheme ?? colorScheme)
        .widgetURL(entry.plus ? WheelWidgetView.openURL(scale: entry.spec?.scale) : WheelWidgetView.paywallURL)
        .containerBackground(for: .widget) { PatternFill(style: entry.background, square: true).environment(\.colorScheme, entry.background.scheme ?? colorScheme) }
    }

    private func cycleArea(radius: CGFloat) -> some View {
        let rows = 9
        let h = radius * 2 / CGFloat(rows)
        return VStack(spacing: 0) {
            ForEach(0..<rows, id: \.self) { i in
                let top = -radius + CGFloat(i) * h
                let far = max(abs(top), abs(top + h))
                let width = 2 * (max(0, radius * radius - far * far)).squareRoot()
                Button(intent: CycleWidgetScaleIntent()) {
                    Color.clear.frame(width: max(width, 1), height: h)
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private func dial(_ diameter: CGFloat, turn: Double = 0) -> some View {
        let side = diameter * G.base / (G.platter * 2)
        if let spec = entry.spec {

            let mono = renderingMode != .fullColor
            ZStack {
                if mono {

                    Circle()
                        .strokeBorder(Color.white.opacity(0.5), lineWidth: 1)
                        .frame(width: diameter, height: diameter)
                } else {
                    Circle()
                        .fill(entry.dial.color)
                        .overlay { PatternFill(style: entry.dial, square: true).clipShape(Circle()) }
                        .overlay(Circle().strokeBorder(Color(uiColor: .separator).opacity(0.5), lineWidth: 0.5))
                        .shadow(color: .black.opacity(0.14), radius: 10 * side / G.base, y: 2 * side / G.base)
                        .frame(width: diameter, height: diameter)
                }
                Canvas { ctx, _ in
                    WheelPainter(spec: spec, k: side / G.base, dimPast: entry.dimPast, surface: entry.dial.color, handLabel: entry.handLabel ?? SharedStore.handLabel, mono: mono, turn: turn, upperHalf: kind == .half).drawBase(&ctx)
                }
                .frame(width: side, height: side)
                .blurIf(!entry.plus, radius: 5)
                if mono {

                    Canvas { ctx, _ in
                        WheelPainter(spec: spec, k: side / G.base, dimPast: entry.dimPast, surface: entry.dial.color, handLabel: entry.handLabel ?? SharedStore.handLabel, mono: true, turn: turn).drawNow(&ctx)
                    }
                    .frame(width: side, height: side)
                    .blurIf(!entry.plus, radius: 5)
                    .widgetAccentable()
                }

                if entry.plus { cycleArea(radius: G.pieOuter * side / G.base) }
            }
            .environment(\.colorScheme, entry.dial.scheme ?? colorScheme)
        } else {
            Circle()
                .strokeBorder(Color(uiColor: .tertiarySystemFill), lineWidth: 12)
                .frame(width: diameter, height: diameter)
        }
    }

    @ViewBuilder
    private var lock: some View {
        if !entry.plus {
            VStack(spacing: 6) {
                Image(systemName: "lock.fill").font(kind == .small ? .body : .title2)

                Text(verbatim: Phrase.keep(String(localized: "The widget is available with TimeSpinner Plus.", bundle: .localized)))
                    .font((kind == .small ? Font.caption : .subheadline).weight(.semibold))
                    .multilineTextAlignment(.center)
            }
            .padding(kind == .small ? 10 : 16)
            .background {

                if renderingMode == .fullColor {
                    RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.regularMaterial)
                } else {
                    RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.white.opacity(0.6), lineWidth: 1)
                }
            }
            .padding(kind == .small ? 10 : 24)
        }
    }

    private func arcCorners(diameter: CGFloat, size: CGFloat, dateAngle: Double = 315, eventAngles: [Double] = [45, 225, 135]) -> some View {

        let scale = entry.spec?.scale ?? .day
        func runs(_ template: String) -> [CornerArc.Part] {
            Fmt.markedRuns(entry.date, template, scale: scale).map {
                CornerArc.Part(text: $0.text, weight: $0.mark ? .bold : .semibold, style: .primary, color: $0.mark ? WheelPainter.red : nil)
            }
        }

        let year = scale == .year
        let date: [CornerArc.Line] = [
            .init(size: size * 0.82, parts: runs(year ? "yMdEEE" : "MdEEE"), compact: runs(year ? "yMd" : "Md")),
            .init(size: size, parts: [.init(text: Fmt.time(entry.date), weight: .semibold, style: .primary)]),
        ]
        var items = [CornerArc(angle: dateAngle, lines: date)]
        for (i, angle) in eventAngles.enumerated() where entry.upcoming.indices.contains(i) {
            let oc = entry.upcoming[i]

            let left: [CornerArc.Part] = entry.plus ? Fmt.countdown(oc, now: entry.date).map { text in
                [CornerArc.Part(text: " ", weight: .semibold, style: .primary)] + Fmt.countdownRuns(text).map {
                    CornerArc.Part(text: $0.text, weight: $0.number ? .bold : .semibold, style: .primary, color: $0.number ? oc.color : nil)
                }
            } ?? [] : []
            items.append(CornerArc(angle: angle, lines: [

                .init(size: size * 0.82, parts: [.init(text: Fmt.short(oc, now: entry.date), weight: .semibold, style: .primary)] + left,
                      compact: [.init(text: Fmt.short(oc, now: entry.date, weekday: false), weight: .semibold, style: .primary)] + left),
                .init(size: size, parts: [.init(text: oc.title, weight: .semibold, style: .primary, dot: oc.color)]),
            ], blurred: !entry.plus))
        }
        return CornerArcs(items: corners ? items : [], radius: diameter / 2)
    }

    private func halfLayout(_ size: CGSize) -> some View {
        let diameter = min((size.height - 8) * 2, size.width - 8)
        return dial(diameter, turn: -(entry.spec?.halfCenter ?? 0))
            .position(x: size.width / 2, y: size.height - 6)
            .frame(width: size.width, height: size.height)
            .clipped()

            .overlay(alignment: .top) {
                arcCorners(diameter: diameter, size: min(17, max(9, size.width * 0.049)), dateAngle: 308, eventAngles: [52])
                    .frame(width: size.width, height: (size.height - 6) * 2)
            }
    }

    private func largeLayout(_ size: CGSize) -> some View {
        dial(min(size.width, size.height) - 16)
            .frame(width: size.width, height: size.height)

            .overlay { arcCorners(diameter: min(size.width, size.height) - 16, size: min(17, max(9, min(size.width, size.height) * 0.049))) }
    }

    private func list(rows: Int, columns: Int = 1, big: Bool, skip: Int = 0) -> some View {
        let items = Array(entry.upcoming.dropFirst(skip).prefix(rows * columns))
        return VStack(alignment: .leading, spacing: big ? 8 : 5) {

            if entry.upcoming.isEmpty {
                Text("No upcoming events.")
                    .font(.system(size: big ? 13 : 11))
                    .foregroundStyle(.secondary)
            }
            HStack(alignment: .top, spacing: 12) {
                ForEach(0..<columns, id: \.self) { c in
                    VStack(alignment: .leading, spacing: big ? 8 : 5) {
                        ForEach(Array(items.dropFirst(c * rows).prefix(rows))) { oc in
                            row(oc, big: big)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .blurIf(!entry.plus, radius: 4)
    }

    private static func dateLine(_ date: String, left: String?, color: Color, bold: Font) -> AttributedString {
        var line = AttributedString(date)
        if let left {
            line += AttributedString("  ")
            line += Fmt.countdownText(left, color: color, bold: bold)
        }
        return line
    }

    private func row(_ oc: Occurrence, big: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Circle().fill(oc.color).frame(width: big ? 8 : 7, height: big ? 8 : 7)
            VStack(alignment: .leading, spacing: 0) {
                Text(oc.title)
                    .font(.system(size: big ? 14 : 12, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                let left = entry.plus ? Fmt.countdown(oc, now: entry.date) : nil
                Text(Self.dateLine(Fmt.short(oc, now: entry.date), left: left, color: oc.color,
                                   bold: .system(size: big ? 12 : 10, weight: .bold).monospacedDigit()))
                    .font(.system(size: big ? 12 : 10, weight: .semibold))
                    .foregroundStyle(.primary)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(left == nil ? 0.7 : 0.6)
            }
        }
    }
}

extension Fmt {

    static func countdownText(_ text: String, color: Color, bold: Font) -> AttributedString {
        var out = AttributedString()
        for run in countdownRuns(text) {
            var part = AttributedString(run.text)
            if run.number {
                part.foregroundColor = color
                part.font = bold
            }
            out += part
        }
        return out
    }
}

struct CornerArc {
    struct Part {
        let text: String
        let weight: Font.Weight
        let style: HierarchicalShapeStyle
        var dot: Color? = nil

        var color: Color? = nil
    }
    struct Line {
        let size: CGFloat
        let parts: [Part]

        var compact: [Part]? = nil
    }

    let angle: Double

    let lines: [Line]
    var blurred = false
}

struct CornerArcs: View {
    let items: [CornerArc]

    let radius: CGFloat

    var body: some View {
        ZStack {
            Canvas { ctx, size in draw(&ctx, size, items.filter { !$0.blurred }) }

            if items.contains(where: \.blurred) {
                Canvas { ctx, size in draw(&ctx, size, items.filter { $0.blurred }) }.blur(radius: 4)
            }
        }
        .allowsHitTesting(false)
    }

    #if DEBUG

    nonisolated(unsafe) static var debugCuts = 0
    nonisolated(unsafe) static var debugOverlaps = 0
    #endif

    private struct Glyph {
        let text: String
        let font: Font
        let color: Color?
        let style: HierarchicalShapeStyle
        let angle: Double
    }
    private typealias Glyphs = [Glyph]

    private struct WidthKey: Hashable {
        let text: String
        let size: CGFloat
        let weight: Font.Weight
        let env: Int
    }
    nonisolated(unsafe) private static var widthCache: [WidthKey: CGFloat] = [:]
    private static let widthLock = NSLock()
    #if DEBUG

    nonisolated(unsafe) static var debugMeasures = 0
    nonisolated(unsafe) static var debugCacheHits = 0
    #endif

    private static func envKey(_ ctx: GraphicsContext) -> Int {
        var h = Hasher()
        h.combine(ctx.environment.locale.identifier)
        h.combine(ctx.environment.legibilityWeight == .bold)
        h.combine(ctx.environment.dynamicTypeSize)
        h.combine(ctx.environment.displayScale)
        return h.finalize()
    }

    private static func charWidth(_ ctx: inout GraphicsContext, _ s: String, font: Font, size: CGFloat, weight: Font.Weight, env: Int) -> CGFloat {
        let key = WidthKey(text: s, size: size, weight: weight, env: env)
        widthLock.lock()
        if let w = widthCache[key] {
            #if DEBUG
            debugCacheHits += 1
            #endif
            widthLock.unlock()
            return w
        }
        widthLock.unlock()
        let w = ctx.resolve(Text(s).font(font)).measure(in: CGSize(width: 500, height: 500)).width
        widthLock.lock()
        if widthCache.count > 20000 { widthCache.removeAll(keepingCapacity: true) }
        widthCache[key] = w
        #if DEBUG
        debugMeasures += 1
        #endif
        widthLock.unlock()
        return w
    }

    private func draw(_ ctx: inout GraphicsContext, _ size: CGSize, _ items: [CornerArc]) {
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        let margin: CGFloat = 4

        let gap: CGFloat = 2
        func point(_ r: CGFloat, _ a: Double) -> CGPoint {
            let t = a * .pi / 180
            return CGPoint(x: c.x + r * CGFloat(sin(t)), y: c.y - r * CGFloat(cos(t)))
        }
        func inside(_ p: CGPoint, _ pad: CGFloat) -> Bool {
            p.x >= margin + pad && p.x <= size.width - margin - pad && p.y >= margin + pad && p.y <= size.height - margin - pad
        }

        func halfAt(_ r: CGFloat, _ h: CGFloat, _ angle: Double) -> Double {
            var half = 0.0
            while half < 80, inside(point(r, angle - half - 0.5), h / 2), inside(point(r, angle + half + 0.5), h / 2) { half += 0.5 }
            return half
        }
        func width(_ g: Glyphs) -> Double { g.reduce(0) { $0 + $1.angle } }
        var all: [(item: Int, r: CGFloat, h: CGFloat, from: Double, to: Double)] = []
        for (index, item) in items.enumerated() {
            let upper = item.angle < 90 || item.angle > 270

            func attempt(_ scale: CGFloat, wrap: Int, compact: Bool, cut: Bool, dropInner: Bool = false) -> [(CGFloat, CGFloat, Glyphs)]? {

                var physical: [CornerArc.Line] = []
                var r0 = radius + gap
                let source = dropInner && item.lines.count > 1 ? Array(item.lines.dropFirst()) : item.lines
                for line0 in source {
                    let line = compact && line0.compact != nil ? CornerArc.Line(size: line0.size, parts: line0.compact!) : line0
                    let h = line.size * scale

                    let fits = wrap == 0 || width(Self.glyphs(&ctx, line, scale: scale, radius: r0 + h * 0.6)) <= halfAt(r0 + h * 0.6, h, item.angle) * 2
                    if fits { physical.append(line); r0 += h * 1.15; continue }
                    guard let (a, b) = Self.split(&ctx, line, scale: scale, radius: r0 + h * 0.6, anywhere: wrap >= 2) else {
                        physical.append(line); r0 += h * 1.15; continue
                    }
                    physical += upper ? [b, a] : [a, b]
                    r0 += 2 * h * 1.15
                }
                r0 = radius + gap
                var placed: [(CGFloat, CGFloat, Glyphs)] = []
                for line in physical {
                    let h = line.size * scale
                    let r = r0 + h * 0.6
                    r0 += h * 1.15
                    let half = halfAt(r, h, item.angle)
                    var glyphs = Self.glyphs(&ctx, line, scale: scale, radius: r)
                    var total = width(glyphs)
                    if total > half * 2 {
                        if !cut { return nil }
                        let dots = Self.glyphs(&ctx, .init(size: line.size, parts: [.init(text: "…", weight: .medium, style: .secondary)]),
                                               scale: scale, radius: r)
                        var chars = Self.chars(line)
                        while glyphs.count > 1 && total + dots[0].angle > half * 2 { glyphs.removeLast(); chars.removeLast(); total = width(glyphs) }

                        while glyphs.count > 1, chars.last?.allSatisfy(\.isWhitespace) == true { glyphs.removeLast(); chars.removeLast() }
                        glyphs += dots
                        #if DEBUG
                        Self.debugCuts += 1
                        #endif
                    }
                    placed.append((r, h, glyphs))
                }
                return placed
            }
            var chosen: [(CGFloat, CGFloat, Glyphs)]? = nil

            search: for level in 0...4 {
                var k: CGFloat = 1
                while k >= 0.6 - 1e-4 {

                    if let p = attempt(k, wrap: level >= 4 ? 2 : (level >= 2 ? 1 : 0), compact: level >= 1, cut: false, dropInner: level >= 3) {
                        chosen = p; break search
                    }
                    k -= 0.04
                }
            }

            if chosen == nil {
                for k in [CGFloat(0.56), 0.52, 0.5] {
                    if let p = attempt(k, wrap: 0, compact: true, cut: false, dropInner: true) { chosen = p; break }
                }
            }
            let placed = chosen ?? attempt(0.5, wrap: 0, compact: true, cut: true, dropInner: true)!
            for (r, h, glyphs) in placed {
                let total = width(glyphs)
                all.append((index, r, h, item.angle - total / 2, item.angle + total / 2))
                var cursor = upper ? item.angle - total / 2 : item.angle + total / 2
                for glyph in glyphs {
                    let da = glyph.angle
                    let mid = upper ? cursor + da / 2 : cursor - da / 2

                    if !glyph.text.allSatisfy(\.isWhitespace) {
                        let t = glyph.color.map { ctx.resolve(Text(glyph.text).font(glyph.font).foregroundStyle($0)) }
                            ?? ctx.resolve(Text(glyph.text).font(glyph.font).foregroundStyle(glyph.style))
                        let p = point(r, mid)
                        var g = ctx
                        g.translateBy(x: p.x, y: p.y)
                        g.rotate(by: .degrees(upper ? mid : mid - 180))
                        g.draw(t, at: .zero, anchor: .center)
                    }
                    cursor = upper ? cursor + da : cursor - da
                }
            }
        }
        #if DEBUG

        for i in all.indices { for j in (i + 1)..<all.count where all[i].item != all[j].item {
            let a = all[i], b = all[j]
            let radial = abs(a.r - b.r) < (a.h + b.h) / 2
            func norm(_ x: Double) -> Double { (x.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360) }
            var d = abs(norm((a.from + a.to) / 2) - norm((b.from + b.to) / 2)); d = min(d, 360 - d)
            if radial && d < ((a.to - a.from) + (b.to - b.from)) / 2 { Self.debugOverlaps += 1 }
        } }
        #endif
    }

    private static func split(_ ctx: inout GraphicsContext, _ line: CornerArc.Line, scale: CGFloat, radius: CGFloat, anywhere: Bool) -> (CornerArc.Line, CornerArc.Line)? {
        guard line.parts.count == 1 else { return nil }
        let part = line.parts[0]
        let g = part.text.map(String.init)
        guard g.count >= 2 else { return nil }
        func w(_ text: String, dot: Color?) -> Double {
            glyphs(&ctx, .init(size: line.size, parts: [.init(text: text, weight: part.weight, style: part.style, dot: dot)]), scale: scale, radius: radius).reduce(0) { $0 + $1.angle }
        }
        let cut: Int
        if let dash = g.firstIndex(where: { $0 == "〜" || $0 == "–" }), dash >= 1, dash < g.count - 1 {
            cut = dash + 1
        } else {
            let spaces = g.indices.filter { g[$0].allSatisfy(\.isWhitespace) && $0 >= 1 && $0 < g.count - 1 }
            if !spaces.isEmpty {
                cut = spaces.min { i, j in
                    max(w(g[..<i].joined(), dot: part.dot), w(g[(i + 1)...].joined(), dot: nil)) <
                        max(w(g[..<j].joined(), dot: part.dot), w(g[(j + 1)...].joined(), dot: nil))
                }!
            } else if anywhere, !part.text.unicodeScalars.contains(where: { $0.properties.isAlphabetic && $0.value < 0x0250 }) {
                cut = (g.count + 1) / 2
            } else {
                return nil
            }
        }
        let first = g[..<cut].joined().trimmingCharacters(in: .whitespaces)
        let second = g[cut...].joined().trimmingCharacters(in: .whitespaces)
        guard !first.isEmpty, !second.isEmpty else { return nil }
        return (.init(size: line.size, parts: [.init(text: first, weight: part.weight, style: part.style, dot: part.dot)]),
                .init(size: line.size, parts: [.init(text: second, weight: part.weight, style: part.style)]))
    }

    private static func chars(_ line: CornerArc.Line) -> [String] {
        line.parts.flatMap { part in (part.dot == nil ? [] : ["●", " "]) + part.text.map(String.init) }
    }

    private static func glyphs(_ ctx: inout GraphicsContext, _ line: CornerArc.Line, scale: CGFloat, radius: CGFloat) -> Glyphs {
        var out: Glyphs = []
        let env = envKey(ctx)
        for part in line.parts {
            let size = line.size * scale
            let font = Font.system(size: size, weight: part.weight).monospacedDigit()
            func add(_ s: String, _ color: Color?) {
                let w = charWidth(&ctx, s, font: font, size: size, weight: part.weight, env: env)
                out.append(Glyph(text: s, font: font, color: color, style: part.style, angle: Double(w / radius) * 180 / .pi))
            }
            if let dot = part.dot { add("●", dot); add(" ", nil) }
            for ch in part.text { add(String(ch), part.color) }
        }
        return out
    }
}

extension View {

    @ViewBuilder func blurIf(_ on: Bool, radius: CGFloat) -> some View {
        if on { blur(radius: radius) } else { self }
    }
}
