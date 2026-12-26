import Foundation
import AppKit
import Combine

struct UserData: Codable {
    var likes = [String](), collections = [Collection](), folders = [Source](), hidden = [String](), volume: Float = 0.8, muted = false, loop = false
    // 나중에 더한 항목은 옵셔널이어야 예전 파일도 읽힙니다
    var edits: [String: Edit]?, tagParents: [String: String]?, bpmRanges: [[Int]]?, lang: String?
    struct Collection: Codable, Identifiable, Hashable { var id: String, name: String, paths: [String] }
}
enum Place: Hashable { case all, likes, recent, packs, source(String), collection(String) }
enum Sort: String, CaseIterable { case relevance = "Most relevant", recent = "Most recent", name = "Name", bpm = "BPM", key = "Key", length = "Length", random = "Random" }
enum Kind: String, CaseIterable { case any = "All", loops = "Loops", shots = "One-Shots" }
struct Pack: Identifiable { let id: String, name: String, vendor: String?, source: Source, count: Int, latest: Date, dir: String }

final class AppModel: ObservableObject {
    @Published var place: Place = .all { didSet { if place != oldValue { packID = nil; if place == .recent { sort = .recent } else if sort == .recent { sort = .relevance }; refresh() } } }
    @Published var query = "" { didSet { if query != oldValue { refresh() } } }
    @Published var tags = Set<String>() { didSet { refresh() } }
    @Published var keyRoot: Int? { didSet { refresh() } }
    @Published var keyMinor: Bool? { didSet { refresh() } }
    @Published var bpmLo: Int? { didSet { refresh() } }
    @Published var bpmHi: Int? { didSet { refresh() } }
    @Published var kind: Kind = .any { didSet { refresh() } }
    @Published var sort: Sort = .relevance { didSet { if sort == .random { seed = .random(in: 1...UInt64.max) }; refresh() } }
    @Published var packID: String? { didSet { if packID != oldValue { refresh() } } }
    @Published private(set) var results = [Sample]()
    @Published private(set) var version = 0
    @Published private(set) var tagCounts = [(String, Int)]()
    @Published private(set) var packs = [Pack]()
    @Published private(set) var counts = [String: Int]()
    @Published private(set) var progress: (Int, Int)?
    @Published private(set) var toast: String?
    @Published private(set) var user = UserData()
    @Published private(set) var sources = [Source]()
    /// 폴더를 한 번이라도 다 훑었는지
    @Published private(set) var ready = false
    @Published var selected: String?
    private(set) var all = [Sample](), likes = Set<String>()
    let player = Player(), library = Library()
    var scrollTo: ((Int) -> Void)?, focusList: (() -> Void)?, focusSearch: (() -> Void)?
    private var seed: UInt64 = 1, batching = false, bag = Set<AnyCancellable>(), toastID = 0
    private let userURL = Paths.home.appendingPathComponent("user.json")

    init() {
        if let d = try? Data(contentsOf: userURL) {
            if let u = try? JSONDecoder().decode(UserData.self, from: d) { user = u }
            else { try? d.write(to: Paths.home.appendingPathComponent("user.damaged.json")) }
        }
        L10n.lang = user.lang.flatMap(Lang.init) ?? .en; restoreCustomTags()
        likes = Set(user.likes); player.volume = user.volume; player.muted = user.muted; player.loop = user.loop
        library.onChange = { [weak self] a, n in self?.loaded(a, n) }
        library.onProgress = { [weak self] d, t in self?.progress = d < t ? (d, t) : nil }
        player.$volume.dropFirst().debounce(for: 0.4, scheduler: DispatchQueue.main).sink { [weak self] v in self?.user.volume = v; self?.saveUser() }.store(in: &bag)
        player.$muted.dropFirst().sink { [weak self] v in self?.user.muted = v; self?.saveUser() }.store(in: &bag)
        player.$loop.dropFirst().sink { [weak self] v in self?.user.loop = v; self?.saveUser() }.store(in: &bag)
        reloadSources()
    }
    func reloadSources() { sources = (Paths.defaultSources() + user.folders).filter { !user.hidden.contains($0.id) }; library.start(sources) }
    private func saveUser() {
        let e = JSONEncoder(); e.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes]
        if let d = try? e.encode(user) { try? d.write(to: userURL, options: .atomic) }
    }

    private func loaded(_ a: [Sample], _ new: [Sample]) {
        all = a; counts = Dictionary(grouping: a, by: { $0.source.id }).mapValues(\.count)
        if let e = user.edits, !e.isEmpty { for s in a where s.edit != e[s.path] { s.apply(e[s.path]) } }
        recount(); if !ready { ready = true }
        packs = Dictionary(grouping: a, by: \.packID).map { id, s in
            Pack(id: id, name: s[0].pack, vendor: s[0].vendor, source: s[0].source, count: s.count, latest: s.map(\.added).max() ?? .distantPast, dir: Self.packDir(s[0]))
        }.sorted { ($0.source.kind == .splice ? 0 : 1, $1.latest) < ($1.source.kind == .splice ? 0 : 1, $0.latest) }
        if let s = new.first(where: { $0.source.kind == .splice }) { show(L("%@ new from Splice: %@", new.filter { $0.source.kind == .splice }.count.formatted(), s.name)) }
        else if let s = new.first { show(L("New samples (%@): %@", new.count.formatted(), s.name)) }
        refresh()
    }
    private static func packDir(_ s: Sample) -> String {
        var u = URL(fileURLWithPath: s.path).deletingLastPathComponent(), last = u
        while u.path.count > s.source.path.count { last = u; if u.lastPathComponent.precomposedStringWithCanonicalMapping == s.pack { return u.path }; u.deleteLastPathComponent() }
        return last.path
    }
    func show(_ t: String) { toast = t; toastID += 1; let i = toastID; DispatchQueue.main.asyncAfter(deadline: .now() + 5) { if self.toastID == i { self.toast = nil } } }

    // MARK: 검색
    func batch(_ f: () -> Void) { batching = true; f(); batching = false; refresh() }
    func clearFilters() { batch { tags = []; keyRoot = nil; keyMinor = nil; bpmLo = nil; bpmHi = nil; kind = .any; packID = nil } }
    var filtered: Bool { !tags.isEmpty || keyRoot != nil || keyMinor != nil || bpmLo != nil || bpmHi != nil || kind != .any || packID != nil }

    private static func has(_ h: [UInt8], _ n: [UInt8]) -> Bool { h.withUnsafeBufferPointer { a in n.withUnsafeBufferPointer { b in memmem(a.baseAddress!, a.count, b.baseAddress!, b.count) != nil } } }
    /// 0 이름, 1 태그, 2 폴더·팩, nil 없음
    private static func score(_ s: Sample, _ t: [[UInt8]]) -> Int? {
        for n in t where has(s.hayName, n) { return 0 }
        for n in t where has(s.hayTags, n) { return 1 }
        for n in t where has(s.hayPath, n) { return 2 }
        return nil
    }
    func refresh() {
        if batching { return }
        var base = all
        switch place {
        case .all, .packs: break
        case .likes: base = base.filter { likes.contains($0.path) }
        case .recent: let cut = Date().addingTimeInterval(-60 * 86400); base = base.filter { $0.added > cut && ($0.source.kind == .splice || $0.source.kind == .folder) }
        case .source(let id): base = base.filter { $0.source.id == id }
        case .collection(let id): let p = Set(user.collections.first { $0.id == id }?.paths ?? []); base = base.filter { p.contains($0.path) }
        }
        if let p = packID { base = base.filter { $0.packID == p } }
        if kind != .any { base = base.filter { $0.isLoop == (kind == .loops) } }
        if !tags.isEmpty { base = base.filter { s in tags.allSatisfy { s.info.tags.contains($0) } } }
        if let r = keyRoot { base = base.filter { $0.info.root == r } }
        if let m = keyMinor { base = base.filter { $0.info.minor == m } }
        if bpmLo != nil || bpmHi != nil { let lo = bpmLo ?? 0, hi = bpmHi ?? 999; base = base.filter { $0.info.bpm.map { $0 >= lo && $0 <= hi } ?? false } }
        var ranked = base.map { ($0, 0) }
        for w in Tagger.queryWords(query) {
            // 단어 시작 일치 우선, 하나도 없으면 단어 중간도 허용
            let alt = [w] + (Tagger.synonyms[w] ?? [])
            var hit = [(Sample, Int)]()
            // 숫자와 키는 정확히 일치하는 것부터 (174 는 174 만, F#m 에 F#maj 가 섞이지 않게)
            if Int(w) != nil || Tagger.keyOf(w.prefix(1).uppercased() + w.dropFirst()).map({ $0.3 || $0.2 != nil }) == true {
                let exact = [Array((" " + w + " ").utf8)]; hit = ranked.compactMap { s, r in Self.score(s, exact).map { (s, r + $0) } }
            }
            let pre = alt.map { Array((" " + $0).utf8) }
            if hit.isEmpty { hit = ranked.compactMap { s, r in Self.score(s, pre).map { (s, r + $0) } } }
            if hit.isEmpty { let sub = alt.map { Array($0.utf8) }; hit = ranked.compactMap { s, r in Self.score(s, sub).map { (s, r + $0 + 3) } } }
            ranked = hit
        }
        let kindRank: [SourceKind: Int] = [.splice: 0, .folder: 1, .ableton: 2, .fl: 3]
        func name(_ a: Sample, _ b: Sample) -> Bool { a.stem.localizedStandardCompare(b.stem) == .orderedAscending }
        switch sort {
        case .relevance:
            let keyed = ranked.map { (s: $0.0, k: $0.1 * 10 + (kindRank[$0.0.source.kind] ?? 9)) }
            results = keyed.sorted { $0.k != $1.k ? $0.k < $1.k : $0.s.packID != $1.s.packID ? $0.s.packID < $1.s.packID : name($0.s, $1.s) }.map(\.s)
        case .recent: results = ranked.map(\.0).sorted { $0.added > $1.added }
        case .name: results = ranked.map(\.0).sorted(by: name)
        case .bpm: results = ranked.map(\.0).sorted { ($0.info.bpm ?? 9999) < ($1.info.bpm ?? 9999) }
        case .key: results = ranked.map(\.0).sorted { ($0.info.root ?? 99, $0.info.minor == true ? 1 : 0) < ($1.info.root ?? 99, $1.info.minor == true ? 1 : 0) }
        case .length: results = ranked.map(\.0).sorted { $0.duration < $1.duration }
        case .random:
            func h(_ s: Sample) -> UInt64 { s.path.utf8.reduce(seed) { ($0 ^ UInt64($1)) &* 1099511628211 } }
            results = ranked.map { ($0.0, h($0.0)) }.sorted { $0.1 < $1.1 }.map(\.0)
        }
        var c = [String: Int](); for s in results { for t in s.info.tags { c[t, default: 0] += 1 } }
        tagCounts = c.filter { !tags.contains($0.key) && $0.value < results.count }.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }.prefix(24).map { ($0.key, $0.value) }
        version += 1
    }
    /// 드롭다운에 표시할 태그별 전체 개수
    func total(_ tag: String) -> Int { totals[tag] ?? 0 }
    private var totals = [String: Int]()
    private func recount() { totals = [:]; for s in all { for t in s.info.tags { totals[t, default: 0] += 1 } } }

    // MARK: 태그·BPM·키 편집 (앱 데이터에만 저장, 샘플 파일은 그대로)
    struct Change { var add = Set<String>(), remove = Set<String>(), setBPM = false, bpm: Int?, setKey = false, key: String? }
    func edit(_ s: [Sample], _ c: Change) {
        var all = user.edits ?? [:]
        let remove = c.remove.union(c.remove.flatMap(Tagger.descendants))
        for x in s {
            var e = x.edit ?? Edit()
            if !c.add.isEmpty || !c.remove.isEmpty { let t = Tagger.complete(Set(x.info.tags).subtracting(remove).union(c.add)); e.tags = Set(t) == Set(x.auto.tags) ? nil : t }
            if c.setBPM { e.bpm = c.bpm == x.auto.bpm ? nil : c.bpm ?? 0 }
            if c.setKey { e.key = c.key == x.auto.key ? nil : c.key ?? "" }
            let v = e.isEmpty ? nil : e; all[x.path] = v; x.apply(v)
        }
        commit(all); show(s.count == 1 ? L("Saved") : L("Saved for %@ samples", s.count.formatted()))
    }
    func resetEdits(_ s: [Sample]) { var all = user.edits ?? [:]; for x in s { all[x.path] = nil; x.apply(nil) }; commit(all) }
    private func commit(_ e: [String: Edit]) {
        user.edits = e
        // 어느 샘플에도 붙어 있지 않은 직접 만든 태그는 정리합니다
        let used = Set(e.values.flatMap { $0.tags ?? [] }); user.tagParents = Tagger.custom.filter { used.contains($0.key) }; restoreCustomTags()
        tags = tags.filter { Tagger.byName[$0] != nil || Tagger.custom[$0] != nil }
        saveUser(); recount(); refresh()
    }
    func restoreCustomTags() { Tagger.custom = user.tagParents ?? [:] }

    // MARK: BPM 구간 후보
    static let defaultRanges = [[100, 115], [120, 130], [135, 145], [150, 160], [170, 178]]
    var bpmRanges: [[Int]] { user.bpmRanges ?? Self.defaultRanges }
    func addRange(_ a: Int, _ b: Int) { let r = [min(a, b), max(a, b)]; if !bpmRanges.contains(r) { user.bpmRanges = (bpmRanges + [r]).sorted { ($0[0], $0[1]) < ($1[0], $1[1]) }; saveUser() } }
    func removeRange(_ r: [Int]) { user.bpmRanges = bpmRanges.filter { $0 != r }; saveUser() }
    func resetRanges() { user.bpmRanges = nil; saveUser() }

    // MARK: 언어
    var lang: Lang { L10n.lang }
    static func samples(_ n: Int) -> String { n == 1 ? L("1 sample") : L("%@ samples", n.formatted()) }
    /// 목록 행의 실제 너비. 머리글을 같은 칸에 맞춥니다.
    @Published var rowWidth: CGFloat = 0
    var languageChanged: (() -> Void)?, openSettings: (() -> Void)?
    func setLang(_ l: Lang) { L10n.lang = l; user.lang = l.rawValue; saveUser(); version += 1; languageChanged?() }

    // MARK: 동작
    func openPack(_ id: String) { batch { place = .all; tags = []; query = ""; packID = id } }
    func toggleTag(_ t: String) { if tags.contains(t) { tags.remove(t) } else { tags.insert(t) } }
    func audition(_ s: Sample, from f: Double = 0) { selected = s.path; player.play(s, from: f) }
    /// 파형을 누른 자리부터 듣기
    func listen(_ s: Sample, from f: Double) { if player.current?.path == s.path, !player.failed { selected = s.path; player.seek(f) } else { audition(s, from: f) } }
    func press(_ s: Sample) { if player.current?.path == s.path { selected = s.path; player.toggle() } else { audition(s) } }
    func move(_ d: Int) {
        guard !results.isEmpty else { return }
        let i = results.firstIndex { $0.path == selected } ?? (d > 0 ? -1 : results.count)
        let n = max(0, min(results.count - 1, i + d)); audition(results[n]); scrollTo?(n)
    }
    func like(_ s: Sample) {
        if likes.remove(s.path) == nil { likes.insert(s.path); user.likes.append(s.path) } else { user.likes.removeAll { $0 == s.path } }
        saveUser(); if place == .likes { refresh() } else { version += 1 }
    }
    func newCollection(_ name: String, with s: [Sample] = []) { user.collections.append(.init(id: UUID().uuidString, name: name, paths: s.map(\.path))); saveUser() }
    func add(_ s: [Sample], to id: String) {
        guard let i = user.collections.firstIndex(where: { $0.id == id }) else { return }
        for x in s where !user.collections[i].paths.contains(x.path) { user.collections[i].paths.append(x.path) }
        saveUser(); show(L("Added to %@", user.collections[i].name))
    }
    func removeFromCollection(_ s: [Sample], _ id: String) {
        guard let i = user.collections.firstIndex(where: { $0.id == id }) else { return }
        let p = Set(s.map(\.path)); user.collections[i].paths.removeAll { p.contains($0) }; saveUser(); refresh()
    }
    func deleteCollection(_ id: String) { user.collections.removeAll { $0.id == id }; saveUser(); if place == .collection(id) { place = .all } }
    func pickFolder() {
        let p = NSOpenPanel(); p.canChooseDirectories = true; p.canChooseFiles = false; p.prompt = L("Add"); p.message = L("Choose a sample folder. Files are never moved or changed.")
        if p.runModal() == .OK, let u = p.url { addFolder(u) }
    }
    func addFolder(_ u: URL) {
        guard !sources.contains(where: { u.path == $0.path || u.path.hasPrefix($0.path + "/") }) else { show(L("This folder is already included")); return }
        user.folders.append(Source(id: UUID().uuidString, name: u.lastPathComponent, path: u.path, kind: .folder)); saveUser(); reloadSources()
    }
    /// 목록에서만 뺍니다. 디스크의 폴더는 그대로입니다.
    func hideSource(_ s: Source) {
        if user.folders.contains(where: { $0.id == s.id }) { user.folders.removeAll { $0.id == s.id } } else { user.hidden.append(s.id) }
        saveUser(); if place == .source(s.id) { place = .all }; reloadSources()
    }
    func restoreSources() { user.hidden = []; saveUser(); reloadSources() }
    /// DAW 로 끌어다 놓을 파일. 전용 압축 파일은 WAV 사본을 만들어 넘깁니다.
    func exportURL(_ s: Sample) -> URL {
        if s.portable { return URL(fileURLWithPath: s.path) }
        // 폴더 구조까지 유지해서 이름이 같은 다른 샘플과 섞이지 않게 합니다
        let rel = (String(s.path.dropFirst(s.source.path.count + 1)) as NSString).deletingPathExtension
        // 같은 폴더에 이름이 같고 형식만 다른 파일이 있으면 뒤에 형식을 붙여 구분합니다
        let mine = (s.path as NSString).pathExtension.lowercased(), stem = (s.path as NSString).deletingPathExtension, first = ["wav", "flac", "ogg"]
        let twins = AudioReader.exts.filter { $0 == mine || FileManager.default.fileExists(atPath: stem + "." + $0) }.sorted { (first.firstIndex(of: $0) ?? 9, $0) < (first.firstIndex(of: $1) ?? 9, $1) }
        let u = Paths.converted.appendingPathComponent(s.source.name).appendingPathComponent(rel + (twins.first == mine ? "" : " (\(mine))") + ".wav")
        if FileManager.default.fileExists(atPath: u.path) || AudioReader.convertToWav(s.path, to: u) { return u }
        return URL(fileURLWithPath: s.path)
    }
    func copyFiles(_ s: [Sample]) { let p = NSPasteboard.general; p.clearContents(); p.writeObjects(s.map { exportURL($0) as NSURL }); show(L("File copied")) }
    func reveal(_ s: Sample) { NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: s.path)]) }
}
