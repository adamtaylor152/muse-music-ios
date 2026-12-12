import MuseAudio
import MuseCore
import SwiftUI

struct MainTabView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var selectedTab = 0
    @State private var showDevices = false

    var body: some View {
        if horizontalSizeClass == .regular {
            iPadStudioView()
        } else {
            compactPhoneLayout
        }
    }

    private var compactPhoneLayout: some View {
        @Bindable var state = appState

        return ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                HomeView(onOpenLibraryTab: { selectedTab = 2 })
                    .tabItem { Label("Home", systemImage: "house.fill") }
                    .tag(0)

                SearchView()
                    .tabItem { Label("Search", systemImage: "magnifyingglass") }
                    .tag(1)

                LibraryView()
                    .tabItem { Label("Library", systemImage: "square.stack.fill") }
                    .tag(2)

                RadioView()
                    .tabItem { Label("Radio", systemImage: "dot.radiowaves.left.and.right") }
                    .tag(3)

                AudioSettingsAndDownloadsView()
                    .tabItem { Label("Downloads", systemImage: "arrow.down.circle.fill") }
                    .tag(4)
            }
            .tint(MuseTheme.brandIndigo)

            if let current = appState.player.currentItem {
                SwipeableMiniPlayer(item: current, onOpenDevices: { showDevices = true })
                    .padding(.horizontal, 12)
                    // Extra bottom clearance above iOS 26's floating Liquid Glass tab bar
                    .padding(.bottom, 68)
            }
        }
        .sheet(isPresented: $state.nowPlayingPresented) {
            NowPlayingSheet()
                .presentationDragIndicator(.hidden)
        }
        .sheet(isPresented: $showDevices) {
            DevicesAndJamSheet()
        }
    }
}

private struct SwipeableMiniPlayer: View {
    @Environment(AppState.self) private var appState
    let item: PlayableItem
    let onOpenDevices: () -> Void
    @State private var dragX: CGFloat = 0

    var body: some View {
        let accent = MuseTheme.accentColor(for: item.subtitle + item.title)
        VStack(spacing: 0) {
            HStack(spacing: 11) {
                ArtworkView(urlString: item.coverUrl, seed: item.id, size: 42, cornerRadius: 9)
                    .shadow(color: .black.opacity(0.35), radius: 6, y: 2)

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(MuseTheme.primaryText)
                        .lineLimit(1)
                    HStack(spacing: 5) {
                        if item.isLiveRadio {
                            Circle()
                                .fill(MuseTheme.brandCyan)
                                .frame(width: 6, height: 6)
                        }
                        Text(item.subtitle)
                            .font(.caption)
                            .foregroundStyle(MuseTheme.secondaryText)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 4)

                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onOpenDevices()
                } label: {
                    Image(systemName: "hifispeaker.2")
                        .foregroundStyle(appState.activeJam != nil ? MuseTheme.brandCyan : MuseTheme.primaryText.opacity(0.82))
                        .font(.system(size: 16, weight: .medium))
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Speakers & Connect")

                if let track = item.trackValue {
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        Task { await appState.toggleLike(track) }
                    } label: {
                        Image(systemName: appState.isTrackLiked(track.fileId) ? "heart.fill" : "heart")
                            .foregroundStyle(appState.isTrackLiked(track.fileId) ? MuseTheme.brandViolet : MuseTheme.primaryText.opacity(0.82))
                            .font(.system(size: 17, weight: .medium))
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Like track")
                }

                Button {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    appState.player.togglePlayPause()
                } label: {
                    Image(systemName: appState.player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(
                            Circle()
                                .fill(MuseTheme.brandGradient)
                                .opacity(0.92)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(appState.player.isPlaying ? "Pause" : "Play")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            // Tri-Media spectrum hairline progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle().fill(.white.opacity(0.10))
                    Rectangle()
                        .fill(MuseTheme.brandGradientHorizontal)
                        .frame(width: item.isLiveRadio ? geo.size.width : geo.size.width * max(0, min(1, appState.player.progress)))
                }
            }
            .frame(height: 2.5)
        }
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(MuseTheme.surfaceElevated.opacity(0.84))
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [accent.opacity(0.24), MuseTheme.brandIndigo.opacity(0.10), .clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(MuseTheme.hairlineStrong, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.55), radius: 18, y: 8)
        .offset(x: dragX * 0.35)
        .onTapGesture {
            appState.nowPlayingPresented = true
        }
        .gesture(
            DragGesture(minimumDistance: 20)
                .onChanged { value in
                    if abs(value.translation.width) > abs(value.translation.height) {
                        dragX = value.translation.width
                    }
                }
                .onEnded { value in
                    if value.translation.height < -40 {
                        appState.nowPlayingPresented = true
                    } else if value.translation.width < -65 {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        appState.player.nextTrack(manual: true)
                    } else if value.translation.width > 65 {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        appState.player.previousTrack()
                    }
                    withAnimation(.spring(duration: 0.25)) { dragX = 0 }
                }
        )
    }
}
