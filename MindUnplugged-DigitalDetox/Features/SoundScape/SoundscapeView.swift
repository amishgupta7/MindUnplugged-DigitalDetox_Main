//
//  SoundscapeView.swift
//  MindUnplugged-DigitalDetox


import SwiftUI
import Combine

struct SoundscapeView: View {
    @StateObject private var eng = SoundscapeEngine.shared

    var body: some View {
        ZStack {
            LinearGradient(colors: [.black, .indigo.opacity(0.5), .black],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()

            VStack(spacing: 18) {
                // Title
                VStack(spacing: 6) {
                    Text("Adaptive Soundscapes")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(.white)
                    Text("Ambience with theme-based visuals")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.7))
                }
                .padding(.top, 8)

                // Track grid (includes Ocean, Rain, Birds, Piano, Melody, Star)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 12)], spacing: 12) {
                    ForEach(AmbienceTrack.allCases) { t in
                        TrackCard(title: t.displayName, icon: icon(for: t), selected: eng.track == t)
                            .onTapGesture { eng.track = t }
                    }
                }
                .padding(.horizontal)

                // THEMED VISUALIZER (clears when stopped)
                ThemeVisualizer(track: eng.track,
                                rms: eng.rms,
                                spectrum: eng.spectrum,
                                isPlaying: eng.isPlaying)
                    .frame(height: 220)
                    .padding(.horizontal)

                // Transport
                Button {
                    eng.isPlaying ? eng.stop() : eng.play()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: eng.isPlaying ? "stop.fill" : "play.fill")
                        Text(eng.isPlaying ? "Stop" : "Play").fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(LinearGradient(colors: [.cyan, .purple],
                                               startPoint: .leading, endPoint: .trailing))
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(color: .purple.opacity(0.4), radius: 16, x: 0, y: 6)
                }
                .padding(.horizontal)

                Spacer(minLength: 8)

                Text("Files: ocean.mp3, rain.mp3, birds.mp3, piano.mp3, melody.mp3, star.mp3 in “Sounds” (blue folder) or bundle root.")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.55))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .padding(.bottom, 12)
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private func icon(for t: AmbienceTrack) -> String {
        switch t {
        case .ocean:  return "water.waves"
        case .rain:   return "cloud.rain"
        case .birds:  return "bird"
        case .piano:  return "pianokeys"
        case .melody: return "music.note.list"
        case .star:   return "star.fill"
        }
    }
}


private struct TrackCard: View {
    let title: String
    let icon: String
    let selected: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(selected ? Color.white.opacity(0.12) : Color.white.opacity(0.06))
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 32, weight: .semibold))
                    .foregroundStyle(selected ? .white : .white.opacity(0.85))
                Text(title).font(.headline).foregroundStyle(.white)
            }
            .padding(.vertical, 16)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(selected ? Color.cyan : Color.white.opacity(0.12), lineWidth: selected ? 2 : 1)
        )
    }
}


private struct ThemeVisualizer: View {
    let track: AmbienceTrack
    let rms: Float
    let spectrum: [Float]
    let isPlaying: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18)
                .fill(Color.white.opacity(0.05))
                .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.white.opacity(0.12), lineWidth: 1))

            Group {
                switch track {
                case .ocean:
                    OceanWaveView(isPlaying: isPlaying,
                                  level: rms,
                                  lowEnergy: spectrum.prefix(6).asDB01())
                case .rain:
                    RainDropsView(isPlaying: isPlaying,
                                  intensity: spectrum.prefix(8).asDB01())
                case .birds:
                    FloatingBubblesView(isPlaying: isPlaying,
                                        energy: spectrum.asDB01(),
                                        level: rms)
                case .piano:
                        PianoEQView(isPlaying: isPlaying, bins: spectrum)
                    
                case .melody:
                    MelodyRibbonView(isPlaying: isPlaying,
                                     energy: spectrum[8..<20].asDB01(),
                                     level: rms)
                case .star:
                    StarTwinkleView(isPlaying: isPlaying,
                                    glow: spectrum.suffix(10).asDB01())
                }
            }
            .transition(.opacity.combined(with: .scale))
        }
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .animation(.easeOut(duration: 0.25), value: isPlaying)
        .animation(.easeOut(duration: 0.25), value: track)
    }
}


private struct OceanWaveView: View {
    let isPlaying: Bool
    let level: Float         // RMS 0..~0.5 (currently unused but kept for future)
    let lowEnergy: Double    // 0..1

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { ctx, size in
                guard isPlaying else { return } // clear when stopped
                let t = timeline.date.timeIntervalSinceReferenceDate
                let baseAmp = 6.0 + 18.0 * lowEnergy
                let amp = baseAmp * (1 + 0.35 * sin(t * 0.6))
                let waves = 3
                let style = StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round)
                let grad = Gradient(colors: [.cyan.opacity(0.9), .blue.opacity(0.6)])
                let shading = GraphicsContext.Shading.linearGradient(
                    grad,
                    startPoint: CGPoint(x: 0, y: 0),
                    endPoint: CGPoint(x: size.width, y: size.height)
                )
                for i in 0..<waves {
                    let phase = t * (0.45 + 0.08 * Double(i)) + Double(i) * .pi/3
                    let path = wavePath(size: size, amplitude: amp * (1 - Double(i) * 0.18), phase: phase)
                    ctx.stroke(path, with: shading, style: style)
                }
            }
        }
    }

    private func wavePath(size: CGSize, amplitude: Double, phase: Double) -> Path {
        var p = Path()
        let midY = size.height * 0.55
        p.move(to: .init(x: 0, y: midY))
        let step = 4.0
        for x in stride(from: 0.0, through: size.width, by: step) {
            let y = midY + sin((x / 42.0) + phase) * amplitude
            p.addLine(to: .init(x: x, y: y))
        }
        return p
    }
}

private struct RainDropsView: View {
    let isPlaying: Bool
    let intensity: Double   // 0..1

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { ctx, size in
                guard isPlaying else { return } // clear when stopped

                // Fewer drops + slower speed => more natural
                let count = Int(40 + 90 * intensity)                // 40..130
                let speed = lerp(70, 180, intensity)                // px/sec
                let length = lerp(10, 18, intensity)                // drop length

                let t = timeline.date.timeIntervalSinceReferenceDate
                for i in 0..<count {
                    // deterministic randomness per drop
                    let seed = Double(i) * 37.17
                    let x = fmod(seed * 127.1, 1) * size.width
                    // wrap y over a tall range so streams feel continuous
                    let y = fmod((t * speed + seed * 13.0), (size.height + 200)) - 200
                    let rect = CGRect(x: x, y: y, width: 2, height: length)
                    let grad = Gradient(colors: [.cyan, .blue])
                    let shading = GraphicsContext.Shading.linearGradient(
                        grad,
                        startPoint: .zero,
                        endPoint: CGPoint(x: 0, y: rect.height)
                    )
                    ctx.fill(Capsule().path(in: rect), with: shading)
                }
            }
        }
    }
}


private struct FloatingBubblesView: View {
    let isPlaying: Bool
    let energy: Double
    let level: Float

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { ctx, size in
                guard isPlaying else { return }
                let t = timeline.date.timeIntervalSinceReferenceDate
                let count = 12 + Int(energy * 24)
                for i in 0..<count {
                    let seed = Double(i) * 11.3
                    let r = 6.0 + 10.0 * fmod(seed, 1)
                    let x = fmod((seed*53 + t*20*(0.5+energy)), size.width)
                    let y = size.height*0.7 + sin(t*1.2 + seed) * 40 - Double(level)*120
                    let rect = CGRect(x: x, y: y, width: r*2, height: r*2)
                    let shading = GraphicsContext.Shading.radialGradient(
                        Gradient(colors: [.white.opacity(0.7), .white.opacity(0.05)]),
                        center: CGPoint(x: rect.midX, y: rect.midY),
                        startRadius: 0, endRadius: r
                    )
                    ctx.fill(Circle().path(in: rect), with: shading)
                }
            }
        }
    }
}


private struct PianoEQView: View {
    let isPlaying: Bool
    let bins: [Float] // dB (-80..0)

    // smoothed bar heights (0..1)
    @State private var smooth: [CGFloat] = Array(repeating: 0, count: 32)

    var body: some View {
        GeometryReader { geo in
            let count = max(1, bins.count)
            let barW = geo.size.width / CGFloat(count)

            HStack(alignment: .bottom, spacing: barW * 0.15) {
                ForEach(0..<count, id: \.self) { i in
                    let h = (isPlaying ? safeSmooth(i) : 0)

                    Capsule()
                        .fill(LinearGradient(colors: [.mint, .purple],
                                             startPoint: .bottom, endPoint: .top))
                        .frame(width: barW * 0.75,
                               height: max(4, geo.size.height * h))
                        .shadow(color: .mint.opacity(0.3), radius: 5)
                        .animation(.easeOut(duration: 0.12), value: h)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .onAppear {
                if smooth.count != count {
                    smooth = Array(repeating: 0, count: count)
                }
            }
            // iOS 17+: two-parameter onChange (oldValue, newValue)
            .onChange(of: bins) { _, newBins in
                let n = min(smooth.count, newBins.count)
                var updated = smooth
                for i in 0..<n {
                    let target = Self.dbToUnit(newBins[i])
                    let a: CGFloat = target > updated[i] ? 0.28 : 0.18
                    updated[i] = updated[i] * (1 - a) + target * a
                }
                if newBins.count != smooth.count {
                    updated = (0..<newBins.count).map { i in
                        i < smooth.count ? updated[min(i, smooth.count - 1)] : 0
                    }
                }
                smooth = updated
            }
            .onChange(of: isPlaying) { _, playing in
                if !playing {
                    withAnimation(.easeOut(duration: 0.25)) {
                        smooth = smooth.map { _ in 0 }
                    }
                }
            }
        }
    }

    private func safeSmooth(_ i: Int) -> CGFloat {
        (i < smooth.count) ? smooth[i] : 0
    }

    private static func dbToUnit(_ db: Float) -> CGFloat {
        let clamped = max(-80, min(0, db))    // map -80..0 dB -> 0..1
        return CGFloat((clamped + 80) / 80)
    }
}

private struct MelodyRibbonView: View {
    let isPlaying: Bool
    let energy: Double   // mids 0..1
    let level: Float

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { ctx, size in
                guard isPlaying else { return }
                let t = timeline.date.timeIntervalSinceReferenceDate
                let midY = size.height * 0.55
                let amp = 10 + 36 * energy + Double(level) * 80
                var path = Path()
                path.move(to: .init(x: 0, y: midY))
                for x in stride(from: 0.0, through: size.width, by: 3) {
                    let y = midY
                        + sin((x / 60.0) + t * 0.9) * amp
                        + sin((x / 22.0) + t * 1.7) * (amp * 0.25)
                    path.addLine(to: .init(x: x, y: y))
                }
                let stroke = StrokeStyle(lineWidth: 3.0, lineCap: .round, lineJoin: .round)
                let shading = GraphicsContext.Shading.linearGradient(
                    Gradient(colors: [.pink, .purple, .cyan]),
                    startPoint: .zero,
                    endPoint: CGPoint(x: size.width, y: size.height)
                )
                ctx.stroke(path, with: shading, style: stroke)
            }
        }
    }
}

private struct StarTwinkleView: View {
    let isPlaying: Bool
    let glow: Double // 0..1 based on highs

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { ctx, size in
                guard isPlaying else { return }
                let t = timeline.date.timeIntervalSinceReferenceDate
                let count = 80
                for i in 0..<count {
                    let seed = Double(i) * 19.73
                    let x = fmod(seed * 127.1, 1) * size.width
                    let y = fmod(seed * 269.5, 1) * size.height
                    let base = 0.25 + 0.75 * glow
                    let tw = base * (0.6 + 0.4 * (0.5 + 0.5 * sin(t * (0.8 + fmod(seed, 0.7)) + seed)))
                    let r: CGFloat = CGFloat(1.2 + 2.8 * tw)
                    let rect = CGRect(x: x - r, y: y - r, width: r*2, height: r*2)
                    let shading = GraphicsContext.Shading.radialGradient(
                        Gradient(colors: [.white, .white.opacity(0)]),
                        center: CGPoint(x: rect.midX, y: rect.midY),
                        startRadius: 0, endRadius: r
                    )
                    ctx.fill(Circle().path(in: rect), with: shading)
                }
            }
        }
    }
}


private func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

// Average dB (-80..0) → 0..1, for arrays and slices
private extension Array where Element == Float {
    func asDB01() -> Double {
        guard !isEmpty else { return 0 }
        let avg = self.reduce(0, +) / Float(count)
        return Swift.max(0, Swift.min(1, Double((avg + 80) / 80)))
    }
}
private extension ArraySlice where Element == Float {
    func asDB01() -> Double { Array(self).asDB01() }
}



