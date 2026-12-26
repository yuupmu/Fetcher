import SwiftUI
import AppKit

struct RootView: View {
    @ObservedObject var m: AppModel
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Sidebar(m: m).frame(width: 224)
                VStack(spacing: 0) {
                    if m.place == .packs && m.packID == nil { PacksView(m: m) } else {
                        Header(m: m); ListHeader(m: m)
                        ZStack {
                            SampleTable(model: m, version: m.version)
                            if m.results.isEmpty { Empty(m: m) }
                        }
                    }
                }.background(Color(C.bg))
            }
            PlayerBar(m: m, p: m.player)
        }
        .background(Color(C.side)).foregroundStyle(Color(C.text)).preferredColorScheme(.dark).ignoresSafeArea(edges: .top)
        .overlay(alignment: .bottom) {
            if let t = m.toast { Text(t).font(.system(size: 13, weight: .medium)).lineLimit(1).truncationMode(.middle).padding(.horizontal, 16).padding(.vertical, 10).background(Color(C.sel), in: Capsule()).overlay(Capsule().stroke(Color(C.line))).padding(.bottom, 96).frame(maxWidth: 640).transition(.opacity) }
        }.animation(.easeOut(duration: 0.18), value: m.toast)
    }
}

/// 새 컬렉션 이름. 비워 둔 채 바깥을 누르면 사라집니다.
struct NameField: View {
    @Binding var name: String; let done: () -> Void, cancel: () -> Void
    @FocusState private var focus: Bool
    @State private var box = CGRect.zero; @State private var monitor: Any?
    var body: some View {
        TextField(L("Collection name"), text: $name).textFieldStyle(.plain).font(.system(size: 13)).padding(8).background(Color(C.panel), in: RoundedRectangle(cornerRadius: 6)).padding(.horizontal, 14)
            .focused($focus).onSubmit(done).onExitCommand(perform: cancel)
            .background(GeometryReader { g in Color.clear.onAppear { box = g.frame(in: .global) }.onChange(of: g.frame(in: .global)) { _, f in box = f } })
            .onAppear {
                focus = true
                monitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { e in
                    let h = e.window?.contentView?.bounds.height ?? 0
                    if !box.contains(CGPoint(x: e.locationInWindow.x, y: h - e.locationInWindow.y)), name.trimmingCharacters(in: .whitespaces).isEmpty { DispatchQueue.main.async(execute: cancel) }
                    return e
                }
            }.onDisappear { if let x = monitor { NSEvent.removeMonitor(x) } }
    }
}

struct Empty: View {
    @ObservedObject var m: AppModel
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: m.place == .likes ? "heart" : "magnifyingglass").font(.system(size: 28)).foregroundStyle(Color(C.dim))
            Text(L(m.place == .likes && !m.filtered && m.query.isEmpty ? "No liked samples yet" : !m.all.isEmpty ? "No samples match" : m.ready ? "Add a folder of samples to get started" : "Loading samples…")).font(.system(size: 15, weight: .medium))
            if m.all.isEmpty, m.ready { Button(L("Add sample folder")) { m.pickFolder() }.buttonStyle(Chip(on: true)) }
            else if m.filtered || !m.query.isEmpty { Button(L("Clear search and filters")) { m.batch { m.query = ""; m.clearFilters() } }.buttonStyle(.link) }
        }
    }
}

// MARK: 사이드바
struct Sidebar: View {
    @ObservedObject var m: AppModel
    @State private var naming = false; @State private var name = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Fetcher").font(.system(size: 20, weight: .heavy)).padding(.leading, 20).padding(.top, 44).padding(.bottom, 14)
            row(L("Sounds"), "magnifyingglass", .all); row(L("Packs"), "square.stack.fill", .packs); row(L("Likes"), "heart.fill", .likes); row(L("Recently added"), "clock.fill", .recent)
            head(L("SOURCES")) { Button { m.pickFolder() } label: { Image(systemName: "plus") }.help(L("Add sample folder")).accessibilityLabel(L("Add sample folder")) }
            ForEach(m.sources) { s in
                row(s.name, s.icon, .source(s.id), count: m.counts[s.id] ?? 0, live: s.kind == .splice)
                    .contextMenu { Button(L("Show in Finder")) { NSWorkspace.shared.open(URL(fileURLWithPath: s.path)) }; if s.kind != .splice { Button(L("Remove from list (files stay)")) { m.hideSource(s) } } }
            }
            if !m.user.hidden.isEmpty { Button(L("Show hidden sources")) { m.restoreSources() }.buttonStyle(.plain).font(.system(size: 11.5)).foregroundStyle(Color(C.dim)).padding(.leading, 20).padding(.top, 4) }
            head(L("COLLECTIONS")) { Button { naming = true } label: { Image(systemName: "plus") }.help(L("New collection")).accessibilityLabel(L("New collection")) }
            if naming { NameField(name: $name, done: { let t = name.trimmingCharacters(in: .whitespaces); if !t.isEmpty { m.newCollection(t) }; name = ""; naming = false }, cancel: { name = ""; naming = false }) }
            ScrollView { VStack(spacing: 2) {
                ForEach(m.user.collections) { c in row(c.name, "music.note.list", .collection(c.id), count: c.paths.count).contextMenu { Button(L("Delete collection (samples stay)")) { m.deleteCollection(c.id) } } }
            } }
            if let p = m.progress {
                VStack(alignment: .leading, spacing: 6) { Text(L("Analyzing waveforms %@ / %@", p.0.formatted(), p.1.formatted())).font(.system(size: 11)).foregroundStyle(Color(C.sub)); ProgressView(value: Double(p.0), total: Double(p.1)).tint(Color(C.blue)) }.padding(16)
            }
            Button { m.openSettings?() } label: { HStack(spacing: 10) { Image(systemName: "gearshape.fill").font(.system(size: 12)).frame(width: 18); Text(L("Settings")).font(.system(size: 13)); Spacer() }.foregroundStyle(Color(C.sub)).padding(.horizontal, 10).frame(height: 32).contentShape(Rectangle()) }
                .buttonStyle(.plain).padding(.horizontal, 10).padding(.bottom, 8)
        }.frame(maxHeight: .infinity, alignment: .top).background(Color(C.side))
    }
    private func head<V: View>(_ t: String, @ViewBuilder _ v: () -> V) -> some View {
        HStack { Text(t).font(.system(size: 11, weight: .semibold)).foregroundStyle(Color(C.dim)); Spacer(); v().buttonStyle(.plain).foregroundStyle(Color(C.sub)) }.padding(.horizontal, 20).padding(.top, 20).padding(.bottom, 4)
    }
    private func row(_ t: String, _ icon: String, _ p: Place, count: Int? = nil, live: Bool = false) -> some View {
        let on = m.place == p
        return Button { m.place = p; if p != .packs { m.focusList?() } else { m.packID = nil } } label: {
            HStack(spacing: 10) {
                Image(systemName: icon).font(.system(size: 12)).frame(width: 18).foregroundStyle(Color(on ? C.text : C.sub))
                Text(t).font(.system(size: 13, weight: on ? .semibold : .regular)).lineLimit(1).foregroundStyle(Color(on ? C.text : C.sub))
                if live { Circle().fill(Color(C.green)).frame(width: 6, height: 6).help(L("New downloads appear here automatically")) }
                Spacer(minLength: 4)
                if let count { Text(count.formatted()).font(.system(size: 11.5).monospacedDigit()).foregroundStyle(Color(C.dim)) }
            }.padding(.horizontal, 10).frame(height: 32).background(on ? Color(C.sel) : .clear, in: RoundedRectangle(cornerRadius: 6)).contentShape(Rectangle())
        }.buttonStyle(.plain).padding(.horizontal, 10)
    }
}

// MARK: 검색과 필터
struct Header: View {
    @ObservedObject var m: AppModel
    @FocusState private var focus: Bool
    var pack: Pack? { m.packID.flatMap { id in m.packs.first { $0.id == id } } }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(Color(C.sub))
                TextField("", text: $m.query, prompt: Text(L("Search samples, packs, folders (e.g. 174 bass, snare, F#m)")).foregroundStyle(Color(C.dim))).textFieldStyle(.plain).font(.system(size: 15)).focused($focus).onSubmit { m.focusList?() }
                if !m.query.isEmpty { Button { m.query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Color(C.sub)) }.buttonStyle(.plain).accessibilityLabel(L("Clear search")) }
            }.padding(.horizontal, 16).frame(height: 44).background(Color(C.panel), in: Capsule()).overlay(Capsule().strokeBorder(Color(focus ? C.blue : C.line)))
            if let p = pack {
                HStack(spacing: 14) {
                    Art(pack: p, size: 64)
                    VStack(alignment: .leading, spacing: 4) { Text(p.name).font(.system(size: 20, weight: .bold)).lineLimit(1); Text([p.vendor, p.source.name, AppModel.samples(p.count)].compactMap { $0 }.joined(separator: " · ")).font(.system(size: 12.5)).foregroundStyle(Color(C.sub)) }
                    Spacer()
                    Button(L("Close pack")) { m.packID = nil }.buttonStyle(Chip(on: false))
                }
            }
            HStack(spacing: 8) {
                TagMenu(m: m, title: L("Instruments"), genre: false); TagMenu(m: m, title: L("Genres"), genre: true); KeyMenu(m: m); BPMMenu(m: m)
                HStack(spacing: 0) { ForEach(Kind.allCases, id: \.self) { k in
                    Button { m.kind = k } label: { Text(L(k.rawValue)).font(.system(size: 12.5, weight: .medium)).foregroundStyle(Color(m.kind == k ? C.text : C.sub)).padding(.horizontal, 12).frame(height: 30).background(m.kind == k ? Color(C.sel) : .clear, in: Capsule()).contentShape(Rectangle()) }.buttonStyle(.plain)
                } }.background(Color(C.panel), in: Capsule())
                if m.filtered { Button(L("Clear all")) { m.clearFilters() }.buttonStyle(.plain).font(.system(size: 12.5)).foregroundStyle(Color(C.sub)).padding(.leading, 4) }
                Spacer()
            }
            ScrollView(.horizontal, showsIndicators: false) { HStack(spacing: 6) {
                ForEach(m.tags.sorted(), id: \.self) { t in Button { m.toggleTag(t) } label: { HStack(spacing: 5) { Text(Words.label(t)); Image(systemName: "xmark").font(.system(size: 9, weight: .bold)) } }.buttonStyle(Chip(on: true)) }
                ForEach(m.tagCounts, id: \.0) { t, n in Button { m.toggleTag(t) } label: { HStack(spacing: 5) { Text(Words.label(t)); Text(n.formatted()).foregroundStyle(Color(C.dim)) } }.buttonStyle(Chip(on: false)) }
            } }.frame(height: 30)
            HStack {
                Text(m.results.count == 1 ? L("1 result") : L("%@ results", m.results.count.formatted())).font(.system(size: 13, weight: .semibold))
                Spacer()
                if m.sort == .random { Button { m.sort = .random } label: { Image(systemName: "shuffle") }.buttonStyle(.plain).foregroundStyle(Color(C.sub)).help(L("Shuffle again")).accessibilityLabel(L("Shuffle again")) }
                Menu { ForEach(Sort.allCases, id: \.self) { s in Button { m.sort = s } label: { if m.sort == s { Label(L(s.rawValue), systemImage: "checkmark") } else { Text(L(s.rawValue)) } } } } label: { Text(L("Sort by: %@", L(m.sort.rawValue))).font(.system(size: 12.5)) }.menuStyle(.borderlessButton).fixedSize().foregroundStyle(Color(C.sub))
            }
        }.padding(.horizontal, 16).padding(.top, 20).padding(.bottom, 8)
            .onAppear { m.focusSearch = { focus = true } }
    }
}
struct Chip: ButtonStyle {
    let on: Bool
    func makeBody(configuration c: Configuration) -> some View { c.label.font(.system(size: 12.5, weight: .medium)).lineLimit(1).fixedSize().foregroundStyle(Color(on ? .white : C.text)).padding(.horizontal, 12).frame(height: 30).background(Color(on ? C.blue : C.panel).opacity(c.isPressed ? 0.7 : 1), in: Capsule()).contentShape(Capsule()) }
}
struct Drop<V: View>: View {
    let title: String, on: Bool; @ViewBuilder let content: () -> V
    @State private var open = false
    var body: some View {
        Button { open.toggle() } label: { HStack(spacing: 6) { Text(title); Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold)) } }.buttonStyle(Chip(on: on))
            .popover(isPresented: $open, arrowEdge: .bottom) { content().padding(16).background(Color(C.bg)).preferredColorScheme(.dark) }
    }
}
struct TagMenu: View {
    @ObservedObject var m: AppModel; let title: String, genre: Bool
    var body: some View {
        let mine = m.tags.filter { Tagger.isGenre($0) == genre }, roots = Tagger.children(nil).filter { Tagger.isGenre($0) == genre }
        let shown = { (t: String) in m.total(t) > 0 }
        Drop(title: mine.isEmpty ? title : "\(title) \(mine.count)", on: !mine.isEmpty) {
            ScrollView { VStack(alignment: .leading, spacing: 14) {
                TagTree(roots: roots.filter { Tagger.byName[$0] != nil }, shown: shown, chip: chip)
                if roots.contains(where: { Tagger.byName[$0] == nil }) {
                    Text(L("My tags")).font(.system(size: 11.5, weight: .semibold)).foregroundStyle(Color(C.sub)).padding(.top, 4)
                    TagTree(roots: roots.filter { Tagger.byName[$0] == nil }, shown: shown, chip: chip)
                }
            }.frame(width: 400, alignment: .leading) }.frame(width: 416, height: 420)
        }
    }
    private func chip(_ t: String, _ top: Bool) -> some View {
        Button { m.toggleTag(t) } label: { HStack(spacing: 5) { Text(Words.label(t)).fontWeight(top ? .bold : .medium); Text(m.total(t).formatted()).opacity(0.5) } }.buttonStyle(Chip(on: m.tags.contains(t)))
    }
}
struct Flow: Layout {
    func run(_ w: CGFloat, _ s: Subviews) -> ([CGPoint], CGSize) {
        var p = [CGPoint](), x: CGFloat = 0, y: CGFloat = 0, h: CGFloat = 0
        for v in s { let z = v.sizeThatFits(.unspecified); if x + z.width > w, x > 0 { x = 0; y += h + 6; h = 0 }; p.append(.init(x: x, y: y)); x += z.width + 6; h = max(h, z.height) }
        return (p, .init(width: w, height: y + h))
    }
    func sizeThatFits(proposal p: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { run(p.width ?? 380, subviews).1 }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) { for (v, p) in zip(subviews, run(b.width, subviews).0) { v.place(at: .init(x: b.minX + p.x, y: b.minY + p.y), proposal: .unspecified) } }
}
struct KeyMenu: View {
    @ObservedObject var m: AppModel
    static let names = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"], flats = [1: "Db", 3: "Eb", 6: "Gb", 8: "Ab", 10: "Bb"]
    var label: String { let q = m.keyMinor.map { " " + L($0 ? "Minor" : "Major") } ?? ""; return m.keyRoot.map { Self.names[$0] + q } ?? (q.isEmpty ? L("Key") : L("Key") + ":" + q) }
    var body: some View {
        Drop(title: label, on: m.keyRoot != nil || m.keyMinor != nil) {
            VStack(alignment: .leading, spacing: 12) {
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(76), spacing: 6), count: 4), spacing: 6) { ForEach(0..<12, id: \.self) { i in
                    Button { m.keyRoot = m.keyRoot == i ? nil : i } label: { Text(Self.names[i] + (Self.flats[i].map { "/" + $0 } ?? "")).frame(width: 52) }.buttonStyle(Chip(on: m.keyRoot == i))
                } }
                HStack { Button(L("Major")) { m.keyMinor = m.keyMinor == false ? nil : false }.buttonStyle(Chip(on: m.keyMinor == false)); Button(L("Minor")) { m.keyMinor = m.keyMinor == true ? nil : true }.buttonStyle(Chip(on: m.keyMinor == true)); Spacer(); Button(L("Clear")) { m.batch { m.keyRoot = nil; m.keyMinor = nil } }.buttonStyle(.plain).foregroundStyle(Color(C.sub)) }
            }.frame(width: 322)
        }
    }
}
struct BPMMenu: View {
    @ObservedObject var m: AppModel
    @State private var lo = ""; @State private var hi = ""
    @State private var saving = false; @State private var a = ""; @State private var b = ""
    static func text(_ r: [Int]) -> String { r[0] == r[1] ? "\(r[0])" : "\(r[0])–\(r[1])" }
    var label: String { switch (m.bpmLo, m.bpmHi) { case (nil, nil): "BPM"; case let (a?, b?): a == b ? "\(a) BPM" : "\(a)–\(b) BPM"; case let (a?, nil): "\(a)+ BPM"; case let (nil, b?): "~\(b) BPM" } }
    var body: some View {
        Drop(title: label, on: m.bpmLo != nil || m.bpmHi != nil) {
            VStack(alignment: .leading, spacing: 12) {
                HStack { field(L("Min"), $lo) { set(Int(lo), Int(hi)) }; Text("–"); field(L("Max"), $hi) { set(Int(lo), Int(hi)) }; Button(L("Apply")) { set(Int(lo), Int(hi)) }.buttonStyle(Chip(on: true)) }
                if !m.bpmRanges.isEmpty { Flow { ForEach(m.bpmRanges, id: \.self) { r in
                    Button(Self.text(r)) { lo = "\(r[0])"; hi = "\(r[1])"; set(r[0], r[1]) }.buttonStyle(Chip(on: m.bpmLo == r[0] && m.bpmHi == r[1]))
                        .contextMenu { Button(L("Delete %@", Self.text(r)), role: .destructive) { m.removeRange(r) } }
                } } }
                if saving {
                    HStack { field(L("Min"), $a, keep); Text("–"); field(L("Max"), $b, keep); Button(L("Save")) { keep() }.buttonStyle(Chip(on: true)).disabled(range == nil); Button(L("Cancel")) { saving = false }.buttonStyle(.plain).font(.system(size: 12.5)).foregroundStyle(Color(C.sub)) }
                }
                Button(L("Clear")) { lo = ""; hi = ""; set(nil, nil) }.buttonStyle(.plain).foregroundStyle(Color(C.sub))
                Text(L("Right-click to save or delete ranges")).font(.system(size: 11)).foregroundStyle(Color(C.dim)).fixedSize(horizontal: false, vertical: true)
            }.frame(width: 300, alignment: .leading).contentShape(Rectangle())
            .contextMenu { Button(L("Save a BPM range…")) { a = lo; b = hi; saving = true }; if m.user.bpmRanges != nil { Button(L("Restore default ranges")) { m.resetRanges() } } }
            .onAppear { lo = m.bpmLo.map(String.init) ?? ""; hi = m.bpmHi.map(String.init) ?? ""; saving = false }
        }
    }
    /// 한 칸만 채우면 그 BPM 하나를 저장합니다
    private var range: (Int, Int)? { let v = [a, b].filter { !$0.isEmpty }.map { Int($0) }; guard !v.isEmpty, v.allSatisfy({ $0.map { (20...999).contains($0) } ?? false }) else { return nil }; return (v[0]!, v.last!!) }
    private func keep() { guard let r = range else { return }; m.addRange(r.0, r.1); saving = false }
    private func set(_ a: Int?, _ b: Int?) { m.batch { if let a, let b, a > b { m.bpmLo = b; m.bpmHi = a } else { m.bpmLo = a; m.bpmHi = b } } }
    private func field(_ t: String, _ b: Binding<String>, _ f: @escaping () -> Void) -> some View { TextField(t, text: b).textFieldStyle(.roundedBorder).frame(width: 64).onSubmit(f) }
}
struct ListHeader: View {
    @ObservedObject var m: AppModel
    var body: some View {
        GeometryReader { g in
            let c = Cols(m.rowWidth > 0 ? m.rowWidth : g.size.width)
            ZStack(alignment: .topLeading) {
                t(L("Pack"), c.art); t(L("Filename"), c.name, .name); if c.tagsW > 0 { t(L("Tags"), c.tags) }; t(L("Time"), c.time, .length); t(L("Key"), c.key, .key); t("BPM", c.bpm, .bpm)
            }
        }.frame(height: 26).overlay(alignment: .bottom) { Rectangle().fill(Color(C.line)).frame(height: 1) }
    }
    @ViewBuilder private func t(_ s: String, _ x: CGFloat, _ by: Sort? = nil) -> some View {
        let l = Text(s).font(.system(size: 11.5, weight: .medium)).foregroundStyle(Color(by != nil && m.sort == by ? C.text : C.dim)).fixedSize()
        if let by { Button { m.sort = m.sort == by ? .relevance : by } label: { l }.buttonStyle(.plain).offset(x: x, y: 4) } else { l.offset(x: x, y: 4) }
    }
}

// MARK: 팩
struct Art: View {
    let pack: Pack, size: CGFloat
    var body: some View {
        let g = C.art(pack.id)
        RoundedRectangle(cornerRadius: size > 80 ? 8 : 6).fill(LinearGradient(colors: [Color(g.0), Color(g.1)], startPoint: .topLeading, endPoint: .bottomTrailing)).frame(width: size, height: size)
            .overlay(Text(C.initials(pack.name)).font(.system(size: size * 0.3, weight: .heavy)).foregroundStyle(.white.opacity(0.92)))
    }
}
struct PacksView: View {
    @ObservedObject var m: AppModel
    @State private var q = ""
    var body: some View {
        let shown = m.packs.filter { p in q.isEmpty || (p.name + " " + (p.vendor ?? "") + " " + p.source.name).localizedStandardContains(q) }
        VStack(alignment: .leading, spacing: 0) {
            HStack { Text(L("Packs")).font(.system(size: 24, weight: .bold)); Text(shown.count.formatted()).foregroundStyle(Color(C.dim)); Spacer()
                HStack { Image(systemName: "magnifyingglass").foregroundStyle(Color(C.sub)); TextField("", text: $q, prompt: Text(L("Search packs")).foregroundStyle(Color(C.dim))).textFieldStyle(.plain) }.padding(.horizontal, 14).frame(width: 260, height: 36).background(Color(C.panel), in: Capsule())
            }.padding(.horizontal, 24).padding(.top, 28).padding(.bottom, 16)
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150, maximum: 190), spacing: 18, alignment: .top)], alignment: .leading, spacing: 22) {
                    ForEach(shown) { p in
                        Button { m.openPack(p.id) } label: {
                            VStack(alignment: .leading, spacing: 5) {
                                Art(pack: p, size: 150)
                                Text(p.name).font(.system(size: 13, weight: .semibold)).lineLimit(2).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                                Text("\(p.source.name) · \(p.count)").font(.system(size: 11.5)).foregroundStyle(Color(C.sub))
                            }.frame(width: 150, alignment: .topLeading).contentShape(Rectangle())
                        }.buttonStyle(.plain).help(p.name).contextMenu { Button(L("Show in Finder")) { NSWorkspace.shared.open(URL(fileURLWithPath: p.dir)) } }
                    }
                }.padding(.horizontal, 24).padding(.bottom, 24)
            }
        }
    }
}

// MARK: 플레이어
struct PlayerBar: View {
    @ObservedObject var m: AppModel; @ObservedObject var p: Player
    var body: some View {
        HStack(spacing: 14) {
            icon("backward.end.fill", L("Previous sample")) { m.move(-1) }
            Button { p.current == nil ? m.move(1) : p.toggle() } label: { Image(systemName: p.playing ? "pause.fill" : "play.fill").font(.system(size: 16)).foregroundStyle(.black).frame(width: 40, height: 40).background(.white, in: Circle()) }.buttonStyle(.plain).accessibilityLabel(L(p.playing ? "Pause" : "Play"))
            icon("forward.end.fill", L("Next sample")) { m.move(1) }
            if let s = p.current {
                VStack(alignment: .leading, spacing: 3) {
                    Text(s.name).font(.system(size: 13, weight: .semibold)).lineLimit(1).truncationMode(.middle)
                    Button { m.openPack(s.packID) } label: { Text(s.pack + (s.folder.isEmpty ? "" : " › " + s.folder)).font(.system(size: 11.5)).foregroundStyle(Color(C.sub)).lineLimit(1) }.buttonStyle(.plain)
                }.frame(width: 250, alignment: .leading)
                icon(m.likes.contains(s.path) ? "heart.fill" : "heart", L(m.likes.contains(s.path) ? "Unlike" : "Like"), m.likes.contains(s.path) ? C.heart : C.sub) { m.like(s) }
                if p.failed { Text(L("This file can’t be played")).font(.system(size: 12.5)).foregroundStyle(Color(C.sub)).frame(maxWidth: .infinity) } else { Wave(p: p).frame(height: 40) }
                Text("\(RowView.time(max(0.01, p.currentTime)).replacingOccurrences(of: "0:00.0", with: "0:00")) / \(RowView.time(s.duration))").font(.system(size: 12).monospacedDigit()).foregroundStyle(Color(C.sub)).fixedSize()
                if let k = s.info.key { badge(k) }; if let b = s.info.bpm { badge("\(b) BPM") }
            } else { Text(L("Click a sample or press ↑↓ to listen. Drag it straight into your DAW.")).font(.system(size: 12.5)).foregroundStyle(Color(C.dim)); Spacer() }
            icon("repeat", L("Repeat"), p.loop ? C.blue : C.sub) { p.loop.toggle() }
            Button { p.muted.toggle() } label: { HStack(spacing: 5) { Image(systemName: p.muted ? "speaker.slash.fill" : "speaker.wave.2.fill"); if p.muted { Text(L("Muted")).font(.system(size: 11.5, weight: .semibold)) } }.foregroundStyle(p.muted ? Color(C.heart) : Color(C.sub)) }.buttonStyle(.plain).help(L("Mute on/off (M)")).accessibilityLabel(L("Mute on/off (M)")).fixedSize()
            Slider(value: $p.volume, in: 0...1).controlSize(.small).frame(width: 84).tint(Color(C.sub)).accessibilityLabel(L("Preview volume"))
        }.padding(.horizontal, 18).frame(height: 76).background(Color(C.panel)).overlay(alignment: .top) { Rectangle().fill(Color(C.line)).frame(height: 1) }
    }
    private func badge(_ t: String) -> some View { Text(t).font(.system(size: 12, weight: .medium)).padding(.horizontal, 8).padding(.vertical, 4).background(Color(C.sel), in: RoundedRectangle(cornerRadius: 5)).fixedSize() }
    private func icon(_ n: String, _ help: String, _ c: NSColor = C.sub, _ f: @escaping () -> Void) -> some View { Button(action: f) { Image(systemName: n).font(.system(size: 14)).foregroundStyle(Color(c)).frame(width: 26, height: 30).contentShape(Rectangle()) }.buttonStyle(.plain).help(help).accessibilityLabel(help) }
}
struct Wave: View {
    @ObservedObject var p: Player
    var body: some View {
        GeometryReader { g in
            Canvas { c, z in
                let n = min(p.wave.count, Int(z.width / 3)); guard n > 0 else { return }; let w = z.width / CGFloat(n)
                for i in 0..<n {
                    let lo = i * p.wave.count / n, hi = max(lo + 1, (i + 1) * p.wave.count / n), h = max(1.5, CGFloat(p.wave[lo..<hi].max() ?? 0) / 255 * z.height)
                    c.fill(Path(CGRect(x: CGFloat(i) * w, y: (z.height - h) / 2, width: max(1, w - 1.2), height: h)), with: .color(Color(Double(i) / Double(n) < p.progress ? C.blue : C.dim)))
                }
            }.contentShape(Rectangle()).gesture(DragGesture(minimumDistance: 0).onEnded { p.seek(Double($0.location.x / g.size.width)) })
        }
    }
}
