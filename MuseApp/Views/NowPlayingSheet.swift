import AVKit
import MuseAudio
import MuseCore
import SwiftUI

struct NowPlayingSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var showLyrics = false
    @State private var showQueue = false
    @State private var showEq = false
    @State private var showSignalPath = false
    @State private var showDevices = false

    var body: some View {
        let player = appState.player
        let item = player.currentItem
        let accent = MuseTheme.accentColor(for: (item?.subtitle ?? "") + (item?.title ?? "muse"))

        GeometryReader { geo in
            // Responsive artwork size so transport controls & bottom utility bar always fit without clipping on iOS 26 sheets
            let maxByHeight = max(180, min(272, geo.size.height * 0.35))
            let maxByWidth = max(180, geo.size.width - 64)
            let artSize = min(maxByHeight, maxByWidth)

            ZStack {
                MuseTheme.background.ignoresSafeArea()

                // Ambient dual-tone obsidian wash
                RadialGradient(
                    colors: [accent.opacity(0.42), MuseTheme.brandIndigo.opacity(0.18), .clear],
                    center: .init(x: 0.5, y: 0.22),
                    startRadius: 20,
                    endRadius: max(geo.size.width, 420)
                )
                .ignoresSafeArea()

                VStack(spacing: 0) {
                    // Subtle native sheet grabber
                    Capsule()
                        .fill(.white.opacity(0.24))
                        .frame(width: 38, height: 4.5)
                        .padding(.top, 10)
                        .padding(.bottom, 8)

                    // Top chrome
                    HStack {
                        Button { dismiss() } label: {
                            Image(systemName: "chevron.down")
                                .font(.system(size: 16, weight: .bold))
                                .frame(width: 36, height: 36)
                                .background(.white.opacity(0.08), in: Circle())
                        }
                        .accessibilityLabel("Close Now Playing")

                        Spacer()

                        Button { showSignalPath = true } label: {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(player.signalPath.isBitPerfect ? MuseTheme.hiResGold : MuseTheme.brandCyan)
                                    .frame(width: 7, height: 7)
                                Text(player.signalPath.sourceLabel)
                                    .font(.caption.weight(.bold))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(.ultraThinMaterial)
                                    .overlay(Capsule().stroke(MuseTheme.hairlineStrong, lineWidth: 0.8))
                            )
                        }
                        .popover(isPresented: $showSignalPath) {
                            SignalPathPopover(path: player.signalPath)
                                .presentationCompactAdaptation(.popover)
                        }

                        Spacer()

                        Menu {
                            ForEach(SleepTimerPreset.allOptions, id: \.self) { preset in
                                Button {
                                    player.setSleepTimer(preset)
                                } label: {
                                    Label(preset.label, systemImage: player.sleepTimerPreset == preset ? "checkmark" : "moon.zzz")
                                }
                            }
                        } label: {
                            Image(systemName: player.sleepTimerPreset == .off ? "moon.zzz" : "moon.zzz.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(player.sleepTimerPreset == .off ? .white : MuseTheme.brandCyan)
                                .frame(width: 36, height: 36)
                                .background(.white.opacity(0.08), in: Circle())
                        }
                    }
                    .foregroundStyle(.white)

                    Spacer(minLength: 10)

                    // Responsive Artwork with ambient glow
                    ArtworkView(
                        urlString: item?.coverUrl,
                        seed: item?.id ?? "muse",
                        size: artSize,
                        cornerRadius: 20
                    )
                    .shadow(color: accent.opacity(0.32), radius: 26, y: 12)
                    .shadow(color: .black.opacity(0.55), radius: 22, y: 14)

                    Spacer(minLength: 12)

                    // Title / Artist / Heart
                    HStack(alignment: .center, spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item?.title ?? "Nothing Playing")
                                .font(.title3.bold())
                                .foregroundStyle(MuseTheme.primaryText)
                                .lineLimit(1)
                            Text(item?.subtitle ?? "")
                                .font(.subheadline)
                                .foregroundStyle(MuseTheme.secondaryText)
                                .lineLimit(1)
                        }
                        Spacer()
                        if let track = item?.trackValue {
                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                Task { await appState.toggleLike(track) }
                            } label: {
                                Image(systemName: appState.isTrackLiked(track.fileId) ? "heart.fill" : "heart")
                                    .font(.system(size: 22, weight: .semibold))
                                    .foregroundStyle(appState.isTrackLiked(track.fileId) ? MuseTheme.brandViolet : .white.opacity(0.72))
                                    .frame(width: 40, height: 40)
                                    .background(.white.opacity(0.07), in: Circle())
                            }
                        }
                    }

                    Spacer(minLength: 12)

                    // Interactive High-DPI Canvas Waveform Scrubber with Sweet Fade Cue Markers
                    VStack(spacing: 6) {
                        if item?.isLiveRadio == true {
                            HStack {
                                QualityBadgePill(text: "● LIVE STREAM", isLossless: true)
                                Spacer()
                            }
                        } else {
                            WaveformScrubberView(
                                peaks: item?.trackValue?.analysis?.waveformPeaks ?? [],
                                progress: player.progress,
                                introFraction: fraction(of: item?.trackValue?.analysis?.introEndSec, in: player.durationSec),
                                outroFraction: fraction(of: item?.trackValue?.analysis?.outroStartSec, in: player.durationSec),
                                accent: MuseTheme.brandIndigo
                            ) { nextFrac in
                                if player.durationSec > 0 {
                                    player.seek(to: nextFrac * player.durationSec)
                                }
                            }
                            .frame(height: 44)

                            HStack {
                                Text(MuseTheme.formatClock(player.currentTimeSec))
                                Spacer()
                                if let rem = player.sleepTimerRemainingSec {
                                    Text("Sleep \(MuseTheme.formatClock(Double(rem)))")
                                        .foregroundStyle(MuseTheme.brandCyan)
                                    Spacer()
                                }
                                Text(MuseTheme.formatClock(player.durationSec))
                            }
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(MuseTheme.secondaryText)
                        }
                    }

                    Spacer(minLength: 12)

                    // Primary Transport Controls
                    HStack(spacing: 24) {
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            player.toggleShuffle()
                        } label: {
                            Image(systemName: "shuffle")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(player.shuffle ? MuseTheme.brandCyan : .white.opacity(0.62))
                                .frame(width: 36, height: 36)
                        }

                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            player.previousTrack()
                        } label: {
                            Image(systemName: "backward.fill")
                                .font(.system(size: 26))
                                .frame(width: 44, height: 44)
                        }

                        Button {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            player.togglePlayPause()
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(MuseTheme.primaryText)
                                    .frame(width: 64, height: 64)
                                    .shadow(color: MuseTheme.brandIndigo.opacity(0.35), radius: 16, y: 6)
                                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                    .font(.system(size: 26, weight: .bold))
                                    .foregroundStyle(MuseTheme.background)
                                    .offset(x: player.isPlaying ? 0 : 2)
                            }
                        }

                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            player.nextTrack(manual: true)
                        } label: {
                            Image(systemName: "forward.fill")
                                .font(.system(size: 26))
                                .frame(width: 44, height: 44)
                        }

                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            player.cycleRepeatMode()
                        } label: {
                            Image(systemName: player.repeatMode == .one ? "repeat.1" : "repeat")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(player.repeatMode == .off ? .white.opacity(0.62) : MuseTheme.brandCyan)
                                .frame(width: 36, height: 36)
                        }
                    }
                    .foregroundStyle(.white)

                    Spacer(minLength: 12)

                    // Bottom Utility Bar: AirPlay 2 | Speakers | Lyrics | EQ | Queue
                    HStack(spacing: 0) {
                        VStack(spacing: 4) {
                            AirPlayRoutePicker()
                                .frame(width: 24, height: 24)
                            Text("AirPlay")
                                .font(.system(size: 10, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)

                        utilityAction(icon: "hifispeaker.2", label: "Speakers", highlighted: appState.activeJam != nil) {
                            showDevices = true
                        }
                        utilityAction(icon: "quote.bubble", label: "Lyrics") {
                            showLyrics = true
                        }
                        utilityAction(icon: "slider.vertical.3", label: "EQ") {
                            showEq = true
                        }
                        utilityAction(icon: "list.bullet", label: "Queue") {
                            showQueue = true
                        }
                    }
                    .foregroundStyle(MuseTheme.primaryText.opacity(0.86))
                    .padding(.vertical, 10)
                    .padding(.horizontal, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(MuseTheme.surface.opacity(0.82))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(MuseTheme.hairline, lineWidth: 1)
                            )
                    )
                    .padding(.bottom, 8)
                }
                .padding(.horizontal, 22)
            }
        }
        .sheet(isPresented: $showLyrics) { LyricsSheetView() }
        .sheet(isPresented: $showEq) { EqualizerSheetView() }
        .sheet(isPresented: $showQueue) { QueueSheetView() }
        .sheet(isPresented: $showDevices) { DevicesAndJamSheet() }
    }

    private func utilityAction(icon: String, label: String, highlighted: Bool = false, action: @escaping () -> Void) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                    .frame(height: 24)
                    .foregroundStyle(highlighted ? MuseTheme.brandCyan : MuseTheme.primaryText.opacity(0.9))
                Text(label)
                    .font(.system(size: 10, weight: .semibold))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func fraction(of cueSec: Double?, in durationSec: Double) -> Double? {
        guard let cueSec, durationSec > 0, cueSec > 0, cueSec < durationSec else { return nil }
        return cueSec / durationSec
    }
}

struct WaveformScrubberView: View {
    let peaks: [Int]
    let progress: Double
    let introFraction: Double?
    let outroFraction: Double?
    let accent: Color
    let onSeek: (Double) -> Void

    @State private var dragFraction: Double?

    private var bars: [Double] {
        if peaks.isEmpty {
            return (0..<72).map { i in 0.25 + 0.55 * abs(sin(Double(i) * 0.42)) }
        }
        let target = 72
        if peaks.count <= target {
            return peaks.map { max(0.08, min(1.0, Double($0) / 255.0)) }
        }
        return (0..<target).map { i in
            let idx = min(peaks.count - 1, (i * peaks.count) / target)
            return max(0.08, min(1.0, Double(peaks[idx]) / 255.0))
        }
    }

    var body: some View {
        let activeFrac = dragFraction ?? progress
        GeometryReader { geo in
            Canvas { ctx, size in
                let barList = bars
                let gap: CGFloat = 2
                let barW = max(2, (size.width - CGFloat(barList.count - 1) * gap) / CGFloat(barList.count))
                let midY = size.height / 2

                let activeGradient = GraphicsContext.Shading.linearGradient(
                    Gradient(colors: [MuseTheme.brandCyan, accent, MuseTheme.brandViolet]),
                    startPoint: CGPoint(x: 0, y: midY),
                    endPoint: CGPoint(x: size.width, y: midY)
                )

                for (i, amp) in barList.enumerated() {
                    let frac = Double(i) / Double(max(1, barList.count - 1))
                    let x = CGFloat(i) * (barW + gap)
                    let h = max(4, size.height * CGFloat(amp))
                    let rect = CGRect(x: x, y: midY - h / 2, width: barW, height: h)
                    let path = Path(roundedRect: rect, cornerRadius: barW / 2)
                    if frac <= activeFrac {
                        ctx.fill(path, with: activeGradient)
                    } else {
                        ctx.fill(path, with: .color(.white.opacity(0.20)))
                    }
                }

                // Sweet Fades cyan intro/outro markers
                for marker in [introFraction, outroFraction].compactMap({ $0 }) {
                    let mx = size.width * CGFloat(marker)
                    var line = Path()
                    line.move(to: CGPoint(x: mx, y: 2))
                    line.addLine(to: CGPoint(x: mx, y: size.height - 2))
                    ctx.stroke(line, with: .color(MuseTheme.sweetFadeCyan.opacity(0.9)), lineWidth: 1.6)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        dragFraction = max(0, min(1, Double(value.location.x / max(1, geo.size.width))))
                    }
                    .onEnded { value in
                        let finalFrac = max(0, min(1, Double(value.location.x / max(1, geo.size.width))))
                        dragFraction = nil
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        onSeek(finalFrac)
                    }
            )
        }
    }
}

private struct SignalPathPopover: View {
    let path: SignalPathSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Signal Path").font(.headline)
                Spacer()
                QualityBadgePill(text: path.isBitPerfect ? "BIT-PERFECT" : "ENHANCED", isHiRes: path.isBitPerfect, isLossless: !path.isBitPerfect)
            }
            Divider()
            row("Source", path.sourceLabel)
            row("Transport", path.transportLabel)
            row("Loudness", path.loudnessLabel)
            row("Equalizer", path.eqLabel)
            row("Output", path.outputRouteLabel)
        }
        .padding(16)
        .frame(minWidth: 270)
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.caption.weight(.semibold))
        }
    }
}

private struct AirPlayRoutePicker: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let view = AVRoutePickerView()
        view.tintColor = .white
        view.activeTintColor = UIColor(MuseTheme.brandCyan)
        view.prioritizesVideoDevices = false
        return view
    }
    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {}
}

private struct QueueSheetView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(Array(appState.player.queue.enumerated()), id: \.offset) { idx, item in
                    let isCur = idx == appState.player.currentIndex
                    HStack(spacing: 12) {
                        ArtworkView(urlString: item.coverUrl, seed: item.id, size: 42, cornerRadius: 8)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(isCur ? MuseTheme.brandCyan : MuseTheme.primaryText)
                                .lineLimit(1)
                            Text(item.subtitle).font(.caption).foregroundStyle(MuseTheme.secondaryText).lineLimit(1)
                        }
                        Spacer()
                        if isCur {
                            Image(systemName: "waveform").foregroundStyle(MuseTheme.brandCyan)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { appState.player.jumpToQueueIndex(idx) }
                    .listRowBackground(MuseTheme.surface)
                }
                .onMove { from, to in
                    guard let src = from.first else { return }
                    let dst = to > src ? to - 1 : to
                    appState.player.moveQueueItem(from: src, to: dst)
                }
                .onDelete { offsets in
                    for idx in offsets.sorted(by: >) {
                        appState.player.removeQueueItem(at: idx)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(MuseTheme.background.ignoresSafeArea())
            .navigationTitle("Up Next (\(appState.player.queue.count))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { EditButton() }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}
