import Foundation
import CoreServices

enum SourceKind: String, Codable { case splice, folder, ableton, fl }
struct Source: Codable, Identifiable, Hashable {
    var id: String, name: String, path: String, kind: SourceKind
    var icon: String { switch kind { case .splice: "waveform.circle.fill"; case .folder: "folder.fill"; case .ableton: "square.grid.3x3.fill"; case .fl: "dial.medium.fill" } }
}

/// 직접 고친 값. nil 은 자동 값 그대로, bpm 0 과 key "" 는 지운 값입니다.
struct Edit: Codable, Equatable { var tags: [String]?, bpm: Int?, key: String?; var isEmpty: Bool { tags == nil && bpm == nil && key == nil } }

final class Sample {
    let path: String, source: Source, name: String, stem: String
    let pack: String, vendor: String?, packID: String, folder: String
    let added: Date, mtime: Double, size: Int64
    /// auto 는 이름에서 읽은 값, info 는 직접 고친 값을 얹은 최종 값(화면 스레드에서만 바꿈)
    let auto: Tagger.Info
    private(set) var info: Tagger.Info, edit: Edit?
    func apply(_ e: Edit?) {
        edit = e; var i = auto
        if let t = e?.tags { i.tags = t }
        if let b = e?.bpm { i.bpm = b == 0 ? nil : b }
        if let k = e?.key { let p = Tagger.keyOf(k); i.key = p?.0; i.root = p?.1; i.minor = p?.2 }
        info = i; hayTags = Self.tagHay(i)
    }
    private static func tagHay(_ i: Tagger.Info) -> [UInt8] {
        hay((i.tags + (i.key.map { [$0] } ?? []) + (i.bpm.map { ["\($0)", "\($0)bpm"] } ?? [])).joined(separator: " ") + (i.tags.contains("Drum & Bass") ? " dnb" : "") + (i.loop.map { $0 ? " loop" : " oneshot" } ?? ""))
    }
    /// 분석값은 화면 스레드에서만 바꿉니다
    private(set) var duration = 0.0, peaks = [UInt8](), analyzed = false, portable = true
    func apply(_ a: Analysis) { duration = a.d; peaks = [UInt8](a.p); portable = a.port; analyzed = true }
    /// 앱을 켜 둔 동안 새로 들어온 파일
    var fresh = false
    private(set) var hayName = [UInt8](), hayTags = [UInt8](), hayPath = [UInt8]()
    var isLoop: Bool {
        if let l = info.loop { return l }
        guard let b = info.bpm, duration > 0 else { return false }
        let beats = duration * Double(b) / 60
        return beats > 3.5 && abs(beats - beats.rounded()) < 0.06
    }
    init(path: String, source: Source, pack: String, vendor: String?, folders: [String], tagFolders: [String], added: Date, mtime: Double, size: Int64) {
        self.mtime = mtime; self.size = size
        self.path = path; self.source = source; self.pack = pack; self.vendor = vendor; self.added = added
        packID = source.id + "|" + (vendor ?? "") + "|" + pack
        name = (path as NSString).lastPathComponent.precomposedStringWithCanonicalMapping
        stem = (name as NSString).deletingPathExtension
        folder = folders.map { $0.replacingOccurrences(of: "_", with: " ").replacingOccurrences(of: "  +", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces) }.joined(separator: " › ")
        auto = Tagger.analyze(stem: stem, folders: tagFolders, pack: pack); info = auto
        hayName = Self.hay(stem)
        hayTags = Self.tagHay(auto)
        hayPath = Self.hay(([vendor ?? "", pack] + folders + [source.name]).joined(separator: " "))
    }
    /// " 단어 단어 " 형태. 앞 공백까지 맞춰 찾으면 단어 시작 일치가 됩니다.
    static func hay(_ s: String) -> [UInt8] {
        let f = s.replacingOccurrences(of: "'", with: "").folding(options: [.diacriticInsensitive, .widthInsensitive, .caseInsensitive], locale: nil).lowercased()
        return Array((" " + Tagger.tokens(s).joined(separator: " ") + " | " + f.map { $0.isLetter || $0.isNumber || $0 == "#" ? String($0) : " " }.joined() + " ").utf8)
    }
    var keyText: String { info.key ?? "" }
}

struct Analysis: Codable { var m: Double, s: Int64, d: Double, p: Data, ok: Bool, port: Bool }

enum Paths {
    static let home: URL = {
        let u = ProcessInfo.processInfo.environment["FETCHER_HOME"].map { URL(fileURLWithPath: $0) }
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Fetcher")
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true); return u
    }()
    static let converted: URL = ProcessInfo.processInfo.environment["FETCHER_HOME"].map { URL(fileURLWithPath: $0).appendingPathComponent("Converted") }
        ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Music/Fetcher/Converted WAV")
    static func defaultSources() -> [Source] {
        let h = NSHomeDirectory(), fm = FileManager.default
        // 다른 폴더는 사용자가 SOURCES 의 + 로 추가합니다
        var s = [Source(id: "splice", name: "Splice", path: ProcessInfo.processInfo.environment["FETCHER_SPLICE"] ?? h + "/Splice/sounds", kind: .splice)].filter { fm.fileExists(atPath: $0.path) }
        if ProcessInfo.processInfo.environment["FETCHER_ONLY_SPLICE"] != nil { return s }
        let apps = ((try? fm.contentsOfDirectory(atPath: "/Applications")) ?? []).sorted(by: >)
        if let a = apps.first(where: { $0.hasPrefix("Ableton Live") }) { s.append(Source(id: "ableton", name: "Ableton Live", path: "/Applications/\(a)/Contents/App-Resources/Core Library/Samples", kind: .ableton)) }
        if let f = apps.first(where: { $0.hasPrefix("FL Studio") }) { s.append(Source(id: "fl", name: "FL Studio", path: "/Applications/\(f)/Contents/Resources/FL/Data/Patches/Packs", kind: .fl)) }
        return s
    }
}

/// 폴더를 읽기만 합니다. 원본 샘플을 쓰거나 옮기거나 이름을 바꾸는 코드는 없습니다.
final class Library {
    static let exts: Set = ["wav", "aif", "aiff", "flac", "ogg", "mp3"]
    private let q = DispatchQueue(label: "fetcher.library", qos: .userInitiated)
    private var cache = [String: Analysis](), known = [String: [Sample]](), stream: FSEventStreamRef?, sources = [Source]()
    private var firstScan = Set<String>(), retries = [String: Int](), unsaved = 0
    private let cacheURL = Paths.home.appendingPathComponent("index.plist")
    var onChange: (([Sample], [Sample]) -> Void)?   // (전체, 새로 들어온 것)
    var onProgress: ((Int, Int) -> Void)?

    func start(_ s: [Source]) {
        q.async { [self] in
            if cache.isEmpty, let d = try? Data(contentsOf: cacheURL), let c = try? PropertyListDecoder().decode([String: Analysis].self, from: d) { cache = c }
            sources = s; known = known.filter { k, _ in s.contains { $0.id == k } }
            watch()
            for x in s { scan(x) }
            publish([]); analyze()
        }
    }

    // MARK: 스캔
    private func scan(_ src: Source) {
        let root = URL(fileURLWithPath: src.path).standardizedFileURL
        let keys: [URLResourceKey] = [.isRegularFileKey, .contentModificationDateKey, .fileSizeKey, .addedToDirectoryDateKey, .creationDateKey]
        let old = Dictionary((known[src.id] ?? []).map { ($0.path, $0) }, uniquingKeysWith: { a, _ in a })
        var out = [Sample]()
        guard let e = FileManager.default.enumerator(at: root, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles]) else { known[src.id] = []; return }
        let depth = root.pathComponents.count
        for case let u as URL in e where Self.exts.contains(u.pathExtension.lowercased()) {
            guard let v = try? u.resourceValues(forKeys: Set(keys)), v.isRegularFile == true, (v.fileSize ?? 0) > 44 else { continue }
            let comps = Array(u.standardizedFileURL.pathComponents.dropFirst(depth)), dirs = Array(comps.dropLast())
            if src.kind == .ableton, dirs.first == "Multisamples" { continue }
            let m = v.contentModificationDate?.timeIntervalSince1970 ?? 0, size = Int64(v.fileSize ?? 0)
            if let c = cache[u.path], c.m != m || c.s != size { cache[u.path] = nil }
            let s: Sample
            if let o = old[u.path], o.mtime == m, o.size == size { s = o } else {
                let p = Self.place(src, dirs)
                s = Sample(path: u.path, source: src, pack: p.pack, vendor: p.vendor, folders: p.folders, tagFolders: p.tagFolders,
                           added: v.addedToDirectoryDate ?? v.creationDate ?? .distantPast, mtime: m, size: size)
                s.fresh = old[u.path]?.fresh ?? firstScan.contains(src.id)
                if let h = cache[u.path] { s.apply(h) }   // 아직 화면에 넘기기 전이라 안전
            }
            out.append(s)
        }
        known[src.id] = out; firstScan.insert(src.id)
    }

    /// 경로에서 팩 이름, 제작사, 안쪽 폴더를 가려냅니다.
    static func place(_ src: Source, _ dirs: [String]) -> (pack: String, vendor: String?, folders: [String], tagFolders: [String]) {
        func clean(_ s: String) -> String { s.precomposedStringWithCanonicalMapping }
        switch src.kind {
        case .splice:
            var d = dirs.map(clean); if d.first == "packs" { d.removeFirst() }
            guard let pack = d.first else { return ("Splice", nil, [], []) }
            d.removeFirst()
            // 두 번째 폴더는 보통 "레이블_-_팩이름" 이라 태그 분석에서 뺍니다
            if let f = d.first {
                func w(_ s: String) -> Set<String> { Set(Tagger.tokens(s).filter { $0.count > 2 && Int($0) == nil }) }
                let a = w(pack), b = w(f), common = a.intersection(b).count
                if !Tagger.isCategory(f) && (f.contains("_-_") || f.lowercased().contains("sample_pack") || common * 2 >= max(1, min(a.count, b.count)) && common > 0) { d.removeFirst() }
                if let g = d.first, Tagger.tokens(g) == Tagger.tokens(pack) { d.removeFirst() }
            }
            return (pack, nil, d, d)
        case .ableton: return ("Ableton Core Library", nil, dirs.map(clean), dirs.map(clean))
        case .fl:
            let d = dirs.map(clean)
            if let i = d.firstIndex(of: "Kits"), i + 1 < d.count { return (d[i + 1].hasPrefix("Drum Kit") ? "FL " + d[i + 1] : d[i + 1], "FL Studio", d, Array(d.prefix(i)) + Array(d.dropFirst(i + 2))) }
            return ("FL Studio " + (d.first ?? "Packs"), "FL Studio", Array(d.dropFirst()), d)
        case .folder:
            let d = dirs.map(clean), root = (src.path as NSString).lastPathComponent
            guard let a = d.first, !Tagger.isCategory(a) else { return (root, nil, d, d) }
            if d.count >= 2, !Tagger.isCategory(d[1]) { let r = Array(d.dropFirst(2)); return (d[1], a, r, r) }
            let r = Array(d.dropFirst()); return (a, nil, r, r)
        }
    }

    // MARK: 분석 (길이와 파형)
    private func analyze() {
        let todo = known.values.flatMap { $0 }.filter { cache[$0.path] == nil }
        guard !todo.isEmpty else { save(); return }
        // 최근에 추가된 것부터
        let list = todo.sorted { $0.added > $1.added }, total = list.count
        var done = 0; let step = 240
        while done < total {
            let part = Array(list[done..<min(done + step, total)])
            var res = [Analysis?](repeating: nil, count: part.count)
            res.withUnsafeMutableBufferPointer { b in
                let p = UnsafeMutableBufferPointer(rebasing: b[...]); let box = UncheckedBox(p)
                DispatchQueue.concurrentPerform(iterations: part.count) { i in autoreleasepool { box.v[i] = Self.read(part[i].path) } }
            }
            var pend = false, ready = [(Sample, Analysis)]()
            for (i, s) in part.enumerated() {
                guard let a = res[i] else { continue }
                // 다운로드가 덜 끝난 파일은 잠시 뒤 다시 읽습니다
                if !a.ok, Date().timeIntervalSince1970 - a.m < 120, retries[s.path, default: 0] < 8 { retries[s.path, default: 0] += 1; pend = true; continue }
                cache[s.path] = a; unsaved += 1
                ready.append((s, a))
            }
            DispatchQueue.main.async { for (s, a) in ready { s.apply(a) } }
            if pend { q.asyncAfter(deadline: .now() + 1.5) { [self] in for x in sources { scan(x) }; publish([]); analyze() } }
            done += part.count
            let d = done; DispatchQueue.main.async { self.onProgress?(d, total) }
            publish([])
        }
        save()
    }
    private struct UncheckedBox: @unchecked Sendable { let v: UnsafeMutableBufferPointer<Analysis?>; init(_ v: UnsafeMutableBufferPointer<Analysis?>) { self.v = v } }
    static func read(_ path: String) -> Analysis? {
        guard let at = try? FileManager.default.attributesOfItem(atPath: path) else { return nil }
        let m = (at[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0, s = (at[.size] as? NSNumber)?.int64Value ?? 0
        guard let r = AudioReader(path: path), let b = r.decode(rate: r.sampleRate, maxSeconds: 900) else { return Analysis(m: m, s: s, d: 0, p: Data(), ok: false, port: true) }
        return Analysis(m: m, s: s, d: Double(b.frameLength) / r.sampleRate, p: Data(AudioReader.peaks(b, bins: 120)), ok: true, port: r.portable)
    }
    private func save() {
        guard unsaved > 0 else { return }; unsaved = 0
        let live = Set(known.values.flatMap { $0.map(\.path) })
        cache = cache.filter { live.contains($0.key) }
        let e = PropertyListEncoder(); e.outputFormat = .binary
        if let d = try? e.encode(cache) { try? d.write(to: cacheURL, options: .atomic) }
    }
    private func publish(_ new: [Sample]) {
        let all = sources.flatMap { (known[$0.id] ?? []).filter { cache[$0.path]?.ok ?? true } }
        DispatchQueue.main.async { self.onChange?(all, new) }
    }

    // MARK: 실시간 감시
    private func watch() {
        if let s = stream { FSEventStreamStop(s); FSEventStreamInvalidate(s); FSEventStreamRelease(s); stream = nil }
        var c = FSEventStreamContext(version: 0, info: Unmanaged.passUnretained(self).toOpaque(), retain: nil, release: nil, copyDescription: nil)
        let cb: FSEventStreamCallback = { _, info, n, paths, _, _ in
            let me = Unmanaged<Library>.fromOpaque(info!).takeUnretainedValue()
            let p = unsafeBitCast(paths, to: NSArray.self) as? [String] ?? []
            // .asd 처럼 샘플이 아닌 파일 변화는 무시
            let hit = p.filter { let e = ($0 as NSString).pathExtension.lowercased(); return e != "asd" && !$0.hasSuffix(".DS_Store") }
            if !hit.isEmpty { me.changed(hit) }
        }
        let flags = UInt32(kFSEventStreamCreateFlagUseCFTypes | kFSEventStreamCreateFlagFileEvents | kFSEventStreamCreateFlagWatchRoot)
        guard let s = FSEventStreamCreate(nil, cb, &c, sources.map(\.path) as CFArray, UInt64(kFSEventStreamEventIdSinceNow), 0.6, flags) else { return }
        FSEventStreamSetDispatchQueue(s, q); FSEventStreamStart(s); stream = s
    }
    private func changed(_ paths: [String]) {
        var fresh = [Sample](), any = false
        for s in sources {
            let real = URL(fileURLWithPath: s.path).resolvingSymlinksInPath().path
            guard paths.contains(where: { $0.hasPrefix(s.path) || $0.hasPrefix(real) || s.path.hasPrefix($0) || $0.hasPrefix("/private" + s.path) }) else { continue }
            let before = Set((known[s.id] ?? []).map(\.path)); scan(s); any = true
            fresh += (known[s.id] ?? []).filter { !before.contains($0.path) }
        }
        if any { publish(fresh); analyze() }
    }
}
