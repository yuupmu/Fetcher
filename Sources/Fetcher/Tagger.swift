import Foundation

struct TagDef { let name: String; let group: Group; let parent: String?; let words: [String]
    enum Group { case drums, bass, melodic, vocals, fx, genre, texture } }

enum Tagger {
    static let defs: [TagDef] = [
        // drums
        .init(name: "Drums", group: .drums, parent: nil, words: ["drum", "drums", "drumloop", "tops", "top loop", "top loops", "fpc"]),
        .init(name: "Kicks", group: .drums, parent: "Drums", words: ["kick", "kicks", "bass drum", "bd", "kik"]),
        .init(name: "Snares", group: .drums, parent: "Drums", words: ["snare", "snares", "snr", "sd"]),
        .init(name: "Claps", group: .drums, parent: "Drums", words: ["clap", "claps", "clp"]),
        .init(name: "Snaps", group: .drums, parent: "Drums", words: ["snap", "snaps", "fingersnap"]),
        .init(name: "Hats", group: .drums, parent: "Drums", words: ["hat", "hats", "hihat", "hihats", "hi hat", "hi hats", "hh", "ohh", "chh", "hatpd", "hatop", "hatcl"]),
        .init(name: "Open Hats", group: .drums, parent: "Hats", words: ["open hat", "open hats", "open hihat", "open hihats", "hihat open", "hat open", "ohh", "open hi hat"]),
        .init(name: "Closed Hats", group: .drums, parent: "Hats", words: ["closed hat", "closed hats", "closed hihat", "closed hihats", "hihat closed", "hat closed", "chh", "closed hi hat"]),
        .init(name: "Cymbals", group: .drums, parent: "Drums", words: ["cymbal", "cymbals", "splash", "china", "cym"]),
        .init(name: "Crashes", group: .drums, parent: "Cymbals", words: ["crash", "crashes"]),
        .init(name: "Rides", group: .drums, parent: "Cymbals", words: ["ride", "rides"]),
        .init(name: "Toms", group: .drums, parent: "Drums", words: ["tom", "toms", "tom n", "tom l", "tom h"]),
        .init(name: "Rims", group: .drums, parent: "Drums", words: ["rim", "rims", "rimshot", "sidestick", "side stick"]),
        .init(name: "Percussion", group: .drums, parent: "Drums", words: ["perc", "percs", "percussion", "conga", "congas", "bongo", "bongos", "cowbell", "triangle", "clave", "claves", "woodblock", "timbale", "timbales", "djembe", "tabla", "wood", "agogo", "guiro", "cabasa", "maracas"]),
        .init(name: "Shakers", group: .drums, parent: "Percussion", words: ["shaker", "shakers", "shake"]),
        .init(name: "Tambourine", group: .drums, parent: "Percussion", words: ["tambourine", "tamborine", "tamb"]),
        .init(name: "808s", group: .drums, parent: nil, words: ["808", "808s"]),
        .init(name: "Breaks", group: .drums, parent: "Drums", words: ["break", "breaks", "breakbeat", "breakbeats", "break beat", "break beats", "brk", "amen"]),
        .init(name: "Fills", group: .drums, parent: "Drums", words: ["fill", "fills", "drumfill", "drumfills"]),
        // bass
        .init(name: "Bass", group: .bass, parent: nil, words: ["bass", "basses", "bassline", "bs", "wobble", "growl", "donk", "wub"]),
        .init(name: "Reese", group: .bass, parent: "Bass", words: ["reese"]),
        .init(name: "Sub", group: .bass, parent: "Bass", words: ["sub", "subbass"]),
        // melodic
        .init(name: "Synth", group: .melodic, parent: nil, words: ["synth", "synths", "supersaw", "hypersaw", "saw"]),
        .init(name: "Leads", group: .melodic, parent: "Synth", words: ["lead", "leads", "ld"]),
        .init(name: "Pads", group: .melodic, parent: "Synth", words: ["pad", "pads", "pd"]),
        .init(name: "Plucks", group: .melodic, parent: "Synth", words: ["pluck", "plucks", "plucked", "pl"]),
        .init(name: "Arps", group: .melodic, parent: "Synth", words: ["arp", "arps", "arpeggio"]),
        .init(name: "Stabs", group: .melodic, parent: "Synth", words: ["stab", "stabs"]),
        .init(name: "Chords", group: .melodic, parent: nil, words: ["chord", "chords"]),
        .init(name: "Melody", group: .melodic, parent: nil, words: ["melody", "melodies", "melodic", "riff", "tonal", "musical", "music loop", "music loops"]),
        .init(name: "Keys", group: .melodic, parent: nil, words: ["keys", "rhodes", "organ", "clav", "epiano", "wurli", "electric piano", "keyboard", "piano", "grand"]),
        .init(name: "Piano", group: .melodic, parent: "Keys", words: ["piano", "pianos", "grand piano"]),
        .init(name: "Guitar", group: .melodic, parent: nil, words: ["guitar", "guitars", "gtr"]),
        .init(name: "Strings", group: .melodic, parent: nil, words: ["string", "strings", "violin", "cello", "viola", "orchestral", "orchestra"]),
        .init(name: "Brass", group: .melodic, parent: nil, words: ["brass", "horn", "horns", "trumpet", "sax", "saxophone", "trombone"]),
        .init(name: "Winds", group: .melodic, parent: nil, words: ["flute", "flutes", "woodwind", "woodwinds", "clarinet"]),
        .init(name: "Bells & Mallets", group: .melodic, parent: nil, words: ["bell", "bells", "mallet", "mallets", "kalimba", "marimba", "vibraphone", "glockenspiel", "harp"]),
        // vocals
        .init(name: "Vocals", group: .vocals, parent: nil, words: ["vocal", "vocals", "vox", "voc", "voice", "voices", "acapella", "acapellas", "choir", "choirs", "chr", "rap", "singing"]),
        .init(name: "Vocal Chops", group: .vocals, parent: "Vocals", words: ["vocal chop", "vocal chops", "vox chop"]),
        .init(name: "Chants & Shouts", group: .vocals, parent: "Vocals", words: ["chant", "chants", "shout", "shouts"]),
        .init(name: "Phrases", group: .vocals, parent: "Vocals", words: ["phrase", "phrases", "vocal hook", "vocal hype"]),
        // fx
        .init(name: "FX", group: .fx, parent: nil, words: ["fx", "sfx", "effect", "effects", "siren", "gun", "lazer", "laser", "blip", "sonar", "transition", "transitions"]),
        .init(name: "Risers", group: .fx, parent: "FX", words: ["riser", "risers", "uplifter", "uplifters", "uplift", "rise"]),
        .init(name: "Downlifters", group: .fx, parent: "FX", words: ["downlifter", "downlifters", "downer", "downers", "downsweep", "downsweeps", "down sweep"]),
        .init(name: "Sweeps", group: .fx, parent: "FX", words: ["sweep", "sweeps", "whoosh", "swish"]),
        .init(name: "Impacts", group: .fx, parent: "FX", words: ["impact", "impacts", "boom", "booms"]),
        .init(name: "Reverse", group: .fx, parent: "FX", words: ["reverse", "reversed", "rev swell", "swell", "swells"]),
        .init(name: "Buildups", group: .fx, parent: nil, words: ["buildup", "buildups", "build up", "build ups", "build", "builds"]),
        .init(name: "Glitch", group: .fx, parent: "FX", words: ["glitch", "glitches", "stutter"]),
        .init(name: "Noise", group: .texture, parent: "FX", words: ["noise", "vinyl", "static"]),
        .init(name: "Atmosphere", group: .texture, parent: "FX", words: ["atmosphere", "atmospheres", "atmos", "ambience", "drone", "texture", "textures", "rain", "soundscape", "foley"]),
        // genres
        .init(name: "Drum & Bass", group: .genre, parent: nil, words: ["dnb", "neurofunk", "jump up", "liquicity"]),
        .init(name: "Neurofunk", group: .genre, parent: "Drum & Bass", words: ["neurofunk"]),
        .init(name: "Liquid DnB", group: .genre, parent: "Drum & Bass", words: ["liquid", "liquicity"]),
        .init(name: "Jungle", group: .genre, parent: "Drum & Bass", words: ["jungle"]),
        .init(name: "Dubstep", group: .genre, parent: nil, words: ["dubstep", "riddim", "tearout"]),
        .init(name: "Trap", group: .genre, parent: nil, words: ["trap", "neurotrap"]),
        .init(name: "Drill", group: .genre, parent: nil, words: ["drill"]),
        .init(name: "Phonk", group: .genre, parent: nil, words: ["phonk"]),
        .init(name: "UK Garage", group: .genre, parent: nil, words: ["garage", "uk bass", "ukg"]),
        .init(name: "House", group: .genre, parent: nil, words: ["house"]),
        .init(name: "Future House", group: .genre, parent: "House", words: ["future house", "future nu disco house"]),
        .init(name: "Afro House", group: .genre, parent: "House", words: ["afro house"]),
        .init(name: "Tech House", group: .genre, parent: "House", words: ["tech house"]),
        .init(name: "Deep House", group: .genre, parent: "House", words: ["deep house", "organic deep"]),
        .init(name: "Slap House", group: .genre, parent: "House", words: ["slap house"]),
        .init(name: "Disco", group: .genre, parent: nil, words: ["disco"]),
        .init(name: "Techno", group: .genre, parent: nil, words: ["techno"]),
        .init(name: "Trance", group: .genre, parent: nil, words: ["trance"]),
        .init(name: "Hardstyle", group: .genre, parent: nil, words: ["hardstyle"]),
        .init(name: "Electro", group: .genre, parent: nil, words: ["electro"]),
        .init(name: "EDM", group: .genre, parent: nil, words: ["edm", "kshmr"]),
        .init(name: "Moombahton", group: .genre, parent: nil, words: ["moombahton", "moombah"]),
        .init(name: "Hip Hop", group: .genre, parent: nil, words: ["hip hop", "boombap", "lofi", "lo fi"]),
        .init(name: "Pop", group: .genre, parent: nil, words: ["pop"]),
        .init(name: "Ambient", group: .genre, parent: nil, words: ["ambient"]),
    ]
    static let byName = Dictionary(uniqueKeysWithValues: defs.map { ($0.name, $0) })
    private static let wordMap: [String: [TagDef]] = {
        var m = [String: [TagDef]]()
        for d in defs { for w in d.words { m[w, default: []].append(d) } }
        return m
    }()
    /// 외래어 k 가 다른 태그의 영어 단어(또는 그 앞부분)와 같은지
    static func clashes(_ k: String, with tag: String?) -> Bool {
        if wordMap[k] != nil { return true }
        guard k.allSatisfy(\.isASCII) else { return false }
        return wordMap.contains { w, d in w.hasPrefix(k) && !d.contains { $0.name == tag } }
    }

    // MARK: 태그 트리
    /// 직접 만든 태그 → 상위 태그("" 이면 최상위). 화면 스레드에서만 씁니다.
    static var custom = [String: String]()
    static var allNames: [String] { defs.map(\.name) + custom.keys.sorted() }
    static func parent(_ t: String) -> String? { byName[t]?.parent ?? custom[t].flatMap { $0.isEmpty ? nil : $0 } }
    static func children(_ t: String?) -> [String] { allNames.filter { parent($0) == t } }
    static func ancestors(_ t: String) -> [String] { var o = [String](), c = t; while let p = parent(c), p != t, !o.contains(p) { o.append(p); c = p }; return o }
    static func descendants(_ t: String) -> [String] { allNames.filter { ancestors($0).contains(t) } }
    static func isGenre(_ t: String) -> Bool { byName[ancestors(t).last ?? t]?.group == .genre }
    /// 상위 태그까지 채우고 보기 좋은 순서로 정렬
    static func complete(_ t: Set<String>) -> [String] { t.union(t.flatMap(ancestors)).sorted { (rank($0), $0) < (rank($1), $1) } }
    /// 입력한 글자가 가리키는 기존 태그. "snare", "스네어", "スネア" → Snares
    static func canonical(_ s: String) -> String? {
        let k = Words.norm(s); guard !k.isEmpty else { return nil }; _ = Words.search
        if let n = allNames.first(where: { Words.norm($0) == k || Words.norm(Words.label($0)) == k }) { return n }
        if let d = wordMap[tokens(s).joined(separator: " ")]?.max(by: { ancestors($0.name).count < ancestors($1.name).count }) { return d.name }
        return Words.tagOf[k]
    }
    static func suggests(_ t: String, _ typed: String) -> Bool {
        let k = Words.norm(typed); if k.isEmpty { return true }
        return Words.norm(t).contains(k) || Words.norm(Words.label(t)).contains(k) || canonical(typed) == t || (byName[t]?.words.contains { $0.hasPrefix(k) } ?? false)
    }

    /// 검색 동의어. 한글로 쳐도 찾을 수 있습니다.
    static let synonyms: [String: [String]] = {
        var m = Words.search
        for (k, v) in base { let n = Words.norm(k); m[k.contains("&") ? k : n] = (m[n] ?? []) + v.filter { !(m[n] ?? []).contains($0) } }
        return m
    }()
    private static let base: [String: [String]] = [
        "킥": ["kick"], "스네어": ["snare"], "클랩": ["clap"], "박수": ["clap"], "스냅": ["snap"], "하이햇": ["hats"], "햇": ["hats"], "하이햇오픈": ["open hats"],
        "심벌": ["cymbals"], "크래시": ["crash"], "크래쉬": ["crash"], "라이드": ["ride"], "탐": ["toms"], "림": ["rims"], "퍼커션": ["percussion"], "쉐이커": ["shakers"], "셰이커": ["shakers"],
        "탬버린": ["tambourine"], "드럼": ["drums"], "필인": ["fills"], "필": ["fills"], "브레이크": ["breaks"], "베이스": ["bass"], "리스": ["reese"], "서브": ["sub"],
        "신스": ["synth"], "리드": ["leads"], "패드": ["pads"], "플럭": ["plucks"], "아르페지오": ["arps"], "스탭": ["stabs"], "코드": ["chords"], "멜로디": ["melody"],
        "피아노": ["piano"], "건반": ["keys"], "기타": ["guitar"], "스트링": ["strings"], "브라스": ["brass"], "플루트": ["flute"], "벨": ["bell"],
        "보컬": ["vocals"], "목소리": ["vocals"], "챈트": ["chants"], "합창": ["choir"], "효과음": ["fx"], "라이저": ["risers"], "업리프터": ["risers"], "다운리프터": ["downlifters"], "스윕": ["sweeps"],
        "임팩트": ["impacts"], "리버스": ["reverse"], "빌드업": ["buildups"], "글리치": ["glitch"], "노이즈": ["noise"], "분위기": ["atmosphere"], "앰비언트": ["ambient", "atmosphere"],
        "드럼앤베이스": ["dnb"], "디앤비": ["dnb"], "뉴로펑크": ["neurofunk"], "정글": ["jungle"], "덥스텝": ["dubstep"], "트랩": ["trap"], "드릴": ["drill"], "퐁크": ["phonk"], "펑크": ["phonk", "neurofunk"], "개러지": ["garage"],
        "하우스": ["house"], "디스코": ["disco"], "테크노": ["techno"], "트랜스": ["trance"], "하드스타일": ["hardstyle"], "힙합": ["hip hop"], "루프": ["loop"], "원샷": ["oneshot"], "오픈": ["open"], "클로즈": ["closed"], "클로즈드": ["closed"], "딥하우스": ["deep house"], "붐뱁": ["boombap"],
        "hat": ["hats"], "hihat": ["hats"], "hihats": ["hats"], "d&b": ["dnb"], "drumandbass": ["dnb"], "perc": ["percussion"], "vox": ["vocals"], "oneshots": ["oneshot"], "boombap": ["hip hop"], "uplifter": ["risers"], "atmos": ["atmosphere"],
    ]

    /// 소문자 단어로 쪼갭니다. CamelCase, 글자/숫자 경계, 기호에서 자릅니다.
    static func tokens(_ s: String) -> [String] {
        var out = [String](), cur = "", prev: Character? = nil
        func flush() { if !cur.isEmpty { out.append(cur.lowercased()); cur = "" } }
        let c = Array(s.replacingOccurrences(of: "&", with: " & "))
        for (i, ch) in c.enumerated() {
            if ch == "'" || ch == "’" { continue }
            guard ch.isLetter || ch.isNumber else { flush(); if ch == "&" { out.append("&") }; prev = nil; continue }
            if let p = prev {
                let next = i + 1 < c.count ? c[i + 1] : nil
                if p.isNumber != ch.isNumber { flush() }
                else if p.isLowercase && ch.isUppercase { flush() }
                else if p.isUppercase, ch.isUppercase, let n = next, n.isLowercase, cur.count >= 2 { flush() }
            }
            cur.append(ch); prev = ch
        }
        flush()
        return fold(out)
    }
    /// 검색어도 샘플 이름과 같은 규칙으로 쪼갭니다. "Vol.2" → vol 2, "drum & bass" → dnb
    static func queryWords(_ q: String) -> [String] {
        let raw = q.precomposedStringWithCompatibilityMapping.folding(options: [.diacriticInsensitive, .widthInsensitive], locale: nil).lowercased().replacingOccurrences(of: "&", with: " & ")
        let t = raw.replacingOccurrences(of: "'", with: "").map { $0.isLetter || $0.isNumber || $0 == "#" || $0 == "&" ? String($0) : " " }.joined().split(separator: " ").map(String.init)
        // 두세 단어짜리 외래어("caisse claire")는 한 단어로 묶습니다
        var g = [String](), k = 0
        while k < t.count {
            if let n = [3, 2].first(where: { k + $0 <= t.count && synonyms[t[k..<k + $0].joined(separator: " ")] != nil }) { g.append(t[k..<k + n].joined(separator: " ")); k += n } else { g.append(t[k]); k += 1 }
        }
        var o = [String](), i = 0
        for w in fold(g) { o += split(w) }
        while i + 1 < o.count { if o[i] == "one", o[i + 1].hasPrefix("shot") { o[i] = "oneshot"; o.remove(at: i + 1) }; i += 1 }
        return o
    }
    /// 띄어 쓰지 않은 한글·일본어·중국어 검색어를 아는 단어로 나눕니다. "ベースループ" → ベース ループ. 다 나누지 못하면 그대로 둡니다.
    private static func split(_ w: String) -> [String] {
        func wide(_ c: Character) -> Bool { c.unicodeScalars.contains { $0.value > 0x2FF } }
        guard w.contains(where: wide), !w.contains(" "), synonyms[w] == nil, !custom.keys.contains(where: { Words.norm($0).contains(w) }) else { return [w] }
        var runs = [String](), last: Bool?
        for c in w { if wide(c) == last { runs[runs.count - 1].append(c) } else { runs.append(String(c)); last = wide(c) } }
        func cut(_ s: Substring) -> [String]? {
            if s.isEmpty { return [] }
            for n in stride(from: s.count, to: 0, by: -1) { let p = String(s.prefix(n)); if synonyms[p] != nil, let r = cut(s.dropFirst(n)) { return [p] + r } }
            return nil
        }
        var o = [String]()
        for r in runs { if wide(r.first!) { guard let c = cut(r[...]) else { return [w] }; o += c } else { o.append(r) } }
        return o
    }
    /// drum & bass / d&b / drum n bass 를 dnb 한 단어로 모읍니다. ("bass" 태그가 잘못 붙는 것 방지)
    private static func fold(_ t: [String]) -> [String] {
        var o = [String](), i = 0
        while i < t.count {
            let a = t[i], b = i + 1 < t.count ? t[i + 1] : "", c = i + 2 < t.count ? t[i + 2] : ""
            if (a == "drum" || a == "drums"), ["&", "n", "and"].contains(b), c == "bass" { o.append("dnb"); i += 3; continue }
            if a == "drum", b == "bass" { o.append("dnb"); i += 2; continue }
            if a == "boom", b == "bap" { o.append("boombap"); i += 2; continue }
            if a == "d", ["&", "n"].contains(b), c == "b" { o.append("dnb"); i += 3; continue }
            if a == "dn", b == "b" { o.append("dnb"); i += 2; continue }
            if a == "s", let l = o.last, l == "808" || l == "909" { i += 1; continue }
            if a != "&" { o.append(a) }
            i += 1
        }
        return o
    }
    static func match(_ t: [String]) -> [TagDef] {
        var r = [TagDef]()
        for i in t.indices { for n in 1...4 where i + n <= t.count { if let d = wordMap[t[i..<i + n].joined(separator: " ")] { r += d } } }
        return r
    }
    static func isCategory(_ folder: String) -> Bool {
        let t = tokens(folder).filter { Int($0) == nil }
        let extra: Set = ["loop", "loops", "one", "shot", "shots", "oneshot", "oneshots", "misc", "sounds", "samples", "wav", "wavs", "kit", "kits", "instruments", "instrument", "and", "full", "closed", "open", "bonus", "bonuses", "rendered", "preview", "loose", "hits", "hit", "various"]
        return !t.isEmpty && t.allSatisfy { extra.contains($0) || wordMap[$0] != nil }
    }

    struct Info { var tags: [String]; var bpm: Int?; var key: String?; var root: Int?; var minor: Bool?; var loop: Bool? }

    static func analyze(stem: String, folders: [String], pack: String) -> Info {
        let ft = tokens(stem), dirs = folders.map(tokens)
        var folderTags = dirs.flatMap(match), fileTags = match(ft)
        let genre = (match(tokens(pack)) + folderTags + fileTags).filter { $0.group == .genre }
        // 두 글자 약어는 프리셋식 이름(LD-, BS-)의 맨 앞에서만 인정
        let abbr: Set = ["bs", "ld", "pd", "pl", "bd", "sd"]
        fileTags = fileTags.filter { d in d.words.contains { !abbr.contains($0) && contains(ft, $0) } || (ft.first.map { abbr.contains($0) && d.words.contains($0) } ?? false) }
        let dirText = dirs.flatMap { $0 }
        folderTags = folderTags.filter { d in d.group != .genre && d.words.contains { !abbr.contains($0) && contains(dirText, $0) } }; fileTags = fileTags.filter { $0.group != .genre }
        let groups = Set(folderTags.map(\.group))
        if groups.contains(.vocals) { fileTags = fileTags.filter { $0.group == .vocals } }
        else if !groups.isEmpty {
            if !groups.contains(.drums) { fileTags = fileTags.filter { $0.group != .drums || $0.name == "808s" && groups.contains(.bass) } }
            if groups.isSubset(of: [.fx, .texture]) { fileTags = fileTags.filter { [.fx, .texture, .vocals].contains($0.group) } }
            if groups.isSubset(of: [.bass, .melodic]) { fileTags = fileTags.filter { [.bass, .melodic].contains($0.group) || $0.name == "808s" } }
            if groups == [.drums] { fileTags = fileTags.filter { $0.group == .drums || $0.group == .fx && $0.name == "Buildups" } }
        }
        var tags = [String]()
        func add(_ d: TagDef) { if let p = d.parent, let q = byName[p] { add(q) }; if !tags.contains(d.name) { tags.append(d.name) } }
        (folderTags + fileTags).forEach(add); genre.forEach(add)
        // 세부 태그가 먼저 보이도록
        tags.sort { rank($0) < rank($1) }

        func kind(_ t: [String]) -> Bool? {
            let s = " " + t.joined(separator: " ") + " "
            if ["one shot", "one shots", "oneshot", "oneshots", "chop shot"].contains(where: { s.contains(" \($0) ") }) { return false }
            if ["loop", "loops", "drumloop", "breaks", "brk"].contains(where: { s.contains(" \($0) ") }) { return true }
            return nil
        }
        let loop = kind(ft) ?? dirs.reversed().lazy.compactMap(kind).first
        var bpm = parseBPM(stem, loop: loop == true)
        if bpm == nil, loop != false { bpm = folders.reversed().lazy.compactMap { explicitBPM($0) ?? Int($0).flatMap { (60...200).contains($0) ? $0 : nil } }.first }
        var k = parseKey(stem)
        let tonal = !tags.contains("Drums") && !tags.contains("FX")
        if k == nil, tonal { k = folders.reversed().lazy.compactMap { folderKey($0) }.first }
        return Info(tags: tags, bpm: bpm, key: k?.0, root: k?.1, minor: k?.2, loop: loop)
    }
    private static func contains(_ t: [String], _ w: String) -> Bool { (" " + t.joined(separator: " ") + " ").contains(" \(w) ") }
    static func rank(_ n: String) -> Int {
        guard let d = byName[n] else { return -1 }   // 직접 만든 태그를 맨 앞에
        if d.group == .genre { return 5 }
        return d.parent == nil ? 2 : (d.parent == "Hats" || d.parent == "Cymbals" || d.parent == "Percussion" ? 0 : 1)
    }

    // MARK: BPM
    private static let reBPM = try! NSRegularExpression(pattern: #"(?:^|[^0-9])(\d{2,3})(?:\.\d+)?[ _-]?bpm|bpm[ _-]?(\d{2,3})(?!\d)"#, options: .caseInsensitive)
    static func explicitBPM(_ s: String) -> Int? {
        let n = s as NSString
        guard let m = reBPM.firstMatch(in: s, range: NSRange(location: 0, length: n.length)) else { return nil }
        for i in 1...2 where m.range(at: i).location != NSNotFound { if let v = Int(n.substring(with: m.range(at: i))), (50...220).contains(v) { return v } }
        return nil
    }
    static func parseBPM(_ s: String, loop: Bool) -> Int? {
        if let v = explicitBPM(s) { return v }
        guard s.contains("_") else { return nil }
        let p = s.split(whereSeparator: { "_ -".contains($0) }).map(String.init)
        for (i, x) in p.enumerated() where i > 0 && i < p.count - 1 {
            if let v = Int(x), (60...200).contains(v), String(v) == x, v >= 100 || loop || i <= 2 { return v }
            if loop, let r = x.range(of: #"^[a-z]{2,5}(1\d\d)$"#, options: .regularExpression), let v = Int(x[r].suffix(3)), v <= 200 { return v }
        }
        if loop, let l = p.last, let v = Int(l), (110...180).contains(v), p.count > 2 { return v }
        return nil
    }

    // MARK: Key
    private static let reKey = try! NSRegularExpression(pattern: #"^([A-G])(#|b|♯|♭)?[ ]?(major|minor|maj|min|m|M)?$"#)
    private static let reNote = try! NSRegularExpression(pattern: #"^([A-G])(#|b)?(-?\d)(?:ogg|OGG)?$"#)
    static func keyOf(_ x: String) -> (String, Int, Bool?, Bool)? {
        let n = x as NSString, r = NSRange(location: 0, length: n.length)
        guard let m = reKey.firstMatch(in: x, range: r) else { return nil }
        func g(_ i: Int) -> String { m.range(at: i).location == NSNotFound ? "" : n.substring(with: m.range(at: i)) }
        let q = g(3), minor: Bool? = q.isEmpty ? nil : ["min", "minor", "m"].contains(q)
        let note = g(1) + (g(2) == "♯" ? "#" : g(2) == "♭" ? "b" : g(2))
        guard let root = pitch(note) else { return nil }
        return (note + (minor == nil ? "" : minor! ? "m" : " maj"), root, minor, !g(2).isEmpty || q.count > 1)
    }
    static func pitch(_ s: String) -> Int? {
        guard let f = s.first, let b = ["C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11][String(f)] else { return nil }
        return (b + (s.hasSuffix("#") ? 1 : s.count > 1 && s.hasSuffix("b") ? 11 : 0)) % 12
    }
    static func parseKey(_ s: String) -> (String, Int, Bool?)? {
        if s.range(of: #"\w ?- "#, options: .regularExpression) != nil, !s.contains("_") {
            // "이름 - 140bpm - Dm" 형식: 한 칸 전체가 키일 때만
            let seg = s.replacingOccurrences(of: #" ?- "#, with: "\u{1}", options: .regularExpression).split(separator: "\u{1}").map { $0.trimmingCharacters(in: .whitespaces) }
            for x in seg.dropFirst().reversed() { if let k = keyOf(x) { return (k.0, k.1, k.2) } }
            return nil
        }
        let code = s.contains("_"), p = s.split(whereSeparator: { "_ -()[]".contains($0) }).map(String.init)
        guard p.count > 1 else { return nil }
        for i in stride(from: p.count - 1, to: 0, by: -1) {
            guard let k = keyOf(p[i]) else { continue }
            let last = i == p.count - 1 || p[(i + 1)...].allSatisfy { Int($0) != nil || $0.lowercased().hasSuffix("bpm") || $0.lowercased() == "loop" }
            let nextToBPM = Int(p[i - 1]).map { (60...200).contains($0) } ?? false
            if k.3 && (code || last) || last || (code && (nextToBPM || k.2 != nil)) { return (k.0, k.1, k.2) }
        }
        let l = p.last! as NSString
        if let m = reNote.firstMatch(in: p.last!, range: NSRange(location: 0, length: l.length)) {
            let note = l.substring(with: m.range(at: 1)) + (m.range(at: 2).location == NSNotFound ? "" : l.substring(with: m.range(at: 2)))
            let t = match(tokens(s))
            if let r = pitch(note), !t.contains(where: { $0.group == .drums }) { return (note, r, nil) }
        }
        return nil
    }
    private static func folderKey(_ s: String) -> (String, Int, Bool?)? {
        for x in s.split(whereSeparator: { "_ -()[]".contains($0) }).map(String.init).reversed() { if let k = keyOf(x), k.3 || k.2 != nil { return (k.0, k.1, k.2) } }
        return nil
    }
}
