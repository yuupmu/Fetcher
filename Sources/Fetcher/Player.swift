import Foundation
import AVFoundation
import Combine

/// 미리듣기. FETCHER_SILENT=1 이면 오디오 장치를 열지 않고 메모리에서만 렌더링합니다(무음 테스트용).
final class Player: ObservableObject {
    @Published private(set) var current: Sample?
    @Published private(set) var playing = false
    @Published private(set) var progress = 0.0
    @Published private(set) var wave = [UInt8]()
    @Published private(set) var failed = false
    @Published var loop = false { didSet { if playing { seek(progress) } } }
    @Published var volume: Float = 0.8 { didSet { apply() } }
    @Published var muted = false { didSet { apply() } }
    static let silent = ProcessInfo.processInfo.environment["FETCHER_SILENT"] != nil

    private let engine = AVAudioEngine(), node = AVAudioPlayerNode()
    private let fmt = AVAudioFormat(standardFormatWithSampleRate: AudioReader.rate, channels: 2)!
    private var buffer: AVAudioPCMBuffer?, startFrame = 0, want = 0.0, ticket = 0, gen = 0, timer: Timer?, bag = Set<AnyCancellable>()
    private let q = DispatchQueue(label: "fetcher.decode", qos: .userInteractive)

    init() {
        if Self.silent { try! engine.enableManualRenderingMode(.offline, format: fmt, maximumFrameCount: 4096) }
        engine.attach(node); engine.connect(node, to: engine.mainMixerNode, format: fmt); apply()
        NotificationCenter.default.publisher(for: .AVAudioEngineConfigurationChange, object: engine).receive(on: DispatchQueue.main)
            .sink { [weak self] _ in guard let s = self, s.playing else { return }; s.seek(s.progress) }.store(in: &bag)
    }
    private func apply() { engine.mainMixerNode.outputVolume = muted ? 0 : volume * volume }

    /// f(0...1) 지점부터 재생합니다. 파일을 읽는 동안 seek 가 오면 그 지점으로 바꿔 시작합니다.
    func play(_ s: Sample, from f: Double = 0) {
        ticket += 1; let t = ticket
        halt(); current = s; want = Self.clamp(f); progress = want; wave = s.peaks; buffer = nil; failed = false
        q.async { [weak self] in
            let b = AudioReader(path: s.path)?.decode()
            let w = b.map { AudioReader.peaks($0, bins: 420) } ?? []
            DispatchQueue.main.async {
                guard let me = self, me.ticket == t else { return }
                guard let b else { me.failed = true; return }
                me.buffer = b; me.wave = w; me.start(me.want)
            }
        }
    }
    func toggle() { if playing { pause() } else if buffer != nil { start(progress >= 0.999 ? 0 : progress) } else if let c = current { play(c, from: want) } }
    func pause() { let p = progress; halt(); progress = p }
    func seek(_ f: Double) {
        guard current != nil, !failed else { return }
        guard buffer != nil else { want = Self.clamp(f); progress = want; return }
        halt(); start(Self.clamp(f))
    }
    private static func clamp(_ f: Double) -> Double { max(0, min(0.999, f)) }
    var currentTime: Double { buffer.map { Double($0.frameLength) / AudioReader.rate * progress } ?? 0 }

    private func halt() { gen += 1; timer?.invalidate(); timer = nil; node.stop(); playing = false; if engine.isRunning { engine.pause() } }
    private func start(_ f: Double) {
        guard let b = buffer else { return }
        let total = Int(b.frameLength); startFrame = min(total - 1, Int(Double(total) * f)); progress = f
        if !engine.isRunning { do { try engine.start() } catch { failed = true; return } }
        gen += 1; let g = gen
        let seg = startFrame == 0 ? b : slice(b, startFrame)
        if loop {
            if startFrame > 0 { node.scheduleBuffer(seg) }
            node.scheduleBuffer(b, at: nil, options: .loops)
        } else {
            node.scheduleBuffer(seg, completionCallbackType: .dataPlayedBack) { [weak self] _ in
                DispatchQueue.main.async { guard let me = self, me.gen == g else { return }; me.halt(); me.progress = 0 }
            }
        }
        node.play(); playing = true
        let t = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common); timer = t
    }
    private func slice(_ b: AVAudioPCMBuffer, _ from: Int) -> AVAudioPCMBuffer {
        let n = Int(b.frameLength) - from, o = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(n))!
        o.frameLength = AVAudioFrameCount(n)
        for c in 0..<2 { o.floatChannelData![c].update(from: b.floatChannelData![c] + from, count: n) }
        return o
    }
    private func tick() {
        guard playing, let b = buffer, let r = node.lastRenderTime, r.isSampleTimeValid, let p = node.playerTime(forNodeTime: r) else { return }
        let total = Int(b.frameLength), pos = startFrame + max(0, Int(p.sampleTime))
        progress = loop ? Double(pos % total) / Double(total) : min(1, Double(pos) / Double(total))
    }
    /// 테스트 전용: 지금 나올 소리(왼쪽 채널)를 장치 없이 받아, 원본의 f 지점과 얼마나 같은지(1 = 동일)
    func matchSilently(at f: Double) -> Double {
        guard Self.silent, let b = buffer, let o = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: 4096) else { return -1 }
        let from = min(Int(b.frameLength) - 1, Int(Double(b.frameLength) * f)); var i = from, xy = 0.0, xx = 0.0, yy = 0.0
        for _ in 0..<4 {
            guard (try? engine.renderOffline(4096, to: o)) == .success else { return -1 }
            for j in 0..<Int(o.frameLength) where i < Int(b.frameLength) { let x = Double(o.floatChannelData![0][j]), y = Double(b.floatChannelData![0][i]); xy += x * y; xx += x * x; yy += y * y; i += 1 }
        }
        return xx > 1e-9 && yy > 1e-9 ? xy / (xx * yy).squareRoot() : xx < 1e-6 && yy < 1e-6 ? 1 : 0
    }
    /// 테스트 전용: 장치 없이 렌더링한 결과의 최대 음량
    func renderSilently(seconds: Double) -> Float {
        guard Self.silent, let o = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: 4096) else { return -1 }
        var peak: Float = 0
        for _ in 0..<Int(seconds * AudioReader.rate / 4096) {
            guard (try? engine.renderOffline(4096, to: o)) == .success else { break }
            for c in 0..<2 { for i in 0..<Int(o.frameLength) { peak = max(peak, abs(o.floatChannelData![c][i])) } }
        }
        return peak
    }
}
