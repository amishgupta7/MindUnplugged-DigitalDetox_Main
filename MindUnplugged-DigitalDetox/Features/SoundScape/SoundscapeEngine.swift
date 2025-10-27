//
//  SoundscapeEngine.swift
//  MindUnplugged-DigitalDetox

import Foundation
import AVFoundation
import Accelerate
import Combine

public enum AmbienceTrack: String, CaseIterable, Identifiable {
    case ocean, rain, birds, piano, melody, star
    public var id: String { rawValue }
    var displayName: String {
        switch self {
        case .ocean:  return "Ocean"
        case .rain:   return "Rain"
        case .birds:  return "Birds"
        case .piano:  return "Piano"
        case .melody: return "Melody"
        case .star:   return "Star"
        }
    }
    var assetName: String { rawValue }   // base filename
}

public final class SoundscapeEngine: ObservableObject {
    public static let shared = SoundscapeEngine()

    // Published to UI
    @Published public private(set) var isPlaying = false
    @Published public var track: AmbienceTrack = .ocean { didSet { switchToTrack(track) } }
    @Published public private(set) var rms: Float = 0
    @Published public private(set) var spectrum: [Float] = Array(repeating: 0, count: 32)

    // Graph
    private let engine = AVAudioEngine()
    private let playerA = AVAudioPlayerNode()
    private let playerB = AVAudioPlayerNode()
    private let mixer   = AVAudioMixerNode()
    private let session = AVAudioSession.sharedInstance()
    private var usingA = true
    private var currentTrack: AmbienceTrack = .ocean

    // Buffers
    private var buffers: [AmbienceTrack: AVAudioPCMBuffer] = [:]

    // Formats
    private let sr: Double = 44_100
    private lazy var monoFormat: AVAudioFormat = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 1)!

    // Analysis (classic FFT)
    private let fftSize = 1024
    private let log2n: vDSP_Length = vDSP_Length(round(log2(1024.0)))
    private var window: [Float] = []
    private var fftSetup: FFTSetup!
    private var tapInstalled = false
    private var lastRMS: Float = 0
    private var lastSpectrum: [Float] = Array(repeating: 0, count: 32)

    private init() {
        // Attach & connect
        engine.attach(playerA); engine.attach(playerB); engine.attach(mixer)
        engine.connect(playerA, to: mixer, format: monoFormat)
        engine.connect(playerB, to: mixer, format: monoFormat)
        engine.connect(mixer,   to: engine.mainMixerNode, format: monoFormat)
        playerA.volume = 1.0; playerB.volume = 0.0

        // Session
        try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)

        // FFT setup + window
        fftSetup = vDSP_create_fftsetup(log2n, FFTRadix(kFFTRadix2))
        window = vDSP.window(ofType: Float.self, usingSequence: .hanningDenormalized, count: fftSize, isHalfWindow: false)

        installTap()

        // Preload all tracks (including star.mp3)
        AmbienceTrack.allCases.forEach { _ = loadBuffer(for: $0) }
        currentTrack = track
        scheduleLoop(track: currentTrack, on: playerA)
    }

    deinit { if let s = fftSetup { vDSP_destroy_fftsetup(s) } }

    // MARK: Transport
    public func play() {
        if !engine.isRunning { try? engine.start() }
        if usingA { if !playerA.isPlaying { playerA.play() } }
        else      { if !playerB.isPlaying { playerB.play() } }
        isPlaying = true
    }
    public func stop() { playerA.stop(); playerB.stop(); isPlaying = false }

    // MARK: Track switching (crossfade)
    private func switchToTrack(_ newTrack: AmbienceTrack) {
        guard newTrack != currentTrack, bufferFor(newTrack) != nil else { return }
        let incoming = usingA ? playerB : playerA
        let outgoing = usingA ? playerA : playerB

        incoming.stop(); incoming.volume = 0
        scheduleLoop(track: newTrack, on: incoming)
        if isPlaying { incoming.play() }

        crossfade(in: incoming, out: outgoing, duration: 1.2)
        usingA.toggle()
        currentTrack = newTrack
    }

    private func scheduleLoop(track: AmbienceTrack, on node: AVAudioPlayerNode) {
        guard let buf = bufferFor(track) else { return }
        node.scheduleBuffer(buf, at: nil, options: [.loops], completionHandler: nil)
    }

    private func crossfade(in incoming: AVAudioPlayerNode, out outgoing: AVAudioPlayerNode, duration: TimeInterval) {
        let steps = 30, dt = duration / Double(steps)
        let startIn = incoming.volume, startOut = outgoing.volume
        for i in 1...steps {
            let t = Float(i) / Float(steps)
            DispatchQueue.main.asyncAfter(deadline: .now() + dt * Double(i)) {
                incoming.volume = startIn  + (1.0 - startIn) * t
                outgoing.volume = startOut -  startOut        * t
                if i == steps { outgoing.stop() }
            }
        }
    }

    // MARK: Buffers / IO
    private func bufferFor(_ t: AmbienceTrack) -> AVAudioPCMBuffer? {
        if let b = buffers[t] { return b }
        if let b = loadBuffer(for: t) { buffers[t] = b; return b }
        return nil
    }

    private func loadBuffer(for t: AmbienceTrack) -> AVAudioPCMBuffer? {
        guard let url = urlForAsset(named: t.assetName) else { return nil }
        return readAsMono44100(url: url)
    }

    private func urlForAsset(named: String) -> URL? {
        for ext in ["mp3", "m4a", "wav", "aiff", "aif", "caf"] {
            if let u = Bundle.main.url(forResource: named, withExtension: ext, subdirectory: "Sounds") { return u }
            if let u = Bundle.main.url(forResource: named, withExtension: ext) { return u }
        }
        return nil
    }

    private func readAsMono44100(url: URL) -> AVAudioPCMBuffer? {
        guard let file = try? AVAudioFile(forReading: url) else { return nil }
        let srcFmt = file.processingFormat, dstFmt = monoFormat
        guard let converter = AVAudioConverter(from: srcFmt, to: dstFmt) else { return nil }

        let capacity = AVAudioFrameCount(max(file.length, 1024))
        guard let dst = AVAudioPCMBuffer(pcmFormat: dstFmt, frameCapacity: capacity) else { return nil }
        dst.frameLength = 0; file.framePosition = 0

        var error: NSError?
        let inputBlock: AVAudioConverterInputBlock = { _, out in
            let remaining = file.length - file.framePosition
            if remaining <= 0 { out.pointee = .endOfStream; return nil }
            out.pointee = .haveData
            let chunk = AVAudioFrameCount(min(8192, remaining))
            let tmp = AVAudioPCMBuffer(pcmFormat: srcFmt, frameCapacity: chunk)!
            try? file.read(into: tmp, frameCount: chunk)
            return tmp
        }
        converter.convert(to: dst, error: &error, withInputFrom: inputBlock)
        if error != nil { return nil }
        dst.frameLength = dst.frameCapacity
        return dst
    }

    // MARK: Tap + analysis (RMS + spectrum)
    private func installTap() {
        guard !tapInstalled else { return }
        engine.mainMixerNode.installTap(onBus: 0,
                                        bufferSize: AVAudioFrameCount(fftSize),
                                        format: monoFormat) { [weak self] buf, _ in
            self?.analyze(buffer: buf)
        }
        tapInstalled = true
    }

    private func analyze(buffer: AVAudioPCMBuffer) {
        guard let ch = buffer.floatChannelData?.pointee else { return }
        let n = Int(buffer.frameLength); if n == 0 { return }

        // Windowed copy to fixed fftSize
        var temp = [Float](repeating: 0, count: fftSize)
        let copyN = min(n, fftSize)
        temp.replaceSubrange(0..<copyN, with: UnsafeBufferPointer(start: ch, count: copyN))
        vDSP.multiply(temp, window, result: &temp)

        // RMS (smoothed)
        var ms: Float = 0
        vDSP_measqv(temp, 1, &ms, vDSP_Length(copyN))
        let rawRMS = sqrt(ms)
        let smoothRMS = lastRMS * 0.85 + rawRMS * 0.15

        // Real FFT
        var real = [Float](repeating: 0, count: fftSize/2)
        var imag = [Float](repeating: 0, count: fftSize/2)
        real.withUnsafeMutableBufferPointer { rPtr in
            imag.withUnsafeMutableBufferPointer { iPtr in
                var split = DSPSplitComplex(realp: rPtr.baseAddress!, imagp: iPtr.baseAddress!)
                temp.withUnsafeBufferPointer { tPtr in
                    tPtr.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: fftSize/2) { cPtr in
                        vDSP_ctoz(cPtr, 2, &split, 1, vDSP_Length(fftSize/2))
                    }
                }
                vDSP_fft_zrip(fftSetup, &split, 1, log2n, FFTDirection(FFT_FORWARD))
                var mags = [Float](repeating: 0, count: fftSize/2)
                vDSP_zvmags(&split, 1, &mags, 1, vDSP_Length(fftSize/2))
                var one: Float = 1
                vDSP_vsmsa(mags, 1, &one, &one, &mags, 1, vDSP_Length(fftSize/2)) // +1 to avoid log(0)
                vDSP.convert(amplitude: mags, toDecibels: &mags, zeroReference: 1)

                // Collapse to 32 bars (max-per-bin) and smooth
                let bins = 32
                let step = max(1, mags.count / bins)
                var collapsed = [Float](repeating: -80, count: bins)
                for i in 0..<bins {
                    let lo = i * step, hi = min(mags.count, lo + step)
                    collapsed[i] = mags[lo..<hi].max() ?? -80
                }
                var smoothSpec = [Float](repeating: 0, count: bins)
                for i in 0..<bins { smoothSpec[i] = lastSpectrum[i] * 0.8 + collapsed[i] * 0.2 }

                DispatchQueue.main.async {
                    self.rms = smoothRMS
                    self.spectrum = smoothSpec
                    self.lastRMS = smoothRMS
                    self.lastSpectrum = smoothSpec
                }
            }
        }
    }
}
