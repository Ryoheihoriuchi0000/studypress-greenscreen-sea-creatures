import AppIntents
import SwiftUI
import WidgetKit

struct Provider: TimelineProvider {

    var half = false

    func placeholder(in context: Context) -> WheelEntry {
        WheelEntry(date: Date(), spec: nil, plus: true, dimPast: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (WheelEntry) -> Void) {
        Localizer.apply()
        completion(entry(scale: SharedStore.widgetScale, at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WheelEntry>) -> Void) {
        Task {
            WidgetTrace.note("timeline start")

            Localizer.apply()

            let switched = SharedStore.widgetSwitchedAt.map { Date().timeIntervalSince($0) < 15 } ?? false

            if !switched {
                await CloudPeek.withTimeout(seconds: 3) {
                    await PlusEntitlement.refreshFromWidget()
                    if CloudPeek.canRead { await CloudPeek.pullEvents() }
                }
            }
            WidgetTrace.note("cloud done")

            let now = Date()
            let base = Date(timeIntervalSince1970: floor(now.timeIntervalSince1970 / 60) * 60)
            let scale = SharedStore.widgetScale

            let mine = SharedStore.loadEvents()
            let phone = PhoneCalendar.withoutDuplicates(PhoneCalendar.events(in: PhoneCalendar.window(around: now)), of: mine)

            let entries = (0..<(switched ? 1 : 15)).map { i -> WheelEntry in
                let t = base.addingTimeInterval(Double(i) * 60)
                return entry(scale: SharedStore.widgetScale(at: t), at: t, mine: mine, phone: phone)
            }
            WidgetTrace.note("timeline done entries=\(entries.count) scale=\(scale.rawValue) switched=\(switched)")
            completion(Timeline(entries: entries, policy: switched ? .after(base.addingTimeInterval(60)) : .atEnd))
        }
    }

    private func entry(scale: Scale, at date: Date, mine: [SpiderEvent]? = nil, phone: [SpiderEvent]? = nil) -> WheelEntry {

        let plus = SharedStore.plusEffective && (SharedStore.plusUntil.map { $0 > date } ?? true)
        let mine = mine ?? SharedStore.loadEvents()
        let events = plus ? mine + (phone ?? PhoneCalendar.withoutDuplicates(PhoneCalendar.events(in: PhoneCalendar.window(around: Date())), of: mine)) : mine

        let display = SharedStore.displayFree(at: date)
        let spec = half ? WheelSpec.half(scale: scale, events: events, at: date, grid: SharedStore.yearGridStored && display)
            : WheelSpec.build(scale: scale, anchor: date, events: events, now: date,
                              rolling: SharedStore.rollingStored(scale) && display, rollTo: SharedStore.rollTo(scale),
                              grid: SharedStore.yearGridStored && display)

        let soon = events.upcoming(from: date, scale: scale, limit: 20)
        return WheelEntry(date: date, spec: spec, plus: plus, dimPast: SharedStore.dimPastStored && display,
                          background: SharedStore.shownColor(SharedStore.widgetBackground, plus: plus), dial: SharedStore.shownColor(SharedStore.widgetDial, plus: plus), upcoming: soon,
                          handLabel: SharedStore.handLabelStored && display)
    }
}

struct SpiderWheelWidget: Widget {

    static var families: [WidgetFamily] {
        var out: [WidgetFamily] = [.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge]
        if #available(iOS 27.0, *) { out.append(.systemExtraLargePortrait) }
        return out
    }

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SpiderWheel", provider: Provider()) { entry in
            WheelWidgetView(entry: entry)
        }
        .configurationDisplayName("TimeSpinner")
        .description("Shows the year, month or day wheel. Tap inside the wheel to switch.")
        .supportedFamilies(Self.families)
        .contentMarginsDisabled()
    }
}

struct SpiderHalfWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SpiderHalf", provider: Provider(half: true)) { entry in
            WheelWidgetView(entry: entry, half: true)
        }
        .configurationDisplayName("TimeSpinner")
        .description("See your schedule on a large half circle, with the time and your current or next event.")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
    }
}

@main
struct SpiderWidgetBundle: WidgetBundle {
    var body: some Widget {
        SpiderWheelWidget()
        SpiderHalfWidget()
    }
}
