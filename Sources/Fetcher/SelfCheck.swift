import AppKit
import SwiftUI

/// Fetcher --check <폴더> : 화면을 띄우지 않고, 소리 장치를 열지 않고 동작을 점검합니다.
enum SelfCheck {
    static var dragRows = [Int]()
    static func run(_ d: AppDelegate, out: String) {
        precondition(Player.silent, "FETCHER_SILENT=1 로 실행하세요")
        setvbuf(stdout, nil, _IOLBF, 0)
        let m = d.model, dir = URL(fileURLWithPath: out); try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        d.window.setFrame(NSRect(x: -5000, y: -5000, width: 1360, height: 860), display: true); d.window.alphaValue = 0; d.window.ignoresMouseEvents = true /* 쓰는 사람의 클릭·스크롤을 가로채지 않게 */; d.window.orderFrontRegardless()
        Task { @MainActor in
            @MainActor func wait(_ s: Double) async { try? await Task.sleep(nanoseconds: UInt64(s * 1e9)) }
            @MainActor func shot(_ n: String) async {
                m.focusList?(); await wait(0.35); let v = d.window.contentView!; v.layoutSubtreeIfNeeded()
                let r = v.bitmapImageRepForCachingDisplay(in: v.bounds)!; v.cacheDisplay(in: v.bounds, to: r); try? r.representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent(n + ".png"))
            }
            let t0 = Date(); while m.all.isEmpty, Date().timeIntervalSince(t0) < 20 { await wait(0.05) }
            print("list ready", String(format: "%.2fs", Date().timeIntervalSince(t0)))
            while m.all.contains(where: { !$0.analyzed }) || m.progress != nil, Date().timeIntervalSince(t0) < 100 { await wait(0.1) }
            print("analyzed", String(format: "%.1fs", Date().timeIntervalSince(t0)), "samples", m.all.count, "counts", m.counts.sorted { $0.key < $1.key }, "packs", m.packs.count)
            if let part = ProcessInfo.processInfo.environment["FETCHER_PART"], let sv = find(d.window.contentView!, NSScrollView.self, { $0.documentView is Table }), let t = sv.documentView as? Table {
                if part == "system" { let v = NSTextView(); print("system language", Bundle.main.preferredLocalizations, NSTextView.defaultMenu?.items.map(\.title).filter { !$0.isEmpty }.prefix(6) ?? [], v.className); exit(0) }
                if part == "formats" { formatCheck(m); exit(0) }
                if part == "wave" { await waveCheck(d.window, m, t) } else { await featureCheck(d, m, t, shot) }
                exit(0)
            }
            m.player.muted = true; await shot("1-all")
            for q in ["bass", "174 bass", "스네어", "drum & bass", "F#m", "하이햇 오픈", "D&B 174", "one-shot 808", "Ebm", "zzzz"] {
                let t = Date(); m.query = q; let ms = Date().timeIntervalSince(t) * 1000
                print(String(format: "q=%@ → %d (%.0fms) ", q, m.results.count, ms), m.results.prefix(3).map(\.name))
            }
            m.query = "bass"; if let s = m.results.first(where: { $0.info.bpm == 174 }) { m.press(s) }; await wait(0.5)
            print("muted peak", m.player.renderSilently(seconds: 0.3), "playing", m.player.playing); m.player.muted = false
            print("unmuted in-memory peak", m.player.renderSilently(seconds: 0.5), "device running:", m.player.current?.name ?? "-"); m.player.muted = true
            await shot("2-search"); m.player.pause()
            m.query = ""; m.batch { m.tags = ["Bass"]; m.kind = .loops; m.bpmLo = 170; m.bpmHi = 178 }; print("bass loops 170-178:", m.results.count); await shot("3-filter")
            m.clearFilters(); m.place = .packs; await shot("4-packs")
            if let p = m.packs.first(where: { $0.source.kind == .folder }) { m.openPack(p.id); await shot("5-pack") }
            m.clearFilters(); m.place = .source("splice"); m.sort = .recent; await shot("6-splice")
            // 끌어놓기에 쓰이는 데이터
            let pb = NSPasteboard(name: .init("fetcher.check"))
            for k in [SourceKind.splice, .folder, .ableton, .fl] { if let s = m.all.first(where: { $0.source.kind == k && (k != .fl || !$0.portable) }) {
                pb.clearContents(); pb.writeObjects([m.exportURL(s) as NSURL]); let f = (pb.readObjects(forClasses: [NSURL.self]) as? [URL])?.first
                print("drag", k.rawValue, f?.lastPathComponent ?? "nil", "exists", f.map { FileManager.default.fileExists(atPath: $0.path) } ?? false, "legacy", pb.availableType(from: [.init("NSFilenamesPboardType")]) != nil, f.flatMap { try? AVAudioFileProbe.info($0) } ?? "") } }
            // 실제 마우스·키 이벤트
            m.place = .all; m.sort = .relevance; m.clearFilters()
            m.query = "bass loop"; await wait(0.4)
            if let sv = find(d.window.contentView!, NSScrollView.self, { $0.documentView is Table }), let t = sv.documentView as? Table, m.results.count > 1, let v = t.view(atColumn: 0, row: 1, makeIfNecessary: true) as? RowView {
                let c = Cols(v.bounds.width), s = m.results[1]; print("window number", d.window.windowNumber, "visible", d.window.isVisible)
                var traced = false; let direct = ProcessInfo.processInfo.environment["FETCHER_DIRECT"] != nil
                @MainActor func click(_ x: CGFloat, _ y: CGFloat = 38, in view: RowView? = nil, drag: Bool = false) async {
                    let p = (view ?? v).convert(NSPoint(x: x, y: y), to: nil), w = d.window!
                    let dn = NSEvent.mouseEvent(with: .leftMouseDown, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: w.windowNumber, context: nil, eventNumber: 1, clickCount: 1, pressure: 1)!
                    let up = NSEvent.mouseEvent(with: .leftMouseUp, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime + 0.02, windowNumber: w.windowNumber, context: nil, eventNumber: 1, clickCount: 1, pressure: 0)!
                    if !traced { traced = true; let h = w.contentView!.superview!.hitTest(w.contentView!.superview!.convert(p, from: nil)); print("  hit", h.map { String(describing: type(of: $0)) } ?? "nil", "parent", h?.superview.map { String(describing: type(of: $0)) } ?? "-", "key", w.isKeyWindow, "active", NSApp.isActive, "point", p, "winframe", w.frame, "dn.window", dn.window === w) }
                    if drag { for i in 1...6 { NSApp.postEvent(NSEvent.mouseEvent(with: .leftMouseDragged, location: NSPoint(x: p.x + CGFloat(i) * 9, y: p.y), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime + Double(i) * 0.01, windowNumber: w.windowNumber, context: nil, eventNumber: 1, clickCount: 1, pressure: 1)!, atStart: false) } }
                    NSApp.postEvent(up, atStart: false); direct ? t.mouseDown(with: dn) : w.sendEvent(dn); await wait(0.35)
                }
                await click(c.play + 14); print("click play →", m.player.current === s, "playing", m.player.playing, "row selected", t.selectedRow)
                await click(c.play + 14); print("click pause →", !m.player.playing); await click(c.name + 200, 18); print("click name → replays", m.player.current === s, m.player.playing)
                await click(c.wave + c.waveW / 2); print("click wave → playing from", String(format: "%.2f", m.player.progress), m.player.playing)
                m.player.pause(); let before = m.player.progress; await click(c.name + 60, 18, drag: true); print("drag row → asked file for rows", dragRows, "not treated as click", !m.player.playing && m.player.progress == before)
                await click(c.like + 14); print("click like →", m.likes.contains(s.path)); m.place = .likes; await wait(0.2); print("likes view", m.results.count); await shot("8-likes"); m.like(s); m.place = .all; await wait(0.3)
                if let v2 = t.view(atColumn: 0, row: 1, makeIfNecessary: true) as? RowView, v2.packRect.width > 0 { await click(v2.packRect.minX + 20, 40, in: v2); print("click pack →", m.packID == s.packID, m.results.count, "query cleared", m.query.isEmpty) }
                @MainActor func key(_ code: UInt16, _ ch: String, _ f: NSEvent.ModifierFlags = []) async -> Bool { let r = d.key(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: f, timestamp: 0, windowNumber: d.window.windowNumber, context: nil, characters: ch, charactersIgnoringModifiers: ch, isARepeat: false, keyCode: code)!); await wait(0.3); return r }
                m.focusList?(); m.selected = nil; _ = await key(125, ""); _ = await key(125, ""); print("↓↓ →", m.results.firstIndex { $0.path == m.selected } ?? -1, m.player.playing, "row", t.selectedRow)
                _ = await key(49, " "); print("space → paused", !m.player.playing); _ = await key(46, "m"); print("M → muted", m.player.muted); _ = await key(46, "m"); print("M → muted", m.player.muted)
                _ = await key(3, "f", .command); print("⌘F typing", d.window.firstResponder is NSTextView, "space passes to field", await key(49, " ") == false)
                m.newCollection("점검", with: [s]); m.place = .collection(m.user.collections.last!.id); print("collection", m.results.count); m.deleteCollection(m.user.collections.last!.id); print("collections left", m.user.collections.count)
            } else { print("row not found") }
            m.player.pause(); m.clearFilters(); m.query = ""
            // 필터 팝업과 좁은 창
            await wait(0.6)
            for (i, x) in [288.0, 388, 480, 552].enumerated() {
                let w = d.window!, p = NSPoint(x: x, y: 860 - 91)
                for (t, dt) in [(NSEvent.EventType.leftMouseDown, 0.0), (.leftMouseUp, 0.03)] { w.sendEvent(NSEvent.mouseEvent(with: t, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime + dt, windowNumber: w.windowNumber, context: nil, eventNumber: 2, clickCount: 1, pressure: 1)!); await wait(0.03) }
                await wait(0.4)
                if let q = NSApp.windows.first(where: { $0 !== w && $0.isVisible && String(describing: type(of: $0)).contains("Popover") }), let v = q.contentView { let r = v.bitmapImageRepForCachingDisplay(in: v.bounds)!; v.cacheDisplay(in: v.bounds, to: r); try? r.representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent("pop\(i).png")); print("popover", i, v.bounds.size); q.close() } else { print("popover", i, "not shown") }
                await wait(0.15)
            }
            d.window.setFrame(NSRect(x: 0, y: 60, width: 980, height: 640), display: true); m.query = "bass"; await wait(0.3); await shot("9-narrow"); m.query = ""
            // 태그·BPM 점검용 덤프
            let tsv = m.all.map { s in [s.source.id, s.pack, s.folder, s.name, s.info.tags.joined(separator: ","), s.info.bpm.map(String.init) ?? "", s.info.key ?? "", s.isLoop ? "loop" : "shot", String(format: "%.3f", s.duration), s.path].joined(separator: "\t") }.joined(separator: "\n")
            try? tsv.write(to: dir.appendingPathComponent("dump.tsv"), atomically: true, encoding: .utf8)
            if let w = ProcessInfo.processInfo.environment["FETCHER_WATCH_SECONDS"].flatMap(Double.init) {
                print("watching"); fflush(stdout); let n = m.all.count, t = Date(); while m.all.count == n, Date().timeIntervalSince(t) < w { await wait(0.05) }
                print("detected after", String(format: "%.2fs", Date().timeIntervalSince(t)), "new:", m.all.filter(\.fresh).map(\.name), "toast:", m.toast ?? "-"); await wait(3); print("analyzed new:", m.all.filter(\.fresh).map { "\($0.duration)s \($0.info.tags) \($0.info.bpm ?? 0) \($0.info.key ?? "-") pack=\($0.pack)" }); m.place = .recent; await shot("7-new")
            }
            fflush(stdout); exit(0)
        }
    }
}
@MainActor private func find<T: NSView>(_ v: NSView, _ t: T.Type, _ ok: (T) -> Bool) -> T? { if let x = v as? T, ok(x) { return x }; for c in v.subviews { if let r = find(c, t, ok) { return r } }; return nil }
import AVFoundation
enum AVAudioFileProbe { static func info(_ u: URL) throws -> String { let f = try AVAudioFile(forReading: u); return "\(Int(f.fileFormat.sampleRate))Hz \(f.fileFormat.channelCount)ch \(f.length)f" } }

/// 파형을 누른 자리부터 나오는지, 재생 데이터까지 비교합니다. 오디오 장치는 열지 않습니다.
@MainActor func waveCheck(_ w: NSWindow, _ m: AppModel, _ t: Table) async {
    let p = m.player; var bad = 0
    func wait(_ s: Double) async { try? await Task.sleep(nanoseconds: UInt64(s * 1e9)) }
    func ok(_ name: String, _ want: Double, tol: Double = 0.012) {
        let at = p.progress, playing = p.playing; p.muted = false; let same = p.matchSilently(at: at); p.muted = true
        let good = abs(at - want) <= tol && playing && same > 0.98; if !good { bad += 1 }
        print(good ? "  ok  " : "  FAIL", name, String(format: "want %.2f got %.3f audio match %.3f", want, at, same), playing ? "" : "not playing")
    }
    func press(_ q: NSPoint, jitter: Bool = false, settle: Double = 0.4) async {
        func e(_ k: NSEvent.EventType, _ dx: CGFloat, _ dt: Double) -> NSEvent { NSEvent.mouseEvent(with: k, location: NSPoint(x: q.x + dx, y: q.y), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime + dt, windowNumber: w.windowNumber, context: nil, eventNumber: 3, clickCount: 1, pressure: k == .leftMouseUp ? 0 : 1)! }
        if jitter { NSApp.postEvent(e(.leftMouseDragged, 1, 0.01), atStart: false) }
        NSApp.postEvent(e(.leftMouseUp, jitter ? 1 : 0, 0.03), atStart: false); w.sendEvent(e(.leftMouseDown, 0, 0)); await wait(settle)
    }
    func row(_ i: Int, _ f: Double) -> NSPoint { let v = t.view(atColumn: 0, row: i, makeIfNecessary: true) as! RowView, c = Cols(v.bounds.width); return v.convert(NSPoint(x: c.wave + c.waveW * f, y: 30), to: nil) }
    m.query = "bass loop"; await wait(0.4); p.play(m.results[5]); await wait(0.4); p.muted = false; _ = p.matchSilently(at: 0); p.muted = true; p.pause()   // 첫 렌더링의 음량 램프를 미리 지나감
    for q in ["bass loop", "closed hat"] {
        m.query = q; await wait(0.4); print("wave check:", q, m.results.count)
        await press(row(0, 0.25)); ok("other sample, first click 25%", 0.25); print("      right sample", p.current === m.results[0], "selected", m.selected == m.results[0].path)
        await press(row(1, 0.75)); ok("switch to another sample 75%", 0.75)
        await press(row(1, 0.40)); ok("same sample while playing 40%", 0.40)
        p.pause(); await press(row(1, 0.60)); ok("same sample while paused 60%", 0.60)
        await press(row(2, 0.50), jitter: true); ok("hand shakes 1px, 50%", 0.50)
        await press(row(3, 0.0)); ok("left edge", 0.0); await press(row(3, 0.97)); ok("near right edge", 0.97)
        p.loop = true; await press(row(4, 0.5)); ok("loop on 50%", 0.5); p.loop = false
        p.play(m.results[2]); p.seek(0.6); await wait(0.4); ok("click while file is still loading 60%", 0.6)
        let v = t.view(atColumn: 0, row: 0, makeIfNecessary: true) as! RowView, c = Cols(v.bounds.width)
        await press(v.convert(NSPoint(x: c.name + 60, y: 18), to: nil)); ok("name still starts at 0", 0)
    }
    // 아래 재생 바: 누른 x 두 곳으로 파형의 시작과 폭을 거꾸로 구해 화면 배치(x=456)와 맞는지 확인
    m.query = "bass loop"; await wait(0.3); await press(row(0, 0.1)); var r = [Double]()
    for x in [500.0, 600, 700] { await press(NSPoint(x: x, y: 38)); r.append(p.progress); p.muted = false; let k = p.matchSilently(at: p.progress); p.muted = true; if k < 0.98 || !p.playing { bad += 1 }; print("  bar x", Int(x), String(format: "→ %.3f audio match %.3f", p.progress, k)) }
    let width = 200 / max(1e-9, r[2] - r[0]), left = 500 - r[0] * width; if abs(left - 456) > 4 || abs((r[1] - r[0]) - (r[2] - r[1])) > 0.002 { bad += 1 }
    print("  bar waveform starts at", Int(left.rounded()), "width", Int(width.rounded())); print(bad == 0 ? "WAVE ALL OK" : "WAVE FAILURES \(bad)"); p.pause()
}

/// 편집, 태그 트리, 여러 언어 검색, 언어 전환, BPM 구간, 컬렉션 입력칸
@MainActor func featureCheck(_ d: AppDelegate, _ m: AppModel, _ t: Table, _ shot: (String) async -> Void) async {
    var bad = 0; let w = d.window!
    func wait(_ s: Double) async { try? await Task.sleep(nanoseconds: UInt64(s * 1e9)) }
    func ok(_ n: String, _ c: Bool, _ x: Any = "") { if !c { bad += 1 }; print(c ? "  ok  " : "  FAIL", n, x) }
    func hits(_ q: String) -> Set<String> { m.query = q; return Set(m.results.map(\.path)) }
    func snap(_ v: NSView, _ n: String) { let r = v.bitmapImageRepForCachingDisplay(in: v.bounds)!; v.cacheDisplay(in: v.bounds, to: r); try? r.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: CommandLine.arguments.last!).appendingPathComponent(n + ".png")) }

    print("— search"); var words = 0, wider = [String]()
    for line in Words.table.split(separator: "\n") {
        let c = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init), base = c[1].split(separator: ",").reduce(into: Set<String>()) { $0.formUnion(hits(String($1))) }
        for x in c[2...].flatMap({ $0.split(separator: ",").map(String.init) }) where !x.hasPrefix("=") && Words.search[Words.norm(x)] != nil {
            words += 1; let h = hits(x); if !h.isSuperset(of: c[1].contains(" ") || c[1].contains(",") ? [] : base) || h.isEmpty && !base.isEmpty { ok("word \(x) → \(c[1])", false, "\(h.count) of \(base.count)") } else if h.count > base.count { wider.append("\(x)→\(c[1]) +\(h.count - base.count)") }
        }
    }
    print("  words checked", words, "wider than English:", wider)
    for (a, b) in [("スネア", "snare"), ("军鼓", "snare"), ("caisse claire", "snare"), ("малый барабан", "snare"), ("ベースループ", "bass loop"), ("베이스루프", "bass loop"), ("军鼓循环", "snare loop"), ("174ベース", "174 bass"), ("ﾍﾞｰｽ", "bass"), ("percusión", "percussion"), ("Хай-хэт", "하이햇"), ("オープンハイハット", "하이햇 오픈")] { let x = hits(a), y = hits(b); ok("\(a) = \(b)", x == y && !x.isEmpty, "\(x.count)/\(y.count)") }
    // 내 라이브러리에서 결과 수가 그대로인지 볼 때: FETCHER_EXPECT 파일에 "검색어|개수" 를 한 줄씩
    if let f = ProcessInfo.processInfo.environment["FETCHER_EXPECT"], let x = try? String(contentsOfFile: f, encoding: .utf8) { for l in x.split(separator: "\n") { let p = l.split(separator: "|"); let c = hits(String(p[0])).count; ok("expected: \(p[0])", c == Int(p[1]), c) } }
    var vocab = Set<String>(); for s in m.all { vocab.formUnion(Tagger.tokens(s.stem)); vocab.formUnion(Tagger.tokens(s.pack + " " + s.folder)) }
    print("  library words that are also foreign words:", vocab.filter { Words.search[$0] != nil }.sorted())
    ok("every tag carries its parents", m.all.allSatisfy { s in s.auto.tags.allSatisfy { Set(Tagger.ancestors($0)).isSubset(of: s.auto.tags) } })

    print("— edit"); m.query = "bass loop"; await wait(0.3)
    let s = m.results[0], two = Array(m.results[1...3]), before = try? FileManager.default.attributesOfItem(atPath: s.path), auto = s.auto
    print("  sample", s.name, auto.tags, auto.bpm as Any, auto.key as Any)
    let menu = RowMenu.make(m, [s], in: t, row: 0); print("  menu", menu.items.map(\.title)); (menu.items[0].representedObject as! RowMenu.Act).go(); await wait(0.4)
    guard let e = Editor.model, let pop = Editor.popover, let pv = pop.contentViewController?.view else { ok("panel opens", false); return }
    ok("panel opens", pop.isShown, pv.bounds.size); snap(pv, "edit-en")
    e.bpm = "abc"; ok("bad BPM refused", !e.bpmOK); e.save(); ok("  nothing saved", s.edit == nil && pop.isShown); await wait(0.1); snap(pv, "edit-badbpm")
    e.bpm = "128"; e.note = "Gb"; e.mode = 1; e.find = "스네어"; e.addTyped(); ok("snare brings drums", e.on.isSuperset(of: ["Snares", "Drums"]))
    e.find = "Dusty 킥"; e.under = "Kicks"; await wait(0.15); snap(pv, "edit-new"); e.save(); await wait(0.2)
    ok("panel closes", !pop.isShown); ok("values saved", s.info.bpm == 128 && s.info.key == "Gb maj" && s.info.root == 6 && s.info.minor == false, s.info.tags)
    ok("own tag brings Kicks and Drums", Set(["Dusty 킥", "Kicks", "Drums", "Snares"]).isSubset(of: s.info.tags))
    ok("search finds own tag", hits("dusty").contains(s.path) && hits("Dusty 킥").contains(s.path)); m.query = ""
    m.batch { m.tags = ["Snares"]; m.bpmLo = 128; m.bpmHi = 128; m.keyRoot = 6 }; ok("filters use new values", m.results.contains { $0 === s }); m.clearFilters()
    m.tags = ["Dusty 킥"]; ok("filter by own tag", m.results.count == 1); m.clearFilters()
    // 앱을 다시 켠 것처럼 새로 읽기
    let again = AppModel(); for _ in 0..<100 where again.all.isEmpty { await wait(0.1) }
    if let r = again.all.first(where: { $0.path == s.path }) { ok("survives relaunch", r.info.bpm == 128 && r.info.key == "Gb maj" && r.info.tags == s.info.tags && Tagger.custom["Dusty 킥"] == "Kicks", r.info.tags) } else { ok("survives relaunch", false) }
    // 여러 개
    let m3 = EditModel(m, two + [s]); ok("several: mixed values shown", m3.bpmMixed && m3.note == EditModel.mixed); let keep = (two + [s]).map(\.info.bpm); m3.toggle("Vocals"); m3.save()
    ok("several: tag added, BPM kept", (two + [s]).allSatisfy { $0.info.tags.contains("Vocals") } && (two + [s]).map(\.info.bpm) == keep)
    let m4 = EditModel(m, [s]); m4.toggle("Drums"); ok("removing Drums removes its branch", m4.on.isDisjoint(with: ["Drums", "Snares", "Kicks", "Dusty 킥"])); m4.bpm = ""; m4.note = ""; m4.save()
    ok("deleted values", s.info.bpm == nil && s.info.key == nil && !s.info.tags.contains("Drums"), s.info.tags); m.bpmLo = 1; ok("no BPM → out of BPM filter", !m.results.contains { $0 === s }); m.clearFilters()
    ok("unused own tag cleaned up", Tagger.custom.isEmpty)
    m.resetEdits([s] + two); ok("reset", s.edit == nil && s.info.tags == auto.tags && s.info.bpm == auto.bpm && s.info.key == auto.key && m.user.edits?.isEmpty == true)
    let after = try? FileManager.default.attributesOfItem(atPath: s.path); ok("file untouched", before?[.size] as? Int == after?[.size] as? Int && before?[.modificationDate] as? Date == after?[.modificationDate] as? Date)
    let old = #"{"likes":["a"],"collections":[],"folders":[],"hidden":[],"volume":0.5,"muted":false,"loop":true}"#; ok("reads data from the previous version", (try? JSONDecoder().decode(UserData.self, from: Data(old.utf8)))?.likes == ["a"])

    print("— BPM ranges"); m.addRange(128, 122); ok("save a range", m.bpmRanges.contains([122, 128])); m.addRange(174, 174); m.removeRange([100, 115]); ok("delete a range", !m.bpmRanges.contains([100, 115]) && m.bpmRanges.count == 6, m.bpmRanges.map(BPMMenu.text))
    // 점검 중에 실제 마우스 입력이 섞이면 누른 자리가 바뀌어 전달될 수 있어, 그때는 결과를 믿지 않고 다시 돌리게 합니다
    var aim = NSPoint.zero, landed = false, disturbed = false
    let watch = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { e in if abs(e.locationInWindow.x - aim.x) + abs(e.locationInWindow.y - aim.y) < 2 { landed = true } else { disturbed = true }; return e }
    defer { if let watch { NSEvent.removeMonitor(watch) } }
    func press(_ q: NSPoint, _ v: NSWindow? = nil) async { let v = v ?? w; aim = q; landed = false; for (k, dt) in [(NSEvent.EventType.leftMouseDown, 0.0), (.leftMouseUp, 0.03)] { NSApp.postEvent(NSEvent.mouseEvent(with: k, location: q, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime + dt, windowNumber: v.windowNumber, context: nil, eventNumber: 4, clickCount: 1, pressure: 1)!, atStart: false) }; await wait(0.45); if !landed { disturbed = true } }
    m.query = "bass"; await wait(0.3); await press(NSPoint(x: 552, y: 769))
    if let pw = NSApp.windows.first(where: { $0 !== w && $0.isVisible && String(describing: type(of: $0)).contains("Popover") }), let v = pw.contentView {
        snap(v, "bpm"); var seen = Set<String>()
        for x in stride(from: 20.0, to: Double(v.bounds.width), by: 14) { for y in stride(from: 12.0, to: Double(v.bounds.height), by: 12) {
            let e = NSEvent.mouseEvent(with: .rightMouseDown, location: NSPoint(x: x, y: y), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: pw.windowNumber, context: nil, eventNumber: 5, clickCount: 1, pressure: 1)!
            var h = v.hitTest(v.superview?.convert(e.locationInWindow, from: nil) ?? e.locationInWindow); while let k = h { if let n = k.menu(for: e) { seen.insert(n.items.map(\.title).joined(separator: " / ")); break }; h = k.superview }
        } }
        ok("right-click menus", seen.contains { $0.contains("Delete 122–128") } && seen.contains { $0.contains("Save a BPM range") }, seen.sorted()); pw.close()
    } else { ok("BPM panel opens", false) }
    m.resetRanges(); ok("restore ranges", m.bpmRanges == AppModel.defaultRanges); await wait(0.2)

    print("— collection name field"); let plus = NSPoint(x: 197, y: 860 - 287 - 34 * m.sources.count)   // 소스 한 줄이 34pt
    func fields(_ v: NSView) -> [NSTextField] { (v as? NSTextField).map { [$0] } ?? v.subviews.flatMap(fields) }
    func field() -> NSTextField? { fields(w.contentView!).first { $0.placeholderString == "Collection name" || $0.placeholderAttributedString?.string == "Collection name" } }
    await press(plus); ok("+ opens it", field() != nil); await press(NSPoint(x: 100, y: 300)); ok("empty: click elsewhere closes it", field() == nil)
    await press(plus); if let f = field() { await press(f.convert(NSPoint(x: 20, y: 8), to: nil)); ok("click inside keeps it", field() != nil)
        if let ed = w.fieldEditor(true, for: f) as? NSTextView, w.makeFirstResponder(f) { (f.currentEditor() as? NSTextView ?? ed).insertText("Drums", replacementRange: NSRange(location: 0, length: 0)); await wait(0.2) }
        await press(NSPoint(x: 100, y: 300)); ok("with text: stays", field() != nil, field()?.stringValue ?? "-") } else { ok("+ opens it again", false) }

    print("— languages"); m.query = ""; let en = Set(L10n.table.keys)
    func titles(_ n: NSMenu) -> [String] { n.items.flatMap { [$0.title] + ($0.submenu.map(titles) ?? []) }.filter { !$0.isEmpty } }
    for l in Lang.allCases where l != .en {
        m.setLang(l); m.tags = ["Drums"]; await wait(0.15); await shot("lang-\(l.rawValue)")
        let same = Set(L10n.table.filter { $0.value[L10n.order.firstIndex(of: l)!] == $0.key }.keys), all = titles(NSApp.mainMenu!) + titles(RowMenu.make(m, [s], in: t, row: 0))
        ok("\(l.rawValue) menus", all.allSatisfy { !en.contains($0) || same.contains($0) }, all.prefix(16).joined(separator: " · "))
        Editor.open(m, [s], in: t, t.rect(ofRow: 1)); await wait(0.3); if let v = Editor.popover?.contentViewController?.view { snap(v, "edit-\(l.rawValue)") }; Editor.popover?.close()
    }
    m.setLang(.de); w.setFrame(NSRect(x: 0, y: 60, width: 980, height: 640), display: true); await wait(0.3); await shot("narrow-de"); w.setFrame(NSRect(x: 0, y: 52, width: 1360, height: 860), display: true)
    m.setLang(.ko); m.tags = []; await wait(0.6); await press(NSPoint(x: 262, y: 769)); if let pw = NSApp.windows.first(where: { $0 !== w && $0.isVisible && String(describing: type(of: $0)).contains("Popover") && $0.frame.width > 420 }), let v = pw.contentView, v.bounds.width > 0 { snap(v, "tree-ko"); pw.close() } else { ok("tree opens", false) }
    d.openSettings(); if let v = d.settings?.contentView { await wait(0.2); v.frame.size = v.fittingSize; v.layoutSubtreeIfNeeded(); ok("settings", v.bounds.width > 100, v.bounds.size); if v.bounds.width > 0 { snap(v, "settings-ko") } }
    if disturbed { print("DISTURBED by other mouse input") }
    m.setLang(.en); await shot("lang-en"); print(bad == 0 ? "FEATURES ALL OK" : "FEATURE FAILURES \(bad)")
}

/// 같은 소리를 여러 형식으로 저장한 폴더에서, 모두 목록에 뜨고 Reference.wav 와 같게 들리는지 봅니다
@MainActor func formatCheck(_ m: AppModel) {
    var bad = 0
    func ok(_ n: String, _ g: Bool, _ x: String = "") { if !g { bad += 1 }; print(g ? "  ok  " : "  FAIL", n, x) }
    ok("first launch: 80% and not muted", UserData().volume == 0.8 && !UserData().muted)
    guard let dir = m.sources.first(where: { $0.kind == .folder })?.path, let ref = AudioReader(path: dir + "/Reference.wav")?.decode() else { print("no Reference.wav"); return }
    let a = AudioReader.peaks(ref, bins: 80).map(Double.init), sec = Double(ref.frameLength) / AudioReader.rate
    for n in ((try? FileManager.default.contentsOfDirectory(atPath: dir)) ?? []).sorted() where !n.hasPrefix(".") {
        let before = try? Data(contentsOf: URL(fileURLWithPath: dir + "/" + n))
        guard let s = m.all.first(where: { $0.name == n }), let b = AudioReader(path: s.path)?.decode() else { ok(n, false, "not listed"); continue }
        func match(_ skip: Int) -> Double {   // AAC 스트림은 앞에 48ms 공백이 붙는데 그 정보가 파일에 없습니다
            let k = min(Int(ref.frameLength), Int(b.frameLength) - skip), c = AVAudioPCMBuffer(pcmFormat: b.format, frameCapacity: AVAudioFrameCount(k))!; c.frameLength = AVAudioFrameCount(k)
            for i in 0..<2 { c.floatChannelData![i].update(from: b.floatChannelData![i] + skip, count: k) }
            var ap = 0.0, aa = 0.0, pp = 0.0; for (x, y) in zip(a, AudioReader.peaks(c, bins: 80).map(Double.init)) { ap += x * y; aa += x * x; pp += y * y }
            return ap / max(1e-9, (aa * pp).squareRoot())
        }
        let same = max(match(0), match(2299))
        let out = m.exportURL(s), info = (try? AVAudioFileProbe.info(out)) ?? "unreadable", d = Double(b.frameLength) / AudioReader.rate
        let sounds = same > 0.95 && abs(d - sec) < 0.1 && abs(s.duration - sec) < 0.1, drags = info != "unreadable" && ["wav", "aif", "aiff", "aifc", "mp3"].contains(out.pathExtension)
        ok(n, sounds && drags && before == (try? Data(contentsOf: URL(fileURLWithPath: s.path))),
           String(format: "shape %.3f, %.2fs, drags as ", same, d) + out.lastPathComponent + " " + info)
    }
    ok("converted copies do not overwrite each other", Set(m.all.map { m.exportURL($0).path }).count == m.all.count, "\(m.all.count) files")
    print(bad == 0 ? "FORMATS ALL OK" : "FORMAT FAILURES \(bad)")
}
