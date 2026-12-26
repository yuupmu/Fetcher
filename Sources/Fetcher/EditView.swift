import SwiftUI
import AppKit

/// 태그·BPM·키 편집 창의 상태. 저장하기 전에는 아무것도 바꾸지 않습니다.
final class EditModel: NSObject, ObservableObject, NSPopoverDelegate {
    static let notes = ["C", "C#", "Db", "D", "D#", "Eb", "E", "F", "F#", "Gb", "G", "G#", "Ab", "A", "A#", "Bb", "B"], mixed = "*"
    let m: AppModel, samples: [Sample]; var close: () -> Void = {}
    /// on: 고른 샘플 모두에 있는 태그, some: 일부에만 있는 태그
    @Published private(set) var on: Set<String>
    @Published private(set) var some: Set<String>
    @Published var bpm: String { didSet { bpmMixed = false } }
    @Published private(set) var bpmMixed: Bool
    @Published var note: String { didSet { if note.isEmpty { mode = 0 } } }
    @Published var mode: Int
    @Published var find = ""
    @Published var under = ""
    private let on0: Set<String>, some0: Set<String>, note0: String, mode0: Int, bpm0: String, mixed0: Bool

    init(_ m: AppModel, _ s: [Sample]) {
        self.m = m; samples = s
        var n = [String: Int](); for x in s { for t in x.info.tags { n[t, default: 0] += 1 } }
        on0 = Set(n.filter { $0.value == s.count }.keys); some0 = Set(n.filter { $0.value < s.count }.keys); on = on0; some = some0
        let b = Set(s.map(\.info.bpm)), k = Set(s.map(\.info.key))
        mixed0 = b.count > 1; bpmMixed = mixed0; bpm0 = b.count == 1 ? b.first!.map(String.init) ?? "" : ""; bpm = bpm0
        if k.count > 1 { note0 = Self.mixed; mode0 = 0 } else {
            note0 = k.first!.map { String($0.prefix { $0 != " " && $0 != "m" }) } ?? ""
            mode0 = s[0].info.minor.map { $0 ? 2 : 1 } ?? 0
        }
        note = note0; mode = mode0
    }
    var title: String { samples.count == 1 ? samples[0].name : AppModel.samples(samples.count) }
    var bpmOK: Bool { let t = bpm.trimmingCharacters(in: .whitespaces); return t.isEmpty || Int(t).map { (20...999).contains($0) } ?? false }
    var edited: Bool { samples.contains { $0.edit != nil } }
    /// 입력한 글자가 기존 태그가 아니면 새 태그 이름
    var fresh: String? { let t = find.trimmingCharacters(in: .whitespaces); return t.isEmpty || Tagger.canonical(t) != nil || Words.norm(t).isEmpty ? nil : String(t.prefix(40)) }

    /// 켜면 상위 태그도 함께 켜지고, 끄면 하위 태그도 함께 꺼집니다
    func toggle(_ t: String) {
        if on.contains(t) { let d = Set(Tagger.descendants(t) + [t]); on.subtract(d); some.subtract(d) }
        else { let u = Set(Tagger.ancestors(t) + [t]); on.formUnion(u); some.subtract(u) }
    }
    func drop(_ t: String) { let d = Set(Tagger.descendants(t) + [t]); on.subtract(d); some.subtract(d) }
    func addTyped() {
        let t = find.trimmingCharacters(in: .whitespaces); guard !t.isEmpty else { return }
        if let f = fresh { Tagger.custom[f] = under; if !on.contains(f) { toggle(f) } } else if let c = Tagger.canonical(t), !on.contains(c) { toggle(c) }
        find = ""; under = ""
    }
    func save() {
        guard bpmOK else { return }
        if !find.trimmingCharacters(in: .whitespaces).isEmpty { addTyped() }
        var c = AppModel.Change(); c.add = on.subtracting(on0); c.remove = on0.union(some0).subtracting(on).subtracting(some)
        let b = bpm.trimmingCharacters(in: .whitespaces)
        if !bpmMixed, mixed0 || b != bpm0 { c.setBPM = true; c.bpm = Int(b) }
        if note != Self.mixed, note != note0 || mode != mode0 { c.setKey = true; c.key = note.isEmpty ? nil : note + ["", " maj", "m"][mode] }
        m.edit(samples, c); close()
    }
    func reset() { m.resetEdits(samples); close() }
    /// 저장하지 않고 닫으면 새로 만들던 태그도 버립니다
    func popoverDidClose(_ n: Notification) { m.restoreCustomTags() }
}

enum Editor {
    private(set) static var popover: NSPopover?
    private(set) static var model: EditModel?
    static func open(_ m: AppModel, _ s: [Sample], in v: NSView, _ r: NSRect) {
        guard !s.isEmpty else { return }; popover?.close()
        let e = EditModel(m, s), p = NSPopover(); p.behavior = .semitransient; p.animates = !Player.silent; p.appearance = NSAppearance(named: .darkAqua); p.delegate = e
        p.contentViewController = NSHostingController(rootView: EditView(e: e)); e.close = { [weak p] in p?.close() }
        popover = p; model = e; p.show(relativeTo: r, of: v, preferredEdge: .maxY)
    }
}

/// 상위 › 하위 태그를 가지 모양으로 보여 줍니다
struct TagTree<Leaf: View>: View {
    let roots: [String], shown: (String) -> Bool
    @ViewBuilder let chip: (String, Bool) -> Leaf
    var body: some View { VStack(alignment: .leading, spacing: 14) { ForEach(roots.filter(visible), id: \.self) { node($0, true) } } }
    private func visible(_ t: String) -> Bool { shown(t) || Tagger.children(t).contains(where: visible) }
    private func node(_ t: String, _ top: Bool) -> AnyView {
        let kids = Tagger.children(t).filter(visible), branches = kids.filter { Tagger.children($0).contains(where: visible) }, leaves = kids.filter { !branches.contains($0) }
        return AnyView(VStack(alignment: .leading, spacing: 6) {
            chip(t, top)
            if !kids.isEmpty {
                VStack(alignment: .leading, spacing: 8) { if !leaves.isEmpty { Flow { ForEach(leaves, id: \.self) { chip($0, false) } } }; ForEach(branches, id: \.self) { node($0, false) } }
                    .padding(.leading, 14).overlay(alignment: .leading) { Rectangle().fill(Color(C.line)).frame(width: 1).padding(.leading, 5) }
            }
        })
    }
}

struct EditView: View {
    @ObservedObject var e: EditModel
    var body: some View {
        let tags = Tagger.complete(e.on.union(e.some)).filter { e.on.contains($0) || e.some.contains($0) }
        VStack(alignment: .leading, spacing: 14) {
            Text(e.title).font(.system(size: 14, weight: .semibold)).lineLimit(1).truncationMode(.middle)
            HStack(spacing: 8) {
                caption("BPM")
                TextField("", text: $e.bpm, prompt: Text(L(e.bpmMixed ? "Mixed" : "None")).foregroundStyle(Color(C.dim))).textFieldStyle(.roundedBorder).frame(width: 84).onSubmit { e.save() }
                clear(!e.bpm.isEmpty || e.bpmMixed) { e.bpm = "" }
                Spacer()
                caption(L("Key"))
                Picker("", selection: $e.note) {
                    if e.note == EditModel.mixed { Text(L("Mixed")).tag(EditModel.mixed) }
                    Text(L("None")).tag(""); ForEach(EditModel.notes, id: \.self) { Text($0).tag($0) }
                }.labelsHidden().frame(width: 92)
                Picker("", selection: $e.mode) { Text("—").tag(0); Text(L("Major")).tag(1); Text(L("Minor")).tag(2) }.labelsHidden().frame(width: 100).disabled(e.note.isEmpty || e.note == EditModel.mixed)
            }
            if !e.bpmOK { Text(L("BPM must be a whole number from 20 to 999")).font(.system(size: 12)).foregroundStyle(Color(C.heart)) }
            VStack(alignment: .leading, spacing: 8) {
                caption(L("Tags"))
                if !tags.isEmpty { Flow { ForEach(tags, id: \.self) { t in Button { e.drop(t) } label: { HStack(spacing: 5) { Text(Words.label(t)).opacity(e.on.contains(t) ? 1 : 0.55); Image(systemName: "xmark").font(.system(size: 9, weight: .bold)).opacity(0.7) } }.buttonStyle(Chip(on: e.on.contains(t))) } } }
                TextField("", text: $e.find, prompt: Text(L("Find a tag or create a new one")).foregroundStyle(Color(C.dim))).textFieldStyle(.plain).font(.system(size: 13)).padding(.horizontal, 12).frame(height: 32).background(Color(C.panel), in: Capsule())
                    .onSubmit { if e.find.isEmpty { e.save() } else { e.addTyped() } }
                if let f = e.fresh {
                    HStack(spacing: 8) {
                        Text(L("New tag “%@” under", f)).font(.system(size: 12.5)).lineLimit(1)
                        Picker("", selection: $e.under) { Text(L("Top level")).tag(""); ForEach(Self.outline, id: \.0) { Text(String(repeating: "    ", count: $0.1) + Words.label($0.0)).tag($0.0) } }.labelsHidden().frame(width: 150)
                        Button(L("Add")) { e.addTyped() }.buttonStyle(Chip(on: true))
                    }
                }
            }
            ScrollView {
                TagTree(roots: Tagger.children(nil), shown: { e.fresh != nil || Tagger.suggests($0, e.find) }) { t, top in
                    Button { e.toggle(t) } label: { Text(Words.label(t)).fontWeight(top ? .bold : .medium) }.buttonStyle(Chip(on: e.on.contains(t)))
                }.frame(maxWidth: .infinity, alignment: .leading)
            }.frame(height: 236)
            HStack(spacing: 8) {
                if e.edited { Button(L("Reset to automatic values")) { e.reset() }.buttonStyle(.plain).font(.system(size: 12.5)).foregroundStyle(Color(C.sub)) }
                Spacer()
                Button(L("Cancel")) { e.close() }.buttonStyle(Chip(on: false)).keyboardShortcut(.cancelAction)
                Button(L("Save")) { e.save() }.buttonStyle(Chip(on: true)).keyboardShortcut("s").disabled(!e.bpmOK)
            }
            Text(L("Saved in the app only. Your files stay unchanged.")).font(.system(size: 11.5)).foregroundStyle(Color(C.dim))
        }.padding(18).frame(width: 460).background(Color(C.bg)).foregroundStyle(Color(C.text)).preferredColorScheme(.dark)
    }
    private static var outline: [(String, Int)] { func walk(_ t: String, _ d: Int) -> [(String, Int)] { [(t, d)] + Tagger.children(t).flatMap { walk($0, d + 1) } }; return Tagger.children(nil).flatMap { walk($0, 0) } }
    private func caption(_ t: String) -> some View { Text(t).font(.system(size: 12, weight: .semibold)).foregroundStyle(Color(C.sub)) }
    private func clear(_ on: Bool, _ f: @escaping () -> Void) -> some View { Button(action: f) { Image(systemName: "xmark.circle.fill").foregroundStyle(Color(C.sub)) }.buttonStyle(.plain).opacity(on ? 1 : 0).disabled(!on).help(L("Clear")).accessibilityLabel(L("Clear")) }
}

struct SettingsView: View {
    @ObservedObject var m: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack { Text(L("Language")).font(.system(size: 13, weight: .medium)); Spacer()
                Picker("", selection: Binding(get: { m.lang }, set: { m.setLang($0) })) { ForEach(Lang.allCases) { Text($0.title).tag($0) } }.labelsHidden().frame(width: 170) }
            Text(L("Sample and pack names are never translated.") + "\n" + L("Menus added by macOS, such as in text fields and the folder picker, change after you reopen the app.")).font(.system(size: 11.5)).foregroundStyle(Color(C.dim)).fixedSize(horizontal: false, vertical: true)
        }.padding(22).frame(width: 400).background(Color(C.bg)).foregroundStyle(Color(C.text)).preferredColorScheme(.dark)
    }
}
