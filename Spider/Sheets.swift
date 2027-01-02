import EventKitUI
import SwiftUI

struct EventDraft: Identifiable {
    let id = UUID()
    var event: SpiderEvent
    var occurrence: Occurrence?

    var scale: Scale? = nil

    var overlapScale: Scale? = nil
}

struct EventEditor: View {
    @Environment(CalendarStore.self) private var store
    @Environment(TagStore.self) private var tagStore
    @Environment(\.dismiss) private var dismiss
    @State private var event: SpiderEvent

    @State private var endMode: RepeatEndMode
    @State private var endCount: Int
    @State private var askSave = false

    @State private var askOverlap: CalendarStore.Scope?
    @State private var askDelete = false

    @State private var askDeleteSingle = false

    @State private var alertsDenied = false

    private static var shotDenied: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "SpiderShotDenied")
        #else
        false
        #endif
    }

    @State private var noteEditing = false

    @ObservedObject private var plus = PlusStore.shared
    @State private var showPaywall = false
    let occurrence: Occurrence?
    let scale: Scale?
    let overlapScale: Scale
    var onCreated: () -> Void = {}

    init(draft: EventDraft, onCreated: @escaping () -> Void = {}) {
        var event = draft.event

        if let oc = draft.occurrence {
            event.start = oc.start
            event.end = oc.end
        }
        _event = State(initialValue: event)
        _endMode = State(initialValue: RepeatEndMode(end: event.repeatEnd, count: event.repeatCount))
        _endCount = State(initialValue: event.repeatCount ?? 10)
        occurrence = draft.occurrence
        scale = draft.scale
        overlapScale = draft.overlapScale ?? draft.scale ?? .day
        self.onCreated = onCreated
    }

    private var isNew: Bool { occurrence == nil }
    private var repeating: Bool { occurrence?.event.repeatRule ?? .none != .none }

    private var endBinding: Binding<Date> {
        Binding(get: {
            event.allDay ? Calendar.spider.date(byAdding: .day, value: -1, to: event.end)! : event.end
        }, set: { value in
            let cal = Calendar.spider
            event.end = event.allDay ? cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: value))! : value
            if event.end <= event.start {
                event.end = event.allDay ? cal.date(byAdding: .day, value: 1, to: event.start)! : event.start.addingTimeInterval(300)
            }
        })
    }

    private var startBinding: Binding<Date> {
        Binding(get: { event.start }, set: { value in
            let cal = Calendar.spider
            let start = event.allDay ? cal.startOfDay(for: value) : value
            if event.allDay {
                let days = max(1, cal.dateComponents([.day], from: event.start, to: event.end).day ?? 1)
                event.end = cal.date(byAdding: .day, value: days, to: start)!
            } else {
                event.end = start.addingTimeInterval(event.end.timeIntervalSince(event.start))
            }
            event.start = start
        })
    }

    private func setShow(day: Bool? = nil, week: Bool? = nil, month: Bool? = nil, year: Bool? = nil) {
        let d = day ?? event.showsInDay, w = week ?? event.showsInWeek, m = month ?? event.showsInMonth, y = year ?? event.showsInYear
        guard d || w || m || y else { return }
        event.day = d
        event.week = w
        event.monthYear = m
        event.year = y
    }

    private var showCount: Int { [event.showsInDay, event.showsInWeek, event.showsInMonth, event.showsInYear].filter { $0 }.count }

    private var allDayBinding: Binding<Bool> {
        Binding(get: { event.allDay }, set: { on in
            Haptic.tap()
            let cal = Calendar.spider
            event.allDay = on

            let kept = (event.alerts ?? []).filter { EventAlerts.choices(allDay: on).contains($0) }
            event.alerts = kept.isEmpty ? nil : kept
            if on {
                event.start = cal.startOfDay(for: event.start)
                event.end = cal.date(byAdding: .day, value: 1, to: event.start)!
            } else {
                event.start = cal.date(bySettingHour: 9, minute: 0, second: 0, of: event.start)!
                event.end = event.start.addingTimeInterval(3600)
            }
        })
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { shotScroll in
            Form {
                Section {
                    IMETextField("Title", text: $event.title) { NameLimit.accept($0, old: $1) }

                    ColorGrid(selection: $event.colorHex)
                } header: {
                    LimitHeader(title: "Title", count: NameLimit.units(event.title), dot: Color(hex: event.colorHex))
                }

                Section {
                    Toggle("All-day", isOn: allDayBinding)

                    DateTimeRow(title: "Starts", selection: startBinding, range: nil, allDay: event.allDay)
                    DateTimeRow(title: "Ends", selection: endBinding, range: event.start..., allDay: event.allDay)
                    Picker("Repeat", selection: Binding(get: { event.repeatRule }, set: { r in
                        event.repeatRule = r
                        if r == .custom && event.custom == nil { event.custom = CustomRepeat.starting(event.start) }
                    })) {
                        ForEach(RepeatRule.menu) { Text($0.label).tag($0) }
                    }
                    if event.repeatRule == .custom {
                        NavigationLink {
                            CustomRepeatView(custom: Binding(get: { event.custom ?? CustomRepeat.starting(event.start) }, set: { event.custom = $0 }),
                                             start: event.start)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Custom")
                                Text(verbatim: CustomRepeatView.summary(event.custom ?? CustomRepeat.starting(event.start), start: event.start))
                                    .font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }
                    if event.repeatRule != .none {

                        Picker("End Repeat", selection: $endMode) {
                            Text("Never").tag(RepeatEndMode.never)
                            Text("On Date").tag(RepeatEndMode.onDate)
                            Text("After").tag(RepeatEndMode.after)
                        }
                        switch endMode {
                        case .onDate:
                            DatePicker("End Date", selection: Binding(get: { event.repeatEnd ?? defaultRepeatEnd },
                                                                      set: { event.repeatEnd = $0 }),
                                       in: event.start..., displayedComponents: .date)
                        case .after:
                            Stepper(value: $endCount.haptic(), in: 1...999) {
                                Text("\(endCount) times")
                            }
                        case .never:
                            EmptyView()
                        }
                    }

                    Toggle("Show in Day View", isOn: Binding(get: { event.showsInDay }, set: { Haptic.tap(); setShow(day: $0) }))
                        .disabled(event.showsInDay && showCount == 1)
                        .accessibilityIdentifier("EventShow.day")
                    Toggle("Show in Week View", isOn: Binding(get: { event.showsInWeek }, set: { Haptic.tap(); setShow(week: $0) }))
                        .disabled(event.showsInWeek && showCount == 1)
                        .accessibilityIdentifier("EventShow.week")
                    Toggle("Show in Month View", isOn: Binding(get: { event.showsInMonth }, set: { Haptic.tap(); setShow(month: $0) }))
                        .disabled(event.showsInMonth && showCount == 1)
                        .accessibilityIdentifier("EventShow.month")
                    Toggle("Show in Year View", isOn: Binding(get: { event.showsInYear }, set: { Haptic.tap(); setShow(year: $0) }))
                        .disabled(event.showsInYear && showCount == 1)
                        .accessibilityIdentifier("EventShow.year")

                    NavigationLink {
                        AppGuideView(focusTopic: "show", focusStep: 0)
                    } label: {
                        Text("About This Setting")
                    }
                } footer: {
                    Text("The event appears only in the views that are on.")
                }
                Section {
                    alertPicker("Alert", index: 0)
                    if !(event.alerts ?? []).isEmpty {
                        alertPicker("Second Alert", index: 1)
                    }

                    Toggle("Countdown", isOn: Binding(get: { event.countdown == true }, set: { on in
                        Haptic.tap()
                        if on, !plus.isFull { showPaywall = true; return }
                        event.countdown = on ? true : nil
                    }))
                    .accessibilityIdentifier("EventCountdown")
                    .id("EventCountdownRow")
                } footer: {
                    if alertsDenied && (!(event.alerts ?? []).isEmpty || Self.shotDenied) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Notifications for TimeSpinner are off. Allow them in the Settings app.")
                            Button("Open Settings") {
                                Haptic.tap()
                                if let url = URL(string: UIApplication.openNotificationSettingsURLString) { UIApplication.shared.open(url) }
                            }
                            .font(.footnote.weight(.semibold))
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
                Section("URL") {
                    HStack {
                        TextField("URL", text: Binding(get: { event.url ?? "" }, set: { event.url = $0.isEmpty ? nil : $0 }))
                            .keyboardType(.URL)
                            .textContentType(.URL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        if let link = Self.link(event.url) {
                            Link(destination: link) {
                                Image(systemName: "arrow.up.forward.square").font(.title3)
                            }
                            .accessibilityLabel(Text("Open"))
                            .simultaneousGesture(TapGesture().onEnded { Haptic.tap() })
                        }
                    }
                }
                Section {
                    ZStack(alignment: .topLeading) {
                        if (event.note ?? "").isEmpty && !noteEditing {
                            Text("Notes")
                                .foregroundStyle(.tertiary)
                                .padding(.top, 8).padding(.leading, 5)
                                .allowsHitTesting(false)
                        }

                        IMETextView(text: Binding(get: { event.note ?? "" }, set: { event.note = $0.isEmpty ? nil : $0 }),
                                    editing: $noteEditing, minHeight: 88, maxHeight: 160, accept: NoteLimit.accept)
                    }
                } header: {
                    LimitHeader(title: "Notes", count: (event.note ?? "").count, limit: NoteLimit.count)
                }
                if !isNew {
                    Section {

                        Button(role: .destructive) {
                            Haptic.tap()
                            if repeating { askDelete = true } else { askDeleteSingle = true }
                        } label: {
                            Text("Delete Event").frame(maxWidth: .infinity)
                        }
                    }
                }
            }
            .task {
                #if DEBUG

                if let delay = ProcessInfo.processInfo.environment["SPIDER_UITEST_TASK_DELAY"].flatMap(Double.init) {
                    try? await Task.sleep(for: .seconds(delay))
                    alertsDenied.toggle()
                    return
                }
                #endif
                alertsDenied = await EventAlerts.isDenied() || Self.shotDenied
            }
            #if DEBUG

            .task {
                guard UserDefaults.standard.bool(forKey: "SpiderShotEditorCountdown") else { return }
                try? await Task.sleep(for: .seconds(0.8))
                shotScroll.scrollTo("EventCountdownRow", anchor: .center)
            }
            #endif
            .sheet(isPresented: $showPaywall) { PaywallView().debugScreenFrame() }
            .navigationTitle(isNew ? "New Event" : "Edit Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {

                ToolbarItem(placement: .principal) {
                    HStack(spacing: 6) {
                        Image(systemName: "calendar").foregroundStyle(WheelPainter.red).accessibilityHidden(true)
                        Text(isNew ? "New Event" : "Edit Event")
                    }
                    .font(.headline)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isHeader)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark") { Haptic.tap(); dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "checkmark") {
                        Haptic.tap()
                        if repeating { askSave = true } else { save(.all) }
                    }
                }
            }
            .confirmationDialog("This is a repeating event.", isPresented: $askSave, titleVisibility: .visible) {

                if !repeatChanged { Button("Save for This Event Only") { save(.thisOnly) } }
                Button("Save for Future Events") { save(.future) }
            }

            .confirmationDialog("This overlaps an event.", isPresented: Binding(get: { askOverlap != nil }, set: { if !$0 { askOverlap = nil } }),
                                titleVisibility: .visible, presenting: askOverlap) { scope in
                Button("Add Side by Side") { commit(scope, overwrite: false) }
                Button("Add by Overwriting") { commit(scope, overwrite: true) }
                Button("Cancel", role: .cancel) { askOverlap = nil }
            }
            .alert("Delete this event?", isPresented: $askDeleteSingle) {
                Button("Delete Event", role: .destructive) { delete(.all) }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(verbatim: Phrase.keep(String(localized: "This cannot be undone.", bundle: .localized)))
            }
            .confirmationDialog("This is a repeating event.", isPresented: $askDelete, titleVisibility: .visible) {
                Button("Delete This Event Only", role: .destructive) { delete(.thisOnly) }
                Button("Delete All Future Events", role: .destructive) { delete(.future) }
            }
            }
        }
        .tint(WheelPainter.red)
    }

    private func alertPicker(_ title: LocalizedStringKey, index: Int) -> some View {
        let choices = EventAlerts.choices(allDay: event.allDay)
        let binding = Binding<Int?>(get: {
            let list = event.alerts ?? []
            return index < list.count ? list[index] : nil
        }, set: { value in
            var list = event.alerts ?? []
            if let value {
                if index < list.count { list[index] = value } else { list.append(value) }
                Task {
                    _ = await EventAlerts.requestAuthorization()
                    alertsDenied = await EventAlerts.isDenied()
                }
            } else if index < list.count {
                list.remove(at: index)
            }
            event.alerts = list.isEmpty ? nil : list
        })
        return Picker(title, selection: binding) {
            Text("None").tag(Int?.none)
            ForEach(choices, id: \.self) { m in
                Text(verbatim: EventAlerts.label(m, allDay: event.allDay)).tag(Int?.some(m))
            }
        }
    }

    static func link(_ text: String?) -> URL? {
        guard let raw = text?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty, !raw.contains(" ") else { return nil }
        let full = raw.contains("://") ? raw : "https://" + raw
        guard let url = URL(string: full), url.host?.contains(".") == true else { return nil }
        return url
    }

    private var defaultRepeatEnd: Date {
        Calendar.spider.date(byAdding: .month, value: 1, to: event.start)!
    }

    private var finished: SpiderEvent {
        var saved = event

        saved.title = saved.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if saved.repeatRule != .custom { saved.custom = nil }
        switch saved.repeatRule == .none ? .never : endMode {
        case .never:
            saved.repeatEnd = nil
            saved.repeatCount = nil
        case .onDate:
            if saved.repeatEnd == nil { saved.repeatEnd = defaultRepeatEnd }
            saved.repeatCount = nil
        case .after:
            saved.repeatCount = endCount
            saved.repeatEnd = saved.lastDay(count: endCount)
        }
        return saved
    }

    private var repeatChanged: Bool {
        guard let original = occurrence?.event else { return false }
        let now = finished
        let cal = Calendar.spider
        guard now.repeatRule == original.repeatRule, now.repeatCount == original.repeatCount,
              now.repeatRule != .custom || now.custom == original.custom else { return true }

        if now.repeatCount != nil { return false }
        return now.repeatEnd.map { cal.startOfDay(for: $0) } != original.repeatEnd.map { cal.startOfDay(for: $0) }
    }

    private func save(_ scope: CalendarStore.Scope) {
        let saved = finished
        let overlaps = CalendarStore.asksOverlap(saved, editing: occurrence, scope: scope)
            && !store.overlapping(saved, editing: occurrence, scope: scope, scale: overlapScale).isEmpty
        switch SharedStore.overlapDrop {
        case .ask where overlaps:

            if askSave || repeating {
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(400))
                    askOverlap = scope
                }
            } else {
                askOverlap = scope
            }
        case .cutIn where overlaps:
            commit(scope, overwrite: true)
        default:
            commit(scope, overwrite: false)
        }
    }

    private func commit(_ scope: CalendarStore.Scope, overwrite: Bool) {
        askOverlap = nil
        let saved = finished
        store.save(saved, editing: occurrence, scope: scope, overwrite: overwrite ? overlapScale : nil)
        if isNew {
            addTag(for: saved)
            onCreated()
        }
        dismiss()
    }

    private func addTag(for saved: SpiderEvent) {
        guard let scale, !saved.title.isEmpty else { return }
        let same = tagStore.tags(for: scale).filter { $0.name == saved.title }
        if let tag = same.first(where: { $0.colorHex.caseInsensitiveCompare(saved.colorHex) == .orderedSame }) {
            link(saved, to: tag)
            return
        }
        guard same.isEmpty else { return }
        let cal = Calendar.spider
        let minutes = saved.allDay
            ? max(1, cal.dateComponents([.day], from: saved.start, to: saved.end).day ?? 1) * 1440
            : max(5, Int(saved.end.timeIntervalSince(saved.start) / 60))

        let tag = Tag(scale: TagStore.group(scale), name: saved.title, minutes: minutes, allDay: saved.allDay,
                      colorHex: saved.colorHex)
        tagStore.upsert(tag)
        link(saved, to: tag)
    }

    private func link(_ saved: SpiderEvent, to tag: Tag) {
        guard var current = store.event(id: saved.id), current.tagID != tag.id else { return }
        current.tagID = tag.id
        store.upsert(current)
    }

    private func delete(_ scope: CalendarStore.Scope) {
        if let occurrence { store.delete(occurrence, scope: scope) }
        dismiss()
    }
}

struct PhoneEventView: UIViewControllerRepresentable {
    let event: EKEvent
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UINavigationController {
        let vc = EKEventViewController()
        vc.event = event
        vc.allowsEditing = true
        vc.delegate = context.coordinator
        vc.navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { _ in Haptic.tap(); context.coordinator.close() })
        return UINavigationController(rootViewController: vc)
    }

    func updateUIViewController(_ controller: UINavigationController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator { dismiss() } }

    final class Coordinator: NSObject, EKEventViewDelegate {
        let close: () -> Void
        init(close: @escaping () -> Void) { self.close = close }
        func eventViewController(_ controller: EKEventViewController, didCompleteWith action: EKEventViewAction) { close() }
    }
}

struct LimitHeader: View {
    let title: LocalizedStringKey
    let count: Int
    var limit = NameLimit.count

    var dot: Color? = nil

    var body: some View {
        HStack {
            Text(title)
            if let dot {
                Circle().fill(dot).frame(width: 10, height: 10)
                    .accessibilityHidden(true)
            }
            Spacer()
            Text(verbatim: "\(count)/\(limit)")
                .monospacedDigit()
                .foregroundStyle(count >= limit ? WheelPainter.red : Color.secondary)
        }
    }
}

enum NoteLimit {
    static let count = 120
    static let lineLimit = 8

    private static let charsPerLine = 19

    static func lines(_ text: String) -> Int {
        text.components(separatedBy: "\n").reduce(0) { $0 + max(1, Int(ceil(Double($1.count) / Double(charsPerLine)))) }
    }

    static func accept(_ new: String, _ old: String) -> String {
        if new.count > count { return String(new.prefix(count)) }
        if lines(new) > lineLimit { return old }
        return new
    }
}

struct DateTimeRow: View {
    let title: LocalizedStringKey
    @Binding var selection: Date
    let range: PartialRangeFrom<Date>?
    let allDay: Bool

    var body: some View {
        if allDay {
            picker(.date)
        } else {
            ViewThatFits(in: .horizontal) {
                picker([.date, .hourAndMinute])
                VStack(alignment: .trailing, spacing: 8) {
                    picker(.date)
                    timePicker.labelsHidden()
                }
            }
        }
    }

    @ViewBuilder private func picker(_ parts: DatePickerComponents) -> some View {
        if let range {
            DatePicker(selection: $selection, in: range, displayedComponents: parts) { WeekdayLabel(title: title, date: selection) }
        } else {
            DatePicker(selection: $selection, displayedComponents: parts) { WeekdayLabel(title: title, date: selection) }
        }
    }

    @ViewBuilder private var timePicker: some View {
        if let range {
            DatePicker(selection: $selection, in: range, displayedComponents: .hourAndMinute) { Text(title) }
        } else {
            DatePicker(selection: $selection, displayedComponents: .hourAndMinute) { Text(title) }
        }
    }
}

struct WeekdayLabel: View {
    let title: LocalizedStringKey
    let date: Date

    var body: some View {
        HStack {
            Text(title)
            Spacer(minLength: 4)
            Text(verbatim: Self.text(date))
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }

    static func text(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Localizer.locale
        f.calendar = Calendar.spider
        f.setLocalizedDateFormatFromTemplate("EEE")
        let s = f.string(from: date)
        let cjk = ["ja", "ko", "zh"].contains { Localizer.locale.identifier.hasPrefix($0) }
        return cjk ? "(\(s))" : s
    }
}

struct IMETextField: UIViewRepresentable {
    let key: String
    @Binding var text: String
    var accept: (String, String) -> String = { new, _ in new }

    init(_ key: String, text: Binding<String>, accept: @escaping (String, String) -> String = { new, _ in new }) {
        self.key = key
        _text = text
        self.accept = accept
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UITextField {
        let f = UITextField()
        f.placeholder = String(localized: String.LocalizationValue(key), bundle: .localized)
        f.accessibilityIdentifier = key
        f.font = .preferredFont(forTextStyle: .body)
        f.adjustsFontForContentSizeCategory = true
        f.tintColor = UIColor(WheelPainter.red)
        f.returnKeyType = .done
        f.text = text
        f.delegate = context.coordinator
        f.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .editingChanged)
        f.setContentHuggingPriority(.defaultLow, for: .horizontal)
        f.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return f
    }

    func updateUIView(_ f: UITextField, context: Context) {
        context.coordinator.parent = self

        guard f.markedTextRange == nil, f.text != text else { return }
        f.text = text
        context.coordinator.committed = text
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UITextField, context: Context) -> CGSize? {
        CGSize(width: proposal.width ?? uiView.intrinsicContentSize.width, height: uiView.intrinsicContentSize.height)
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: IMETextField

        var committed: String

        init(_ parent: IMETextField) {
            self.parent = parent
            committed = parent.text
        }

        @objc func changed(_ f: UITextField) {
            let new = f.text ?? ""

            guard f.markedTextRange == nil else { parent.text = new; return }
            let kept = parent.accept(new, committed)
            if kept != new { f.text = kept }
            committed = kept
            parent.text = kept
        }

        func textFieldShouldReturn(_ f: UITextField) -> Bool {
            f.resignFirstResponder()
            return true
        }
    }
}

struct IMETextView: UIViewRepresentable {
    @Binding var text: String

    @Binding var editing: Bool
    var minHeight: CGFloat
    var maxHeight: CGFloat
    var accept: (String, String) -> String = { new, _ in new }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UITextView {
        let v = UITextView()
        v.font = .preferredFont(forTextStyle: .body)
        v.adjustsFontForContentSizeCategory = true
        v.backgroundColor = .clear
        v.tintColor = UIColor(WheelPainter.red)
        v.text = text
        v.delegate = context.coordinator
        return v
    }

    func updateUIView(_ v: UITextView, context: Context) {
        context.coordinator.parent = self
        guard v.markedTextRange == nil, v.text != text else { return }
        v.text = text
        context.coordinator.committed = text
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UITextView, context: Context) -> CGSize? {
        let width = proposal.width ?? 300
        let fit = uiView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude)).height
        return CGSize(width: width, height: min(max(fit, minHeight), maxHeight))
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: IMETextView
        var committed: String

        init(_ parent: IMETextView) {
            self.parent = parent
            committed = parent.text
        }

        func textViewDidChange(_ v: UITextView) {
            let new = v.text ?? ""
            guard v.markedTextRange == nil else { parent.text = new; return }
            let kept = parent.accept(new, committed)
            if kept != new { v.text = kept }
            committed = kept
            parent.text = kept
        }

        func textViewDidBeginEditing(_ v: UITextView) { parent.editing = true }
        func textViewDidEndEditing(_ v: UITextView) { parent.editing = false }
    }
}

struct CustomRepeatView: View {
    @Binding var custom: CustomRepeat

    let start: Date

    private var cal: Calendar { Calendar.spider }
    private var symbols: (weekdays: [String], months: [String]) {
        let f = DateFormatter()
        f.locale = Localizer.locale
        return (f.weekdaySymbols, f.shortMonthSymbols)
    }

    var body: some View {
        Form {
            Section {
                Picker("Frequency", selection: $custom.frequency) {

                    Text("Every Day").tag(CustomRepeat.Frequency.daily)
                    Text("Every Week").tag(CustomRepeat.Frequency.weekly)
                    Text("Every Month").tag(CustomRepeat.Frequency.monthly)
                    Text("Every Year").tag(CustomRepeat.Frequency.yearly)
                }
                Stepper(value: $custom.interval.haptic(), in: 1...999) {
                    Text(everyText)
                }
            } footer: {
                Text(verbatim: CustomRepeatView.summary(custom, start: start))
            }
            switch custom.frequency {
            case .daily:
                EmptyView()
            case .weekly:
                Section {
                    ForEach(1...7, id: \.self) { wd in
                        check(symbols.weekdays[wd - 1], on: chosen(custom.weekdays, default: cal.component(.weekday, from: start)).contains(wd)) {
                            custom.weekdays = toggled(custom.weekdays, wd, default: cal.component(.weekday, from: start))
                        }
                    }
                }
            case .monthly:
                Section {
                    Picker("Repeat On", selection: Binding(get: { custom.ordinal != nil }, set: { Haptic.tap(); custom.ordinal = $0 ? 1 : nil })) {
                        Text("Each").tag(false)
                        Text("On the…").tag(true)
                    }
                    .pickerStyle(.segmented)
                    if custom.ordinal == nil {
                        dayGrid
                    } else {
                        ordinalPickers
                    }
                }
            case .yearly:
                Section {
                    monthGrid
                }
                Section {
                    Toggle("Days of Week", isOn: Binding(get: { custom.ordinal != nil }, set: { Haptic.tap(); custom.ordinal = $0 ? 1 : nil }))
                    if custom.ordinal != nil { ordinalPickers }
                }
            }
        }
        .navigationTitle("Custom")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var everyText: String {
        let n = custom.interval
        switch custom.frequency {
        case .daily: return String(localized: "Every \(n) days", bundle: .localized)
        case .weekly: return String(localized: "Every \(n) weeks", bundle: .localized)
        case .monthly: return String(localized: "Every \(n) months", bundle: .localized)
        case .yearly: return String(localized: "Every \(n) years", bundle: .localized)
        }
    }

    private func chosen(_ list: [Int], default value: Int) -> [Int] { list.isEmpty ? [value] : list }

    private func toggled(_ list: [Int], _ v: Int, default value: Int) -> [Int] {
        var set = Set(chosen(list, default: value))
        if set.contains(v) { if set.count > 1 { set.remove(v) } } else { set.insert(v) }
        return set.sorted()
    }

    private func check(_ title: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button { Haptic.tap(); action() } label: {
            HStack {
                Text(verbatim: title).foregroundStyle(.primary)
                Spacer()
                if on { Image(systemName: "checkmark").foregroundStyle(.tint) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func gridCell(_ text: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button { Haptic.tap(); action() } label: {
            Text(verbatim: text)
                .font(.subheadline)
                .frame(maxWidth: .infinity, minHeight: 36)
                .foregroundStyle(on ? Color.white : Color.primary)
                .background(on ? Color.accentColor : Color.clear, in: Circle())
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private var dayGrid: some View {
        let first = cal.component(.day, from: start)
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 6) {
            ForEach(1...31, id: \.self) { d in
                gridCell("\(d)", on: chosen(custom.monthDays, default: first).contains(d)) {
                    custom.monthDays = toggled(custom.monthDays, d, default: first)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var monthGrid: some View {
        let first = cal.component(.month, from: start)
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 4), spacing: 8) {
            ForEach(1...12, id: \.self) { m in
                gridCell(symbols.months[m - 1], on: chosen(custom.months, default: first).contains(m)) {
                    custom.months = toggled(custom.months, m, default: first)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var ordinalPickers: some View {
        Group {
            Picker("Which", selection: Binding(get: { custom.ordinal ?? 1 }, set: { custom.ordinal = $0 })) {
                ForEach(CustomRepeatView.ordinals, id: \.self) { o in Text(CustomRepeatView.ordinalName(o)).tag(o) }
            }
            Picker("Day", selection: $custom.ordinalDay) {
                ForEach(1...7, id: \.self) { wd in Text(verbatim: symbols.weekdays[wd - 1]).tag(wd) }
                Text("Day").tag(8)
                Text("Weekday (day kind)").tag(9)
                Text("Weekend Day").tag(10)
            }
        }
    }

    static let ordinals = [1, 2, 3, 4, 5, -1]

    static func ordinalName(_ o: Int) -> LocalizedStringKey {
        switch o {
        case 1: "First"
        case 2: "Second"
        case 3: "Third"
        case 4: "Fourth"
        case 5: "Fifth"
        default: "Last"
        }
    }

    static func summary(_ c: CustomRepeat, start: Date) -> String {
        let cal = Calendar.spider
        let f = DateFormatter()
        f.locale = Localizer.locale
        let n = c.interval
        func list(_ items: [String]) -> String { ListFormatter.localizedString(byJoining: items) }
        switch c.frequency {
        case .daily:
            return n == 1 ? String(localized: "Event will occur every day.", bundle: .localized)
                : String(localized: "Event will occur every \(n) days.", bundle: .localized)
        case .weekly:
            let days = (c.weekdays.isEmpty ? [cal.component(.weekday, from: start)] : c.weekdays).map { f.weekdaySymbols[$0 - 1] }
            return n == 1 ? String(localized: "Event will occur every week on \(list(days)).", bundle: .localized)
                : String(localized: "Event will occur every \(n) weeks on \(list(days)).", bundle: .localized)
        case .monthly, .yearly:
            let what: String
            if let o = c.ordinal {
                let day = (1...7).contains(c.ordinalDay) ? f.weekdaySymbols[c.ordinalDay - 1]
                    : c.ordinalDay == 9 ? String(localized: "Weekday (day kind)", bundle: .localized)
                    : c.ordinalDay == 10 ? String(localized: "Weekend Day", bundle: .localized) : String(localized: "Day", bundle: .localized)
                what = String(localized: "the \(ordinalText(o)) \(day)", bundle: .localized)
            } else if c.frequency == .monthly {
                what = list((c.monthDays.isEmpty ? [cal.component(.day, from: start)] : c.monthDays).map { String(localized: "day \($0)", bundle: .localized) })
            } else {
                what = String(localized: "day \(cal.component(.day, from: start))", bundle: .localized)
            }
            if c.frequency == .monthly {
                return n == 1 ? String(localized: "Event will occur every month on \(what).", bundle: .localized)
                    : String(localized: "Event will occur every \(n) months on \(what).", bundle: .localized)
            }
            let months = list((c.months.isEmpty ? [cal.component(.month, from: start)] : c.months).map { f.monthSymbols[$0 - 1] })
            return n == 1 ? String(localized: "Event will occur every year in \(months) on \(what).", bundle: .localized)
                : String(localized: "Event will occur every \(n) years in \(months) on \(what).", bundle: .localized)
        }
    }

    static func ordinalText(_ o: Int) -> String {
        switch o {
        case 1: String(localized: "First", bundle: .localized)
        case 2: String(localized: "Second", bundle: .localized)
        case 3: String(localized: "Third", bundle: .localized)
        case 4: String(localized: "Fourth", bundle: .localized)
        case 5: String(localized: "Fifth", bundle: .localized)
        default: String(localized: "Last", bundle: .localized)
        }
    }
}
