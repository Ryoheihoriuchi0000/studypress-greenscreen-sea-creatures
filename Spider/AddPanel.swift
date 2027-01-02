import SwiftUI

struct AddPanel: View {
    @Environment(TagStore.self) private var tagStore
    let scale: Scale
    var onClose: () -> Void

    var onAddTag: (Tag) -> Void
    var onEditTag: (Tag) -> Void

    var onChooseTag: (Tag) -> Void

    var onNewEvent: () -> Void

    var onDrag: (Tag, CGPoint?) -> Void
    var onDrop: (Tag, CGPoint) -> Void

    var columns = 2

    var fastDrag = false

    @State private var lifted: UUID?

    @State private var liftBy: LiftSource?
    private enum LiftSource { case hold, drag }

    private static let scrollStrip: CGFloat = 44

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Add Event")
                .font(.title3.weight(.bold))
                .padding(.horizontal, 20)
            .padding(.top, 16)

            ScrollView {
                Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                    ForEach(rows, id: \.self) { row in
                        GridRow {
                            ForEach(row, id: \.self) { cell in
                                switch cell {
                                case .tag(let tag): chip(tag)
                                case .newEvent: newEventButton
                                }
                            }
                            ForEach(0..<(columns - row.count), id: \.self) { _ in Color.clear.gridCellUnsizedAxes([.horizontal, .vertical]) }
                        }
                    }
                }
                .padding(.leading, 20)
                .padding(.trailing, 20 + (fastDrag ? Self.scrollStrip : 0))
                .padding(.vertical, 20)
            }
            .overlay(alignment: .trailing) { if fastDrag { Self.scrollStripMark } }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color(uiColor: .secondarySystemBackground), in: UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32, style: .continuous))
    }

    private enum Cell: Hashable {
        case tag(Tag)
        case newEvent
    }

    private var durationWidth: CGFloat {
        let font = UIFont.monospacedDigitSystemFont(ofSize: UIFont.preferredFont(forTextStyle: .caption1).pointSize, weight: .regular)
        return tagStore.tags(for: scale).map { ceil(($0.durationText as NSString).size(withAttributes: [.font: font]).width) + 1 }.max() ?? 0
    }

    private var rows: [[Cell]] {
        let cells = tagStore.tags(for: scale).map(Cell.tag) + [.newEvent]
        return stride(from: 0, to: cells.count, by: columns).map { Array(cells[$0..<min($0 + columns, cells.count)]) }
    }

    @ViewBuilder
    private func chip(_ tag: Tag) -> some View {

        let base = TagChip(tag: tag, fill: true, durationWidth: durationWidth)
            .opacity(lifted == tag.id ? 0.35 : 1)
            .onTapGesture { Haptic.tap(); onChooseTag(tag) }
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(named: Text("Add Event")) { onAddTag(tag) }
            .accessibilityAction(named: Text("Edit Tag")) { onEditTag(tag) }
        if fastDrag {

            withHold(base, tag)
                .highPriorityGesture(dragGesture(tag))
        } else {
            withHold(base, tag)
        }
    }

    @ViewBuilder
    private func withHold<V: View>(_ view: V, _ tag: Tag) -> some View {
        if #available(iOS 18, *) {
            view.gesture(holdThenDrag(tag))
        } else {
            view.gesture(holdThenDragCompat(tag))
        }
    }

    private func holdThenDragCompat(_ tag: Tag) -> some Gesture {
        LongPressGesture(minimumDuration: 0.4)
            .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .named("root")))
            .onChanged { v in
                guard case .second(true, let d?) = v else { return }
                if liftBy == .drag { return }
                liftBy = .hold
                if lifted != tag.id {
                    lifted = tag.id
                    Haptic.lift()
                }
                onDrag(tag, d.location)
            }
            .onEnded { v in
                guard liftBy == .hold else { return }
                liftBy = nil
                lifted = nil
                onDrag(tag, nil)
                if case .second(true, let d?) = v { onDrop(tag, d.location) }
            }
    }

    private static var scrollStripMark: some View {
        VStack {
            Image(systemName: "arrow.up.and.down")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.secondary)
        }
        .frame(width: Self.scrollStrip - 8)
        .frame(maxHeight: .infinity)
        .background(Color.primary.opacity(0.05), in: Capsule())
        .padding(.vertical, 16)
        .padding(.trailing, 12)
        .allowsHitTesting(false)
    }

    private var newEventButton: some View {
        Button { Haptic.tap(); onNewEvent() } label: {

            ViewThatFits(in: .horizontal) {
                Label("New Event", systemImage: "plus").fixedSize()
                Text("New Event").fixedSize()
                Image(systemName: "plus").accessibilityLabel(Text("New Event"))
            }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.secondary.opacity(0.6), style: StrokeStyle(lineWidth: 2, dash: [5, 4])))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @available(iOS 18, *)
    private func holdThenDrag(_ tag: Tag) -> TagLiftGesture {
        TagLiftGesture(
            onChanged: { p in
                if liftBy == .drag { return }
                liftBy = .hold
                if lifted != tag.id {
                    lifted = tag.id
                    Haptic.lift()
                }
                onDrag(tag, p)
            },
            onEnded: { p in
                guard liftBy == .hold else { return }
                liftBy = nil
                lifted = nil
                onDrag(tag, nil)
                if let p { onDrop(tag, p) }
            })
    }

    private func dragGesture(_ tag: Tag) -> some Gesture {
        DragGesture(minimumDistance: 6, coordinateSpace: .named("root"))
            .onChanged { value in
                if liftBy == .hold { return }
                liftBy = .drag
                if lifted != tag.id {
                    lifted = tag.id
                    Haptic.lift()
                }
                onDrag(tag, value.location)
            }
            .onEnded { value in
                guard liftBy == .drag else { return }
                liftBy = nil
                lifted = nil
                onDrag(tag, nil)
                onDrop(tag, value.location)
            }
    }
}

@available(iOS 18, *)
struct TagLiftGesture: UIGestureRecognizerRepresentable {
    var onChanged: (CGPoint) -> Void
    var onEnded: (CGPoint?) -> Void

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let g = UILongPressGestureRecognizer()
        g.minimumPressDuration = 0.4
        return g
    }

    func handleUIGestureRecognizerAction(_ g: UILongPressGestureRecognizer, context: Context) {
        let p = context.converter.location(in: .named("root"))
        switch g.state {
        case .began, .changed: onChanged(p)
        case .ended: onEnded(p)
        case .cancelled, .failed: onEnded(nil)
        default: break
        }
    }
}

struct TagChip: View {
    let tag: Tag

    var fill = false

    var durationWidth: CGFloat? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {

            Text(tag.name).font(.subheadline).minimumScaleFactor(fill ? 0.4 : 1)

            if fill { Spacer(minLength: 4) }
            Text(tag.durationText).font(.caption).foregroundStyle(.secondary).monospacedDigit()
                .fixedSize()
                .frame(width: durationWidth, alignment: .trailing)
        }
        .lineLimit(1)
        .padding(.horizontal, fill ? 10 : 12)
        .padding(.vertical, 8)
        .frame(maxWidth: fill ? .infinity : nil, alignment: .leading)
        .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .strokeBorder(Color(hex: tag.colorHex) ?? .accentColor, lineWidth: 2))
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct TagEditor: View {
    @Environment(TagStore.self) private var tagStore
    @Environment(CalendarStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var tag: Tag
    @State private var askDelete = false
    @ObservedObject private var plus = PlusStore.shared
    @State private var showPaywall = false
    @State private var noteEditing = false

    init(tag: Tag) {
        _tag = State(initialValue: tag)
    }

    private var isNew: Bool { !tagStore.tags.contains { $0.id == tag.id } }

    private var groupScales: [Scale] { Scale.allCases }

    private func showValue(_ s: Scale) -> Bool { tag.listed(in: s) }

    private func setShow(_ s: Scale, _ on: Bool) { tag.setListed(s, on) }

    private func showToggle(_ s: Scale) -> some View {
        let title: LocalizedStringKey = switch s {
        case .year: "Show in Year View"
        case .month: "Show in Month View"
        case .week: "Show in Week View"
        case .day: "Show in Day View"
        }

        let last = showValue(s) && groupScales.filter { showValue($0) }.count == 1
        return Toggle(title, isOn: Binding(get: { showValue(s) }, set: { Haptic.tap(); setShow(s, $0) }))
            .disabled(last)
            .accessibilityIdentifier("TagShow.\(s)")
    }

    private func alertPicker(_ title: LocalizedStringKey, index: Int) -> some View {
        let choices = EventAlerts.choices(allDay: tag.allDay)
        let binding = Binding<Int?>(get: {
            let list = tag.alerts ?? []
            return index < list.count ? list[index] : nil
        }, set: { value in
            var list = tag.alerts ?? []
            if let value {
                if index < list.count { list[index] = value } else { list.append(value) }
                Task { _ = await EventAlerts.requestAuthorization() }
            } else if index < list.count {
                list.remove(at: index)
            }
            tag.alerts = list.isEmpty ? nil : list
        })
        return Picker(title, selection: binding) {
            Text("None").tag(Int?.none)
            ForEach(choices, id: \.self) { m in
                Text(verbatim: EventAlerts.label(m, allDay: tag.allDay)).tag(Int?.some(m))
            }
        }
    }

    var body: some View {
        NavigationStack {
            Form {

                Section {
                    TagChip(tag: tag, fill: true)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                        .accessibilityElement(children: .combine)
                } header: {
                    Text("Shown in Add Event")
                }
                Section {

                    IMETextField("Name", text: $tag.name) { NameLimit.accept($0, old: $1) }

                    ColorGrid(selection: $tag.colorHex)
                } header: {
                    LimitHeader(title: "Name", count: NameLimit.units(tag.name))
                }
                Section {
                    Toggle("All-day", isOn: Binding(get: { tag.allDay }, set: { on in
                        Haptic.tap()
                        tag.allDay = on

                        tag.alerts = nil

                        tag.minutes = on ? max(1440, (tag.minutes / 1440) * 1440) : (tag.minutes >= 1440 ? 60 : tag.minutes)
                    }))
                    if tag.allDay {
                        Stepper(value: Binding(get: { max(1, tag.minutes / 1440) }, set: { Haptic.tap(); tag.minutes = $0 * 1440 }), in: 1...365) {
                            LabeledContent("Duration", value: tag.durationText)
                        }
                    } else {
                        LabeledContent("Duration") {
                            HStack(spacing: 0) {
                                Picker("Hours", selection: Binding(get: { tag.minutes / 60 }, set: { tag.minutes = $0 * 60 + tag.minutes % 60 })) {
                                    ForEach(0..<24, id: \.self) { Text("\($0)h").tag($0) }
                                }
                                Picker("Minutes", selection: Binding(get: { tag.minutes % 60 }, set: { tag.minutes = (tag.minutes / 60) * 60 + $0 })) {
                                    ForEach(Array(stride(from: 0, to: 60, by: 5)), id: \.self) { Text("\($0)m").tag($0) }
                                }
                            }
                            .pickerStyle(.menu)
                            .labelsHidden()
                        }
                    }
                }

                Section {
                    ForEach(groupScales) { showToggle($0) }
                } footer: {
                    Text("The event appears only in the views that are on.")
                }
                Section {
                    alertPicker("Alert", index: 0)
                    if !(tag.alerts ?? []).isEmpty {
                        alertPicker("Second Alert", index: 1)
                    }
                    Toggle("Countdown", isOn: Binding(get: { tag.countdown == true }, set: { on in
                        Haptic.tap()
                        if on, !plus.isFull { showPaywall = true; return }
                        tag.countdown = on ? true : nil
                    }))
                    .accessibilityIdentifier("TagCountdown")
                }
                Section("URL") {
                    TextField("URL", text: Binding(get: { tag.url ?? "" }, set: { tag.url = $0.isEmpty ? nil : $0 }))
                        .keyboardType(.URL)
                        .textContentType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                Section {
                    ZStack(alignment: .topLeading) {
                        if (tag.note ?? "").isEmpty && !noteEditing {
                            Text("Notes")
                                .foregroundStyle(.tertiary)
                                .padding(.top, 8).padding(.leading, 5)
                                .allowsHitTesting(false)
                        }
                        IMETextView(text: Binding(get: { tag.note ?? "" }, set: { tag.note = $0.isEmpty ? nil : $0 }),
                                    editing: $noteEditing, minHeight: 88, maxHeight: 160, accept: NoteLimit.accept)
                    }
                } header: {
                    LimitHeader(title: "Notes", count: (tag.note ?? "").count, limit: NoteLimit.count)
                }
                if !isNew {
                    Section {
                        Button(role: .destructive) { Haptic.tap(); askDelete = true } label: {
                            Text("Delete Tag").frame(maxWidth: .infinity)
                        }
                    }
                }
            }
            .navigationTitle(isNew ? "New Tag" : "Edit Tag")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showPaywall) { PaywallView().debugScreenFrame() }
            .toolbar {

                ToolbarItem(placement: .principal) {
                    HStack(spacing: 6) {
                        Image(systemName: "tag").foregroundStyle(Color(hex: tag.colorHex) ?? .accentColor).accessibilityHidden(true)
                        Text(isNew ? "New Tag" : "Edit Tag")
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

                        tag.repeatRule = .none
                        tag.custom = nil
                        tag.repeatEnd = nil
                        tag.repeatCount = nil
                        tag.name = tag.name.trimmingCharacters(in: .whitespacesAndNewlines)

                        for s in groupScales { setShow(s, showValue(s)) }
                        let old = tagStore.tags.first { $0.id == tag.id }
                        tagStore.upsert(tag)

                        if let old { store.followTag(from: old, to: tag) }
                        dismiss()
                    }
                    .disabled(tag.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }

        .overlay {
            if askDelete {
                TagDeleteDialog(tag: tagStore.tags.first { $0.id == tag.id } ?? tag, counts: store.taggedCounts(tag.id)) { deleteTag, future, past in
                    askDelete = false
                    store.deleteTagged(tag.id, future: future, past: past)
                    if deleteTag {
                        tagStore.delete(tag)
                        store.detachTag(tag.id)
                        dismiss()
                    }
                } cancel: {
                    askDelete = false
                }
            }
        }
    }
}

struct TagDeleteDialog: View {
    let tag: Tag
    let counts: (future: Int, past: Int)

    let note: String?
    let delete: (_ tag: Bool, _ future: Bool, _ past: Bool) -> Void
    let cancel: () -> Void
    @State private var deleteTag = true
    @State private var future = false
    @State private var past = false

    init(tag: Tag, counts: (future: Int, past: Int), note: String? = nil,
         delete: @escaping (_ tag: Bool, _ future: Bool, _ past: Bool) -> Void,
         cancel: @escaping () -> Void) {
        self.tag = tag
        self.counts = counts
        self.note = note
        self.delete = delete
        self.cancel = cancel
    }

    private var anyOn: Bool { deleteTag || future || past }

    private var warning: String {
        let names = Scale.allCases.filter { tag.listed(in: $0) }
            .map { Bundle.localized.localizedString(forKey: $0.viewName.key, value: nil, table: nil) }
        let separator = ["ja", "zh-Hans", "zh-Hant"].contains(Localizer.code()) ? "・" : ", "
        let format = Bundle.localized.localizedString(forKey: "It will also be deleted from %@, where it is currently registered. Are you sure?", value: nil, table: nil)
        return String(format: format, names.joined(separator: separator))
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
                .onTapGesture(perform: cancel)
            VStack(spacing: 18) {
                Group {

                    if tag.name.isEmpty { Text("Delete Tag") } else { Text(verbatim: Phrase.keep(String(localized: "Delete “\(tag.name)”", bundle: .localized))) }
                }
                .font(.headline)
                .multilineTextAlignment(.center)
                .padding(.top, 6)
                VStack(spacing: 0) {
                    row("Tag", count: nil, isOn: $deleteTag, id: "TagDelete.tag")
                    Divider().padding(.leading, 50)
                    row("Upcoming Events", count: counts.future, isOn: $future, id: "TagDelete.future")
                    Divider().padding(.leading, 50)
                    row("Past Events", count: counts.past, isOn: $past, id: "TagDelete.past")
                }
                .background(Color(uiColor: .tertiarySystemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                if deleteTag {
                    Text(verbatim: Phrase.keep(warning))
                        .font(.subheadline.weight(.semibold)).foregroundStyle(WheelPainter.red)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 4)
                        .accessibilityIdentifier("TagDelete.warning")
                }

                if let note {

                    Text(verbatim: Phrase.keep(note))
                        .font(.subheadline).foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 4)
                        .accessibilityIdentifier("TagDelete.note")
                }
                HStack(spacing: 10) {
                    Button(action: cancel) {
                        Text("Cancel").font(.body.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(Color(uiColor: .systemFill), in: Capsule())
                            .contentShape(Capsule())
                    }
                    .foregroundStyle(.primary)
                    .accessibilityIdentifier("TagDelete.cancel")
                    Button { delete(deleteTag, future, past) } label: {
                        Text("Delete").font(.body.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(WheelPainter.red, in: Capsule())
                            .contentShape(Capsule())
                    }
                    .foregroundStyle(.white)
                    .disabled(!anyOn)
                    .opacity(anyOn ? 1 : 0.4)
                    .accessibilityIdentifier("TagDelete.delete")
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .frame(maxWidth: 320)
            .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 34, style: .continuous))
            .shadow(color: .black.opacity(0.25), radius: 24, y: 8)
            .padding(.horizontal, 24)
        }
    }

    private func row(_ title: LocalizedStringKey, count: Int?, isOn: Binding<Bool>, id: String) -> some View {
        Button { isOn.wrappedValue.toggle() } label: {
            HStack(spacing: 14) {
                Image(systemName: isOn.wrappedValue ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(isOn.wrappedValue ? WheelPainter.red : Color(uiColor: .tertiaryLabel))
                    .frame(width: 24)

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        Text(title).foregroundStyle(.primary).fixedSize()
                        Spacer(minLength: 0)
                        if let count { Text("\(count) events").foregroundStyle(.secondary).fixedSize() }
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).foregroundStyle(.primary)
                        if let count { Text("\(count) events").foregroundStyle(.secondary) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
        .accessibilityAddTraits(isOn.wrappedValue ? .isSelected : [])
    }
}

struct ColorGrid: View {
    @Binding var selection: String

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
            ForEach(Palette.hexes, id: \.self) { hex in
                Circle()
                    .fill(Color(hex: hex)!)
                    .frame(width: 30, height: 30)
                    .overlay {
                        if hex == selection {
                            Image(systemName: "checkmark").font(.caption.weight(.bold)).foregroundStyle(.white)
                        }
                    }
                    .onTapGesture { selection = hex }
                    .accessibilityLabel(Text("Color"))
                    .accessibilityAddTraits(hex == selection ? .isSelected : [])
            }
        }
        .padding(.vertical, 4)
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 8
    var centered = true

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let lines = arrange(width: width, subviews: subviews)
        let height = lines.reduce(0) { $0 + $1.height } + CGFloat(max(lines.count - 1, 0)) * lineSpacing
        let maxWidth = lines.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? maxWidth, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for line in arrange(width: bounds.width, subviews: subviews) {
            var x = bounds.minX + (centered ? (bounds.width - line.width) / 2 : 0)
            for i in line.items {
                let size = subviews[i].sizeThatFits(.unspecified)
                subviews[i].place(at: CGPoint(x: x, y: y + (line.height - size.height) / 2), proposal: .unspecified)
                x += size.width + spacing
            }
            y += line.height + lineSpacing
        }
    }

    private struct Line { var items: [Int] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    private func arrange(width: CGFloat, subviews: Subviews) -> [Line] {
        var lines: [Line] = []
        var current = Line()
        for (i, view) in subviews.enumerated() {
            let size = view.sizeThatFits(.unspecified)
            let added = current.items.isEmpty ? size.width : current.width + spacing + size.width
            if added > width && !current.items.isEmpty {
                lines.append(current)
                current = Line()
            }
            current.width = current.items.isEmpty ? size.width : current.width + spacing + size.width
            current.height = max(current.height, size.height)
            current.items.append(i)
        }
        if !current.items.isEmpty { lines.append(current) }
        return lines
    }
}
