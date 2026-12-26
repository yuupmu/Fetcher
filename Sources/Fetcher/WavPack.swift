import Foundation

/// WavPack(.wv) 을 메모리 안의 WAV 로 풉니다. macOS 는 이 형식을 읽지 못합니다.
/// 블록마다 들어 있는 검산값(CRC)까지 맞아야 돌려주므로, 잘못 읽은 소리가 나오는 일은 없습니다.
/// 스테레오까지만 읽고(다채널은 앞 두 채널), DSD 는 지원하지 않습니다.
enum WavPack {
    private static let expT = (0..<256).map { Int32(((pow(2, Double($0) / 256) - 1) * 256).rounded()) }
    private static let logT = (0..<256).map { Int32((log2(1 + Double($0) / 256) * 256).rounded()) }
    private static let rates = [6000, 8000, 9600, 11025, 12000, 16000, 22050, 24000, 32000, 44100, 48000, 64000, 88200, 96000, 192000]

    private static func exp2s(_ v: Int32) -> Int32 {
        if v < 0 { return 0 &- exp2s(0 &- v) }
        let x = expT[Int(v & 0xff)] | 0x100, e = v >> 8
        return e <= 9 ? x >> (9 - e) : e < 40 ? x << (e - 9) : 0
    }
    private static func bits(_ v: UInt32) -> Int { 32 - v.leadingZeroBitCount }
    private static func log2w(_ a: UInt32) -> Int32 {
        let v = a &+ (a >> 9), n = bits(v)
        return Int32(n << 8) + logT[Int((v < 256 ? v << UInt32(9 - n) : v >> UInt32(n - 9)) & 0xff)]
    }

    /// 낮은 비트부터 읽습니다
    private struct Bits {
        var p: UnsafePointer<UInt8>, end: UnsafePointer<UInt8>, sr: UInt64 = 0, n = 0, over = 0
        init(_ b: UnsafeBufferPointer<UInt8>) { p = b.baseAddress!; end = p + b.count }
        mutating func fill(_ k: Int) { while n < k { if p < end { sr |= UInt64(p.pointee) << UInt64(n); p += 1 } else { over += 1 }; n += 8 } }
        mutating func bit() -> Bool { if n == 0 { fill(1) }; let b = sr & 1 == 1; sr >>= 1; n -= 1; return b }
        mutating func get(_ k: Int) -> UInt32 { guard k > 0 else { return 0 }; fill(k); let v = UInt32(truncatingIfNeeded: sr & ((1 << UInt64(k)) - 1)); sr >>= UInt64(k); n -= k; return v }
        /// 1 의 개수로 자릿수를 적은 수
        mutating func gamma() -> UInt32? { var c = 0; while c < 33, bit() { c += 1 }; if c == 33 { return nil }; return c < 2 ? UInt32(c) : get(c - 1) | 1 << UInt32(c - 1) }
    }
    private struct Chan { var m0: UInt32 = 0, m1: UInt32 = 0, m2: UInt32 = 0, slow: Int32 = 0, limit: UInt32 = 0 }
    private struct Pass { var term = 0, delta: Int32 = 0, wa: Int32 = 0, wb: Int32 = 0, a = [Int32](repeating: 0, count: 8), b = [Int32](repeating: 0, count: 8) }

    /// 한 블록에서 나온 소리를 Int32 로 적습니다(정수면 값 그대로, 실수면 비트 모양)
    private struct Words {
        var bs: Bits, c0: Chan, c1: Chan, zeros: UInt32 = 0, holdZero = false, holdOne = false
        let mono: Bool, hybrid: Bool, byRate: Bool, balance: Bool; var acc = [Int32](repeating: 0, count: 2), step = [Int32](repeating: 0, count: 2)

        private mutating func limits() {
            func lim(_ slow: Int32, _ r: Int32) -> UInt32 { let s = (slow &+ 128) >> 8; return s - r > -0x100 ? UInt32(bitPattern: exp2s(s - r + 0x100)) : 0 }
            acc[0] = acc[0] &+ step[0]; var r0 = acc[0] >> 16
            if mono { c0.limit = byRate ? lim(c0.slow, r0) : UInt32(bitPattern: exp2s(r0)); return }
            acc[1] = acc[1] &+ step[1]; var r1 = acc[1] >> 16
            guard byRate else { c0.limit = UInt32(bitPattern: exp2s(r0)); c1.limit = UInt32(bitPattern: exp2s(r1)); return }
            if balance {
                let b = (((c1.slow &+ 128) >> 8) - ((c0.slow &+ 128) >> 8) + r1 + 1) >> 1
                if b > r0 { r1 = r0 * 2; r0 = 0 } else if -b > r0 { r0 *= 2; r1 = 0 } else { r1 = r0 + b; r0 -= b }
            }
            c0.limit = lim(c0.slow, r0); c1.limit = lim(c1.slow, r1)
        }
        mutating func next(_ second: Bool) -> Int32? {
            if c0.m0 & ~1 == 0, !holdZero, !holdOne, c1.m0 & ~1 == 0 {
                func calm(_ c: inout Chan) { c.slow = c.slow &- ((c.slow &+ 128) >> 8) }
                if zeros > 0 { zeros -= 1; if zeros > 0 { if second { calm(&c1) } else { calm(&c0) }; return 0 } }
                else {
                    guard let z = bs.gamma() else { return nil }; zeros = z
                    if z > 0 { if second { calm(&c1) } else { calm(&c0) }; c0.m0 = 0; c0.m1 = 0; c0.m2 = 0; c1.m0 = 0; c1.m1 = 0; c1.m2 = 0; return 0 }
                }
            }
            var ones: UInt32 = 0
            if holdZero { holdZero = false } else {
                while ones < 17, bs.bit() { ones += 1 }
                if ones == 17 { return nil }
                if ones == 16 { guard let g = bs.gamma() else { return nil }; ones = g &+ 16 }
                let odd = ones & 1 == 1; ones = holdOne ? (ones >> 1) + 1 : ones >> 1
                holdOne = odd; holdZero = !odd
            }
            if hybrid, !second { limits() }
            var c = second ? c1 : c0; let v = value(&c, ones); if second { c1 = c } else { c0 = c }; return v
        }
        private mutating func value(_ c: inout Chan, _ ones: UInt32) -> Int32 {
            func med(_ m: UInt32) -> UInt32 { (m >> 4) &+ 1 }
            var low: UInt32 = 0, high: UInt32
            if ones == 0 { high = med(c.m0) &- 1; c.m0 = c.m0 &- ((c.m0 &+ 126) / 128) &* 2 } else {
                low = med(c.m0); c.m0 = c.m0 &+ ((c.m0 &+ 128) / 128) &* 5
                if ones == 1 { high = low &+ med(c.m1) &- 1; c.m1 = c.m1 &- ((c.m1 &+ 62) / 64) &* 2 } else {
                    low = low &+ med(c.m1); c.m1 = c.m1 &+ ((c.m1 &+ 64) / 64) &* 5
                    if ones == 2 { high = low &+ med(c.m2) &- 1; c.m2 = c.m2 &- ((c.m2 &+ 30) / 32) &* 2 }
                    else { low = low &+ (ones &- 2) &* med(c.m2); high = low &+ med(c.m2) &- 1; c.m2 = c.m2 &+ ((c.m2 &+ 32) / 32) &* 5 }
                }
            }
            low &= 0x7fffffff; high &= 0x7fffffff; if low > high { high = low }
            var mid = (high &+ low &+ 1) >> 1
            if c.limit == 0 {
                let top = high - low, n = WavPack.bits(top)
                if n == 0 { mid = low } else {
                    let extra = UInt32(truncatingIfNeeded: (UInt64(1) << UInt64(n)) - UInt64(top) - 1); var v = bs.get(n - 1)
                    if v >= extra { v = (v << 1) &- extra; if bs.bit() { v = v &+ 1 } }
                    mid = v &+ low
                }
            } else {
                while high > low, high - low > c.limit { if bs.bit() { low = mid; mid = (high &+ low &+ 1) >> 1 } else { high = mid &- 1; mid = (high &+ low &+ 1) >> 1 } }
            }
            let neg = bs.bit()
            if byRate { c.slow = c.slow &- ((c.slow &+ 128) >> 8); c.slow = c.slow &+ log2w(mid) }
            let v = Int32(bitPattern: mid); return neg ? ~v : v
        }
    }

    private static func weigh(_ w: Int32, _ s: Int32) -> Int32 { Int32(truncatingIfNeeded: (Int64(w) * Int64(s) + 512) >> 10) }
    private static func learn(_ w: inout Int32, _ d: Int32, _ s: Int32, _ r: Int32) { if s != 0, r != 0 { w = (s ^ r) < 0 ? w &- d : w &+ d } }
    private static func learnClip(_ w: inout Int32, _ d: Int32, _ s: Int32, _ r: Int32) { if s != 0, r != 0 { w = (s ^ r) < 0 ? max(-1024, w - d) : min(1024, w + d) } }

    private static func undo(_ p: inout Pass, _ x: UnsafeMutableBufferPointer<Int32>, mono: Bool) {
        let n = x.count, d = p.delta; var wa = p.wa, wb = p.wb, i = 0
        p.a.withUnsafeMutableBufferPointer { a in p.b.withUnsafeMutableBufferPointer { b in
            func one(_ h: UnsafeMutableBufferPointer<Int32>, _ w: inout Int32, _ i: Int, _ m: Int) {
                let s: Int32
                switch p.term {
                case 17: s = 2 &* h[0] &- h[1]; h[1] = h[0]
                case 18: s = h[0] &+ ((h[0] &- h[1]) >> 1); h[1] = h[0]
                default: s = h[m]
                }
                let r = x[i], v = weigh(w, s) &+ r
                learn(&w, d, s, r); h[p.term > 8 ? 0 : (m + p.term) & 7] = v; x[i] = v
            }
            if p.term > 0 {
                var m = 0
                while i < n { one(a, &wa, i, m); i += 1; if !mono { one(b, &wb, i, m); i += 1 }; m = (m + 1) & 7 }
                return
            }
            while i + 1 < n {
                let l = x[i], r = x[i + 1]
                switch p.term {
                case -1:
                    let v = l &+ weigh(wa, a[0]); learnClip(&wa, d, a[0], l); x[i] = v
                    a[0] = r &+ weigh(wb, v); learnClip(&wb, d, v, r); x[i + 1] = a[0]
                case -2:
                    let v = r &+ weigh(wb, b[0]); learnClip(&wb, d, b[0], r); x[i + 1] = v
                    b[0] = l &+ weigh(wa, v); learnClip(&wa, d, v, l); x[i] = b[0]
                default:
                    let u = l &+ weigh(wa, a[0]); learnClip(&wa, d, a[0], l)
                    let v = r &+ weigh(wb, b[0]); learnClip(&wb, d, b[0], r)
                    x[i] = u; b[0] = u; x[i + 1] = v; a[0] = v
                }
                i += 2
            }
        } }
    }

    /// 24bit 를 넘는 정수와 실수는 나머지 비트가 따로 저장돼 있습니다. 그 검산이 틀리면 나머지 비트 없이 씁니다.
    private static func finish(_ x: UnsafeMutableBufferPointer<Int32>, flags: UInt32, int: [UInt8], float: [UInt8], extra: UnsafeBufferPointer<UInt8>?) {
        var shift = Int32((flags >> 13) & 31), rest: Bits?, want: UInt32 = 0
        if let e = extra, e.count > 4 { want = UInt32(e[0]) | UInt32(e[1]) << 8 | UInt32(e[2]) << 16 | UInt32(e[3]) << 24; rest = Bits(UnsafeBufferPointer(rebasing: e[4...])) }
        if flags & 0x80 != 0, float.count >= 4 {
            func run(_ bs: inout Bits?) -> ([Int32], UInt32) {
                var out = [Int32](repeating: 0, count: x.count), crc: UInt32 = .max
                for i in 0..<x.count {
                    var v = Int64(x[i]), sign: UInt32 = 0, e = Int32(float[2]), m: UInt32 = 0
                    if v != 0 {
                        v <<= Int64(float[1]); if v < 0 { v = 0 &- v; sign = 1 }
                        if bs != nil, v == 0x1000000 { m = bs!.bit() ? bs!.get(23) : 0; e = 255 } else {
                            if v >= 0x1000000 { while v & 0xf000000 != 0 { v >>= 1; e += 1 } } else if e > 0 {
                                var k = 0; while v & 0x800000 == 0 { e -= 1; if e == 0 { break }; k += 1; v <<= 1 }
                                if k > 0 {
                                    if float[0] & 1 != 0 { v |= (1 << Int64(k)) - 1 }
                                    else if bs != nil { if float[0] & 2 != 0 { if bs!.bit() { v |= (1 << Int64(k)) - 1 } } else if float[0] & 4 != 0 { v |= Int64(bs!.get(k)) } }
                                }
                            }
                            m = UInt32(truncatingIfNeeded: v) & 0x7fffff
                        }
                    } else {
                        e = 0
                        if bs != nil {
                            if float[0] & 8 != 0, bs!.bit() { m = bs!.get(23); if float[2] >= 25 { e = Int32(bs!.get(8)) }; sign = bs!.bit() ? 1 : 0 }
                            else if float[0] & 0x10 != 0 { sign = bs!.bit() ? 1 : 0 }
                        }
                    }
                    crc = crc &* 27 &+ m &* 9 &+ UInt32(bitPattern: e) &* 3 &+ sign
                    if e > 0, e < 255, float[3] != 127 { e += 127 - Int32(float[3]); if e <= 0 { e = 0; m = 0 } else if e > 254 { e = 254; m = 0x7fffff } }
                    out[i] = Int32(bitPattern: sign << 31 | UInt32(max(0, min(255, e))) << 23 | m)
                }
                return (out, crc)
            }
            var r = run(&rest); if rest != nil, r.1 != want { rest = nil; r = run(&rest) }
            for i in 0..<x.count { x[i] = r.0[i] }
            return
        }
        if flags & 0x100 != 0, int.count >= 4 {
            let sent = Int32(int[0]), zeros = Int32(int[1]), ones = Int32(int[2]), dups = Int32(int[3])
            func pad(_ v: Int32) -> Int32 { zeros > 0 ? v << zeros : ones > 0 ? ((v &+ 1) << ones) &- 1 : dups > 0 ? ((v &+ (v & 1)) << dups) &- (v & 1) : v }
            var done = false
            if sent > 0, int.count == 4, var bs = rest {
                var crc: UInt32 = .max; let y = x.map { v -> Int32 in let r = pad((v << sent) | Int32(bitPattern: bs.get(Int(sent)))); let u = UInt32(bitPattern: r); crc = crc &* 9 &+ (u & 0xffff) &* 3 &+ (u >> 16); return r }
                if crc == want { for i in 0..<x.count { x[i] = y[i] }; done = true }
            }
            if !done { if sent == 0 { for i in 0..<x.count { x[i] = pad(x[i]) } } else { shift += sent + zeros + ones + dups } }
        }
        let bytes = Int32(flags & 3) + 1, top = Int64(1) << Int64(bytes * 8 - 1)
        if shift > 0 || flags & 8 != 0 { for i in 0..<x.count { x[i] = Int32(truncatingIfNeeded: max(-top, min(top - 1, Int64(x[i]) << Int64(min(31, shift))))) } }
    }

    static func wav(_ d: Data, maxSeconds: Int = 1800) -> Data? {
        d.withUnsafeBytes { raw -> Data? in
            let b = raw.bindMemory(to: UInt8.self)
            func u32(_ o: Int) -> UInt32 { UInt32(b[o]) | UInt32(b[o + 1]) << 8 | UInt32(b[o + 2]) << 16 | UInt32(b[o + 3]) << 24 }
            var at = 0, pcm = Data(), rate = 0, width = 0, chans = 0, float = false, frames = 0
            while at + 32 <= b.count, u32(at) == 0x6b707677 {   // "wvpk"
                let end = at + 8 + Int(u32(at + 4)), count = Int(u32(at + 20)), flags = u32(at + 24), want = u32(at + 28)
                guard end <= b.count, end > at + 32 else { return nil }
                defer { at = end }
                if count == 0 || flags & 0x800 == 0 { continue }   // 소리가 없는 블록, 셋째 이후 채널
                guard flags & 0x8000_0000 == 0, count <= 10_000_000 else { return nil }
                let mono = flags & 4 != 0, one = mono || flags & 0x4000_0000 != 0, hybrid = flags & 8 != 0
                var passes = [Pass](), c0 = Chan(), c1 = Chan(), acc = [Int32](repeating: 0, count: 2), step = acc, main: UnsafeBufferPointer<UInt8>?, extra: UnsafeBufferPointer<UInt8>?, intInfo = [UInt8](), floatInfo = [UInt8]()
                var fs = rates.indices.contains(Int(flags >> 23 & 15)) ? rates[Int(flags >> 23 & 15)] : 0
                var i = at + 32
                while i + 2 <= end {
                    let id = b[i]; var n = Int(b[i + 1]) * 2; i += 2
                    if id & 0x80 != 0 { guard i + 2 <= end else { return nil }; n += Int(b[i]) << 9 | Int(b[i + 1]) << 17; i += 2 }
                    guard i + n <= end else { return nil }
                    let s = UnsafeBufferPointer(rebasing: b[i..<i + max(0, n - (id & 0x40 != 0 ? 1 : 0))]); i += n
                    func e16(_ o: Int) -> Int32 { exp2s(Int32(Int16(bitPattern: UInt16(s[o]) | UInt16(s[o + 1]) << 8))) }
                    switch id & 0x3f {
                    case 2:
                        guard s.count <= 16 else { return nil }
                        for v in s.reversed() { let t = Int(v & 31) - 5; guard t != 0, t >= -3, t <= 8 || t == 17 || t == 18, t > 0 || !one else { return nil }; var p = Pass(); p.term = t; p.delta = Int32(v >> 5); passes.append(p) }
                    case 3:
                        let k = one ? 1 : 2; guard s.count / k <= passes.count else { return nil }
                        func full(_ v: UInt8) -> Int32 { let r = Int32(Int8(bitPattern: v)) << 3; return r > 0 ? r + (r + 64) >> 7 : r }
                        for j in 0..<s.count / k { let q = passes.count - 1 - j; passes[q].wa = full(s[j * k]); if !one { passes[q].wb = full(s[j * k + 1]) } }
                    case 4:
                        var o = 0; if hybrid, UInt16(b[at + 8]) | UInt16(b[at + 9]) << 8 == 0x402 { o = one ? 2 : 4 }
                        var q = passes.count - 1
                        while q >= 0, o < s.count {
                            let t = passes[q].term, need = t > 8 ? (one ? 4 : 8) : t < 0 ? 4 : t * (one ? 2 : 4); guard o + need <= s.count else { return nil }
                            if t > 8 { passes[q].a[0] = e16(o); passes[q].a[1] = e16(o + 2); if !one { passes[q].b[0] = e16(o + 4); passes[q].b[1] = e16(o + 6) } }
                            else if t < 0 { passes[q].a[0] = e16(o); passes[q].b[0] = e16(o + 2) }
                            else { for m in 0..<t { if one { passes[q].a[m] = e16(o + m * 2) } else { passes[q].a[m] = e16(o + m * 4); passes[q].b[m] = e16(o + m * 4 + 2) } } }
                            o += need; q -= 1
                        }
                    case 5:
                        guard s.count == (one ? 6 : 12) else { return nil }
                        func m(_ o: Int) -> UInt32 { UInt32(bitPattern: e16(o)) }
                        c0.m0 = m(0); c0.m1 = m(2); c0.m2 = m(4); if !one { c1.m0 = m(6); c1.m1 = m(8); c1.m2 = m(10) }
                    case 6:
                        var o = 0; let k = one ? 1 : 2
                        func raw(_ o: Int) -> Int32 { Int32(bitPattern: (UInt32(s[o]) | UInt32(s[o + 1]) << 8) << 16) }
                        if flags & 0x200 != 0 { guard s.count >= k * 2 else { return nil }; c0.slow = e16(0); if !one { c1.slow = e16(2) }; o = k * 2 }
                        guard s.count >= o + k * 2 else { return nil }; for j in 0..<k { acc[j] = raw(o + j * 2) }; o += k * 2
                        if o < s.count { guard s.count >= o + k * 2 else { return nil }; for j in 0..<k { step[j] = e16(o + j * 2) } }
                    case 8: floatInfo = Array(s)
                    case 9: intInfo = Array(s)
                    case 10: main = s
                    case 12: extra = s
                    case 0x27: if s.count >= 3 { fs = Int(s[0]) | Int(s[1]) << 8 | Int(s[2]) << 16 }
                    default: break
                    }
                }
                guard let main, !main.isEmpty, fs > 0, fs <= 768_000 else { return nil }
                var w = Words(bs: Bits(main), c0: c0, c1: c1, mono: one, hybrid: hybrid, byRate: hybrid && flags & 0x200 != 0, balance: flags & 0x400 != 0, acc: acc, step: step)
                var x = [Int32](repeating: 0, count: one ? count : count * 2), bad = false
                x.withUnsafeMutableBufferPointer { x in
                    for j in 0..<x.count { guard let v = w.next(!one && j & 1 == 1) else { bad = true; return }; x[j] = v }
                    for q in passes.indices { undo(&passes[q], x, mono: one) }
                    var crc = UInt32.max
                    if one { for v in x { crc = crc &* 3 &+ UInt32(bitPattern: v) } } else {
                        for j in stride(from: 0, to: x.count, by: 2) {
                            if flags & 0x10 != 0 { x[j + 1] = x[j + 1] &- (x[j] >> 1); x[j] = x[j] &+ x[j + 1] }
                            crc = crc &* 9 &+ UInt32(bitPattern: x[j]) &* 3 &+ UInt32(bitPattern: x[j + 1])
                        }
                    }
                    if crc != want { bad = true; return }
                    finish(x, flags: flags, int: intInfo, float: floatInfo, extra: extra)
                }
                if bad { return nil }
                let bytes = Int(flags & 3) + 1
                if chans == 0 { chans = mono ? 1 : 2; rate = fs; float = flags & 0x80 != 0; width = float ? 4 : max(2, bytes) }
                else if chans != (mono ? 1 : 2) || rate != fs || float != (flags & 0x80 != 0) || width != (float ? 4 : max(2, bytes)) { return nil }
                let twice = !mono && one, up = bytes == 1 && !float ? 8 : 0
                var part = [UInt8](); part.reserveCapacity(count * chans * width)
                for v in x { let u = UInt32(bitPattern: v) << UInt32(up); for _ in 0..<(twice ? 2 : 1) { for k in 0..<width { part.append(UInt8(truncatingIfNeeded: u >> UInt32(k * 8))) } } }
                pcm.append(contentsOf: part); frames += count
                if frames > maxSeconds * rate { break }
            }
            guard frames > 0 else { return nil }
            var h = Data()
            func p32(_ v: Int) { for k in 0..<4 { h.append(UInt8(truncatingIfNeeded: v >> (k * 8))) } }
            func p16(_ v: Int) { h.append(UInt8(v & 255)); h.append(UInt8(v >> 8 & 255)) }
            h.append(contentsOf: Array("RIFF".utf8)); p32(36 + pcm.count); h.append(contentsOf: Array("WAVEfmt ".utf8)); p32(16); p16(float ? 3 : 1); p16(chans); p32(rate); p32(rate * chans * width); p16(chans * width); p16(width * 8)
            h.append(contentsOf: Array("data".utf8)); p32(pcm.count); h.append(pcm); return h
        }
    }
}
