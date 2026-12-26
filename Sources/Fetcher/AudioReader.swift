import Foundation
import AVFoundation
import AudioToolbox

/// 확장자를 믿지 않고 내용으로 형식을 판별해 엽니다.
/// FL Studio 팩은 .wav 안에 Ogg/FLAC 이 통째로 들어 있어서 일반 앱에서는 열리지 않습니다.
final class AudioReader {
    static let rate = 48000.0
    /// 목록에 넣을 확장자. 동영상이 섞이는 mp4·mov 는 뺍니다.
    static let exts: Set = ["wav", "wave", "bwf", "rf64", "w64", "aif", "aiff", "aifc", "mp3", "mp2", "mp1", "mpa", "m1a", "m2a", "flac", "ogg", "oga", "opus", "m4a", "m4b", "m4r", "aac", "adts",
                            "caf", "caff", "wv", "au", "snd", "sd2", "ac3", "eac3", "ec3", "amr", "awb", "loas", "latm", "xhe"]
    private var data: Data
    private var base = 0, length = 0
    private var fileID: AudioFileID?
    private var ext: ExtAudioFileRef?
    private(set) var duration = 0.0, sampleRate = 0.0, channels = 0
    /// Ableton 등 다른 앱이 바로 읽을 수 있는 일반 파일인지
    private(set) var portable = true

    init?(path: String) {
        guard let d = try? Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe), d.count > 44 else { return nil }
        data = d
        if fourcc(0) == "wvpk" { guard let w = WavPack.wav(d) else { return nil }; data = w; portable = false }
        if !open() {
            // 내용으로 알 수 없는 형식은 macOS 에 맡깁니다
            if let f = fileID { AudioFileClose(f); fileID = nil }
            guard AudioFileOpenURL(URL(fileURLWithPath: path) as CFURL, .readPermission, 0, &fileID) == noErr, let f = fileID, ExtAudioFileWrapAudioFileID(f, false, &ext) == noErr else { return nil }
            portable = false
        }
        if !["wav", "aif", "aiff", "aifc", "mp3"].contains((path as NSString).pathExtension.lowercased()) { portable = false }
        guard let e = ext else { return nil }
        var f = AudioStreamBasicDescription(); var s = UInt32(MemoryLayout.size(ofValue: f))
        guard ExtAudioFileGetProperty(e, kExtAudioFileProperty_FileDataFormat, &s, &f) == noErr, f.mSampleRate > 0, f.mChannelsPerFrame > 0 else { return nil }
        sampleRate = f.mSampleRate; channels = Int(f.mChannelsPerFrame)
        var frames: Int64 = 0; s = 8
        if ExtAudioFileGetProperty(e, kExtAudioFileProperty_FileLengthFrames, &s, &frames) == noErr, frames > 0 { duration = Double(frames) / sampleRate }
    }
    private func open() -> Bool {
        guard let hint = sniff() else { return false }
        let me = Unmanaged.passUnretained(self).toOpaque()
        let read: AudioFile_ReadProc = { ctx, pos, req, buf, actual in
            let r = Unmanaged<AudioReader>.fromOpaque(ctx).takeUnretainedValue()
            let n = max(0, min(Int(req), r.length - Int(pos)))
            if n > 0 { r.data.withUnsafeBytes { memcpy(buf, $0.baseAddress! + r.base + Int(pos), n) } }
            actual.pointee = UInt32(n)
            return n == 0 && req > 0 ? kAudioFileEndOfFileError : noErr
        }
        let size: AudioFile_GetSizeProc = { Int64(Unmanaged<AudioReader>.fromOpaque($0).takeUnretainedValue().length) }
        guard AudioFileOpenWithCallbacks(me, read, nil, size, nil, hint, &fileID) == noErr, let fid = fileID else { return false }
        return ExtAudioFileWrapAudioFileID(fid, false, &ext) == noErr && ext != nil
    }

    deinit { if let e = ext { ExtAudioFileDispose(e) }; if let f = fileID { AudioFileClose(f) } }

    private func fourcc(_ o: Int) -> String { String(bytes: data[o..<o + 4], encoding: .isoLatin1) ?? "" }
    private func le32(_ o: Int) -> Int { Int(data[o]) | Int(data[o + 1]) << 8 | Int(data[o + 2]) << 16 | Int(data[o + 3]) << 24 }

    private func sniff() -> AudioFileTypeID? {
        length = data.count
        let ogg: AudioFileTypeID = 0x4F676766 // 'Oggf'
        switch fourcc(0) {
        case "OggS": portable = false; return ogg
        case "fLaC": portable = false; return kAudioFileFLACType
        case "caff": portable = false; return kAudioFileCAFType
        case ".snd": portable = false; return kAudioFileNextType
        case "#!AM": portable = false; return kAudioFileAMRType
        case "riff": portable = false; return kAudioFileWave64Type
        case "BW64": portable = false; return kAudioFileBW64Type
        case "FORM": return fourcc(8) == "AIFC" ? kAudioFileAIFCType : kAudioFileAIFFType
        case "RIFF", "RF64":
            var i = 12, tag = 1
            while i + 8 <= data.count {
                let id = fourcc(i), n = le32(i + 4)
                if id == "fmt ", i + 10 <= data.count { tag = Int(data[i + 8]) | Int(data[i + 9]) << 8 }
                if id == "data" {
                    // 0x674F~0x6771: Vorbis 를 담은 WAV
                    if (0x674F...0x6771).contains(tag), i + 12 <= data.count, fourcc(i + 8) == "OggS" {
                        base = i + 8; length = min(n, data.count - base); portable = false; return ogg
                    }
                    break
                }
                i += 8 + n + (n & 1)
            }
            return kAudioFileWAVEType
        default:
            if fourcc(4) == "ftyp" { portable = false; return kAudioFileM4AType }
            if data[0] == 0x0B, data[1] == 0x77 { portable = false; return data[5] >> 3 > 10 ? 0x65632D33 /* 'ec-3' */ : kAudioFileAC3Type }
            if data[0] == 0x56, data[1] & 0xE0 == 0xE0 { portable = false; return kAudioFileLATMInLOASType }
            if data[0] == 0xFF, data[1] & 0xF6 == 0xF0 { portable = false; return kAudioFileAAC_ADTSType }
            if data[0] == 0xFF, data[1] & 0xE6 == 0xE4 { portable = false; return kAudioFileMP2Type }
            if data[0] == 0xFF, data[1] & 0xE6 == 0xE6 { portable = false; return kAudioFileMP1Type }
            if data[0] == 0x49, data[1] == 0x44, data[2] == 0x33 { return kAudioFileMP3Type }
            if data[0] == 0xFF, data[1] & 0xE0 == 0xE0 { return kAudioFileMP3Type }
            return nil
        }
    }

    /// 32bit float 스테레오로 디코딩. `rate` 를 nil 로 주면 원본 샘플레이트 유지.
    func decode(rate: Double? = AudioReader.rate, maxSeconds: Double = 1800) -> AVAudioPCMBuffer? {
        guard let e = ext else { return nil }
        let out = rate ?? sampleRate, ch = min(channels, 2)
        guard let src = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: out, channels: AVAudioChannelCount(ch), interleaved: false),
              let dst = AVAudioFormat(standardFormatWithSampleRate: out, channels: 2) else { return nil }
        var asbd = src.streamDescription.pointee
        guard ExtAudioFileSetProperty(e, kExtAudioFileProperty_ClientDataFormat, UInt32(MemoryLayout.size(ofValue: asbd)), &asbd) == noErr else { return nil }
        ExtAudioFileSeek(e, 0)
        let chunk: AVAudioFrameCount = 65536
        guard let tmp = AVAudioPCMBuffer(pcmFormat: src, frameCapacity: chunk) else { return nil }
        var chans = [[Float]](repeating: [], count: ch)
        let expect = Int(duration * out) + 4096
        for c in 0..<ch { chans[c].reserveCapacity(expect) }
        while chans[0].count < Int(maxSeconds * out) {
            tmp.frameLength = chunk
            var n = UInt32(chunk)
            if ExtAudioFileRead(e, &n, tmp.mutableAudioBufferList) != noErr || n == 0 { break }
            for c in 0..<ch { chans[c].append(contentsOf: UnsafeBufferPointer(start: tmp.floatChannelData![c], count: Int(n))) }
        }
        let total = chans[0].count
        guard total > 0, let buf = AVAudioPCMBuffer(pcmFormat: dst, frameCapacity: AVAudioFrameCount(total)) else { return nil }
        buf.frameLength = AVAudioFrameCount(total)
        for c in 0..<2 {
            let source = chans[min(c, ch - 1)]
            source.withUnsafeBufferPointer { p in buf.floatChannelData![c].update(from: p.baseAddress!, count: min(total, p.count)) }
        }
        return buf
    }

    /// 0...255 로 정규화한 파형 막대
    static func peaks(_ b: AVAudioPCMBuffer, bins: Int) -> [UInt8] {
        let n = Int(b.frameLength); guard n > 0, let d = b.floatChannelData else { return [] }
        var v = [Float](repeating: 0, count: bins), top: Float = 0
        for i in 0..<bins {
            let lo = i * n / bins, hi = max(lo + 1, (i + 1) * n / bins)
            var m: Float = 0
            for c in 0..<2 { let p = d[c]; for j in lo..<min(hi, n) { let a = abs(p[j]); if a > m { m = a } } }
            v[i] = m; if m > top { top = m }
        }
        guard top > 0.00001 else { return [UInt8](repeating: 0, count: bins) }
        return v.map { UInt8(max(0, min(255, $0 / top * 255))) }
    }

    /// FL 전용 압축처럼 DAW 가 못 읽는 파일을 24bit WAV 로 변환해 둡니다. 원본은 건드리지 않습니다.
    static func convertToWav(_ path: String, to dst: URL) -> Bool {
        guard let r = AudioReader(path: path), let b = r.decode(rate: nil) else { return false }
        let s: [String: Any] = [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: r.sampleRate, AVNumberOfChannelsKey: 2,
                                AVLinearPCMBitDepthKey: 24, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false]
        try? FileManager.default.createDirectory(at: dst.deletingLastPathComponent(), withIntermediateDirectories: true)
        let tmp = dst.deletingLastPathComponent().appendingPathComponent(".\(UUID().uuidString).wav")
        do {
            do { let f = try AVAudioFile(forWriting: tmp, settings: s, commonFormat: .pcmFormatFloat32, interleaved: false); try f.write(from: b) }
            if FileManager.default.fileExists(atPath: dst.path) { try FileManager.default.removeItem(at: tmp) } else { try FileManager.default.moveItem(at: tmp, to: dst) }
            return true
        } catch { try? FileManager.default.removeItem(at: tmp); return false }
    }
}
