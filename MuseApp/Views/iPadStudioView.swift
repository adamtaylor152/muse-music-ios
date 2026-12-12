import MuseAudio
import MuseCore
import SwiftUI

/// Adaptive 3-Column iPadOS Studio mirroring Muse Web Studio:
/// Left Library Sidebar | Center Stage | Right Contextual Inspector (Now Playing / Lyrics / Queue / Devices)
/// plus a persistent bottom player dock & keyboard shortcuts.
/// Automatically hides the right inspector when window width < 1000pt (e.g. 11" iPad Portrait) so the center stage stays spacious.
struct iPadStudioView: View {
    @Environment(AppState.self) private var appState
    @State private var selection: SidebarDestination? = .home
    @State private var inspectorTab: InspectorTab = .nowPlaying
    @State private var showInspector = true
    @State private var lastWideLayout: Bool?
    @State private var showDevices = false

    enum SidebarDestination: Hashable {
        case home
        case search
        case library
        case radio
        case downloads
        case playlist(String)
    }

    enum InspectorTab: String, CaseIterable {
        case nowPlaying = "Playing"
        case lyrics = "Lyrics"
        case queue = "Queue"
    }

    var body: some View {
        @Bindable var state = appState

        GeometryReader { geo in
            let isWideLayout = geo.size.width >= 1000

            VStack(spacing: 0) {
                NavigationSplitView {
                    List(selection: $selection) {
                        Section {
                            Label("Home", systemImage: "house.fill").tag(SidebarDestination.home)
                            Label("Search", systemImage: "magnifyingglass").tag(SidebarDestination.search)
                            Label("Your Library", systemImage: "square.stack.fill").tag(SidebarDestination.library)
                            Label("Live Radio", systemImage: "dot.radiowaves.left.and.right").tag(SidebarDestination.radio)
                            Label("Downloads (\(appState.offlineBundles.count))", systemImage: "arrow.down.circle.fill")
                                .tag(SidebarDestination.downloads)
                        } header: {
                            MuseBrandLockup(iconSize: 22, titleSize: 17)
                                .textCase(nil)
                                .padding(.bottom, 6)
                        }

                        if !appState.playlists.isEmpty {
                            Section("Playlists") {
                                ForEach(appState.playlists) { pl in
                                    Label(pl.title, systemImage: pl.pinned ? "pin.fill" : "music.note.list")
                                        .tag(SidebarDestination.playlist(pl.id))
                                }
                            }
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .background(MuseTheme.surface.ignoresSafeArea())
                    .navigationTitle("Studio")
                    .navigationBarTitleDisplayMode(.inline)
                } detail: {
                    HStack(spacing: 0) {
                        // Center Stage
                        Group {
                            switch selection ?? .home {
                            case .home:
                                HomeView(onOpenLibraryTab: { selection = .library })
                            case .search:
                                SearchView()
                            case .library:
                                LibraryView()
                            case .radio:
                                RadioView()
                            case .downloads:
                                AudioSettingsAndDownloadsView()
                            case .playlist(let id):
                                if let pl = appState.playlists.first(where: { $0.id == id }) {
                                    PlaylistDetailView(playlist: pl)
                                } else {
                                    HomeView(onOpenLibraryTab: { selection = .library })
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        // Right Contextual Panel (Column 3)
                        if showInspector {
                            Rectangle()
                                .fill(MuseTheme.hairline)
                                .frame(width: 1)
                            VStack(spacing: 0) {
                                Picker("Inspector", selection: $inspectorTab) {
                                    ForEach(InspectorTab.allCases, id: \.self) { t in
                                        Text(t.rawValue).tag(t)
                                    }
                                }
                                .pickerStyle(.segmented)
                                .padding(12)

                                switch inspectorTab {
                                case .nowPlaying:
                                    iPadInspectorNowPlaying()
                                case .lyrics:
                                    LyricsSheetView()
                                case .queue:
                                    iPadInlineQueue()
                                }
                            }
                            .frame(width: isWideLayout ? 320 : 290)
                            .background(MuseTheme.surface)
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                        }
                    }
                }
                .tint(MuseTheme.brandIndigo)

                // Persistent Bottom Studio Player Bar
                iPadBottomPlayerDock(
                    showInspector: $showInspector,
                    showDevices: $showDevices
                )
            }
            .background(MuseTheme.background.ignoresSafeArea())
            .onAppear {
                if lastWideLayout == nil {
                    showInspector = isWideLayout
                    lastWideLayout = isWideLayout
                }
            }
            .onChange(of: isWideLayout) { _, nextWide in
                if lastWideLayout != nextWide {
                    lastWideLayout = nextWide
                    withAnimation(.spring(duration: 0.28)) {
                        showInspector = nextWide
                    }
                }
            }
        }
        .sheet(isPresented: $state.nowPlayingPresented) {
            NowPlayingSheet()
                .presentationDragIndicator(.hidden)
        }
        .sheet(isPresented: $showDevices) { DevicesAndJamSheet() }
    }
}

private struct iPadInspectorNowPlaying: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        let player = appState.player
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let item = player.currentItem {
                    ArtworkView(urlString: item.coverUrl, seed: item.id, size: 268, cornerRadius: 16)
                        .shadow(color: MuseTheme.accentColor(for: item.id).opacity(0.28), radius: 22, y: 10)
                        .frame(maxWidth: .infinity)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title)
                            .font(.title3.bold())
                            .foregroundStyle(MuseTheme.primaryText)
                        Text(item.subtitle)
                            .font(.subheadline)
                            .foregroundStyle(MuseTheme.secondaryText)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Signal Path")
                                .font(.caption.bold())
                                .foregroundStyle(MuseTheme.brandCyan)
                            Spacer()
                            QualityBadgePill(
                                text: player.signalPath.isBitPerfect ? "BIT-PERFECT" : "ENHANCED",
                                isHiRes: player.signalPath.isBitPerfect,
                                isLossless: !player.signalPath.isBitPerfect
                            )
                        }
                        Divider().overlay(MuseTheme.hairline)
                        LabeledContent("Source", value: player.signalPath.sourceLabel)
                        LabeledContent("Transport", value: player.signalPath.transportLabel)
                        LabeledContent("Loudness", value: player.signalPath.loudnessLabel)
                        LabeledContent("EQ", value: player.signalPath.eqLabel)
                        LabeledContent("Output", value: player.signalPath.outputRouteLabel)
                    }
                    .font(.caption)
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(MuseTheme.surfaceElevated)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(MuseTheme.hairline, lineWidth: 1)
                            )
                    )
                } else {
                    VStack(spacing: 12) {
                        MuseLogoMark(size: 44, showTileBackground: true)
                        Text("Nothing Playing")
                            .font(.headline)
                            .foregroundStyle(MuseTheme.primaryText)
                        Text("Select a track, album, or radio station to start listening.")
                            .font(.subheadline)
                            .foregroundStyle(MuseTheme.secondaryText)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 48)
                }
            }
            .padding(16)
        }
    }
}

private struct iPadInlineQueue: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        List {
            ForEach(Array(appState.player.queue.enumerated()), id: \.offset) { idx, item in
                let isCurrent = idx == appState.player.currentIndex
                HStack(spacing: 10) {
                    ArtworkView(urlString: item.coverUrl, seed: item.id, size: 36, cornerRadius: 7)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.title)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(isCurrent ? MuseTheme.brandCyan : MuseTheme.primaryText)
                            .lineLimit(1)
                        Text(item.subtitle).font(.caption2).foregroundStyle(MuseTheme.secondaryText).lineLimit(1)
                    }
                    Spacer()
                    if isCurrent {
                        Image(systemName: "waveform")
                            .font(.caption)
                            .foregroundStyle(MuseTheme.brandCyan)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture { appState.player.jumpToQueueIndex(idx) }
                .listRowBackground(MuseTheme.surface)
            }
        }
        .scrollContentBackground(.hidden)
    }
}

private struct iPadBottomPlayerDock: View {
    @Environment(AppState.self) private var appState
    @Binding var showInspector: Bool
    @Binding var showDevices: Bool

    var body: some View {
        let player = appState.player
        let item = player.currentItem

        VStack(spacing: 0) {
            // Spectrum hairline progress strip
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle().fill(MuseTheme.hairline)
                    if item != nil {
                        Rectangle()
                            .fill(MuseTheme.brandGradientHorizontal)
                            .frame(width: item?.isLiveRadio == true ? geo.size.width : geo.size.width * max(0, min(1, player.progress)))
                    }
                }
            }
            .frame(height: 2.5)

            HStack(spacing: 18) {
                HStack(spacing: 12) {
                    ArtworkView(urlString: item?.coverUrl, seed: item?.id ?? "idle", size: 46, cornerRadius: 9)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item?.title ?? "Muse Music")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(MuseTheme.primaryText)
                            .lineLimit(1)
                        Text(item?.subtitle ?? "Ready to play")
                            .font(.caption)
                            .foregroundStyle(MuseTheme.secondaryText)
                            .lineLimit(1)
                    }
                }
                .frame(width: 240, alignment: .leading)
                .contentShape(Rectangle())
                .onTapGesture { if item != nil { appState.nowPlayingPresented = true } }

                Spacer()

                HStack(spacing: 20) {
                    Button { player.previousTrack() } label: {
                        Image(systemName: "backward.fill")
                            .font(.system(size: 18))
                    }
                    .keyboardShortcut(.leftArrow, modifiers: .command)

                    Button { player.togglePlayPause() } label: {
                        ZStack {
                            Circle()
                                .fill(MuseTheme.primaryText)
                                .frame(width: 38, height: 38)
                            Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(MuseTheme.background)
                                .offset(x: player.isPlaying ? 0 : 1.5)
                        }
                    }
                    .keyboardShortcut(.space, modifiers: [])

                    Button { player.nextTrack(manual: true) } label: {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 18))
                    }
                    .keyboardShortcut(.rightArrow, modifiers: .command)
                }
                .foregroundStyle(.white)

                Spacer()

                HStack(spacing: 12) {
                    if item != nil && item?.isLiveRadio == false {
                        Text("\(MuseTheme.formatClock(player.currentTimeSec)) / \(MuseTheme.formatClock(player.durationSec))")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(MuseTheme.secondaryText)
                    }

                    Button { showDevices = true } label: {
                        Label("Speakers", systemImage: "hifispeaker.2")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(MuseTheme.surfaceHighlight)
                                    .overlay(Capsule().stroke(MuseTheme.hairlineStrong, lineWidth: 0.8))
                            )
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(MuseTheme.primaryText)

                    Button {
                        withAnimation(.spring(duration: 0.25)) {
                            showInspector.toggle()
                        }
                    } label: {
                        Image(systemName: "sidebar.right")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(showInspector ? MuseTheme.brandCyan : MuseTheme.secondaryText)
                            .frame(width: 32, height: 32)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(showInspector ? MuseTheme.brandIndigo.opacity(0.22) : Color.clear)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(showInspector ? "Hide Inspector" : "Show Inspector")
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(MuseTheme.surfaceElevated)
        }
    }
}
