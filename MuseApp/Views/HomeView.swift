import MuseCore
import SwiftUI

struct HomeView: View {
    @Environment(AppState.self) private var appState
    let onOpenLibraryTab: () -> Void

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "Good morning" }
        if hour < 18 { return "Good afternoon" }
        return "Good evening"
    }

    private let quickCols = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        NavigationStack {
            ZStack {
                MuseAmbientBackdrop(tint: MuseTheme.brandViolet, secondaryTint: MuseTheme.brandIndigo, intensity: 0.22)

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        // Branded App Header + Live Fidelity & Route Status
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(alignment: .center) {
                                MuseBrandLockup(iconSize: 28, titleSize: 21)
                                Spacer()
                                Button {
                                    Task { await appState.syncNow() }
                                } label: {
                                    Group {
                                        if appState.isSyncing {
                                            ProgressView().controlSize(.small).tint(MuseTheme.brandCyan)
                                        } else {
                                            Image(systemName: "arrow.triangle.2.circlepath")
                                                .font(.system(size: 15, weight: .semibold))
                                                .foregroundStyle(MuseTheme.primaryText)
                                        }
                                    }
                                    .frame(width: 34, height: 34)
                                    .background(
                                        Circle()
                                            .fill(MuseTheme.surfaceElevated)
                                            .overlay(Circle().stroke(MuseTheme.hairline, lineWidth: 1))
                                    )
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Sync library")
                            }

                            Text(greeting)
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                                .foregroundStyle(MuseTheme.primaryText)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 7) {
                                    QualityBadgePill(
                                        text: appState.activeRoute == .lan ? "● LAN DIRECT" : appState.activeRoute.rawValue.uppercased(),
                                        isConnected: appState.activeRoute == .lan
                                    )
                                    QualityBadgePill(
                                        text: "\(appState.stats.losslessPercent)% Lossless",
                                        isLossless: true
                                    )
                                    if appState.stats.hiResTracks > 0 {
                                        QualityBadgePill(text: "✦ \(appState.stats.hiResTracks) Hi-Res", isHiRes: true)
                                    }
                                }
                            }
                        }

                        // 6-Tile Quick-Access Grid
                        LazyVGrid(columns: quickCols, spacing: 10) {
                            QuickAccessTile(
                                title: "Liked Songs",
                                coverUrl: nil,
                                seed: "liked",
                                isLikedTile: true
                            ) {
                                let likedTracks = appState.tracks.filter { appState.isTrackLiked($0.fileId) }
                                if !likedTracks.isEmpty {
                                    appState.player.playTracks(likedTracks, startIndex: 0)
                                } else {
                                    onOpenLibraryTab()
                                }
                            }

                            ForEach(appState.playlists.prefix(3)) { pl in
                                QuickAccessTile(title: pl.title, coverUrl: pl.coverUrl, seed: pl.id, isLikedTile: false) {
                                    Task { await appState.playPlaylist(pl) }
                                }
                            }

                            ForEach(appState.albums.prefix(max(0, 5 - min(3, appState.playlists.count)))) { album in
                                QuickAccessTile(title: album.title, coverUrl: album.coverUrl, seed: album.workId, isLikedTile: false) {
                                    Task {
                                        let songs = await appState.albumTracks(workId: album.workId)
                                        if !songs.isEmpty { appState.player.playTracks(songs, startIndex: 0) }
                                    }
                                }
                            }
                        }

                        // Smart Home Room Presets Strip (Protocol v1.1)
                        if !appState.roomPresets.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Room Presets")
                                    .font(.title3.bold())
                                    .foregroundStyle(MuseTheme.primaryText)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 10) {
                                        ForEach(appState.roomPresets) { preset in
                                            Button {
                                                Task { await appState.runRoomPreset(preset) }
                                            } label: {
                                                HStack(spacing: 7) {
                                                    Image(systemName: "hifispeaker.2.fill")
                                                        .font(.caption)
                                                        .foregroundStyle(MuseTheme.brandCyan)
                                                    Text(preset.name)
                                                        .font(.subheadline.weight(.semibold))
                                                        .foregroundStyle(MuseTheme.primaryText)
                                                    if let vol = preset.volume {
                                                        Text("\(vol)%")
                                                            .font(.caption2.weight(.medium))
                                                            .foregroundStyle(MuseTheme.secondaryText)
                                                    }
                                                }
                                                .padding(.horizontal, 14)
                                                .padding(.vertical, 9)
                                                .background(
                                                    Capsule()
                                                        .fill(MuseTheme.surfaceElevated)
                                                        .overlay(Capsule().stroke(MuseTheme.hairline, lineWidth: 1))
                                                )
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                        }

                        // Auto-Generated Daily Mixes Shelf (Protocol v1.1)
                        if !appState.dailyMixes.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Daily Mixes")
                                    .font(.title3.bold())
                                    .foregroundStyle(MuseTheme.primaryText)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    LazyHStack(spacing: 14) {
                                        ForEach(appState.dailyMixes) { mix in
                                            Button {
                                                appState.playDailyMix(mix)
                                            } label: {
                                                VStack(alignment: .leading, spacing: 7) {
                                                    ArtworkView(urlString: mix.covers.first, seed: mix.id, size: 148, cornerRadius: 14)
                                                        .shadow(color: .black.opacity(0.45), radius: 10, y: 5)
                                                    Text(mix.title)
                                                        .font(.subheadline.weight(.semibold))
                                                        .lineLimit(1)
                                                        .foregroundStyle(MuseTheme.primaryText)
                                                    Text(mix.subtitle)
                                                        .font(.caption)
                                                        .lineLimit(1)
                                                        .foregroundStyle(MuseTheme.secondaryText)
                                                }
                                                .frame(width: 148)
                                            }
                                            .buttonStyle(.plain)
                                            .contextMenu {
                                                Button {
                                                    appState.playDailyMix(mix)
                                                } label: {
                                                    Label("Play Mix", systemImage: "play.fill")
                                                }
                                                Button {
                                                    Task { await appState.saveDailyMix(mix) }
                                                } label: {
                                                    Label("Save as Playlist", systemImage: "text.badge.plus")
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Recently Added Albums Shelf
                        if !appState.albums.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("Recently Added Albums")
                                        .font(.title3.bold())
                                        .foregroundStyle(MuseTheme.primaryText)
                                    Spacer()
                                    Button("See All") { onOpenLibraryTab() }
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(MuseTheme.brandCyan)
                                }
                                ScrollView(.horizontal, showsIndicators: false) {
                                    LazyHStack(spacing: 14) {
                                        ForEach(appState.albums.prefix(16)) { album in
                                            NavigationLink {
                                                AlbumDetailView(album: album)
                                            } label: {
                                                VStack(alignment: .leading, spacing: 7) {
                                                    ArtworkView(urlString: album.coverUrl, seed: album.workId, size: 148, cornerRadius: 14)
                                                        .shadow(color: .black.opacity(0.45), radius: 10, y: 5)
                                                    Text(album.title)
                                                        .font(.subheadline.weight(.semibold))
                                                        .lineLimit(1)
                                                        .foregroundStyle(MuseTheme.primaryText)
                                                    Text(album.artistName)
                                                        .font(.caption)
                                                        .lineLimit(1)
                                                        .foregroundStyle(MuseTheme.secondaryText)
                                                }
                                                .frame(width: 148)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                        }

                        // Recently Added Tracks
                        if !appState.tracks.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text("Jump Back In")
                                        .font(.title3.bold())
                                        .foregroundStyle(MuseTheme.primaryText)
                                    Spacer()
                                    Button {
                                        appState.player.playTracks(Array(appState.tracks.prefix(50)), startIndex: 0)
                                    } label: {
                                        Label("Play All", systemImage: "play.fill")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(MuseTheme.brandGradient, in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }

                                VStack(spacing: 2) {
                                    ForEach(Array(appState.tracks.prefix(15).enumerated()), id: \.element.id) { idx, track in
                                        TrackRowView(track: track) {
                                            appState.player.playTracks(Array(appState.tracks.prefix(50)), startIndex: idx)
                                        }
                                        if idx < min(14, appState.tracks.count - 1) {
                                            Divider()
                                                .overlay(MuseTheme.hairline)
                                                .padding(.leading, 60)
                                        }
                                    }
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(MuseTheme.surface)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                .stroke(MuseTheme.hairline, lineWidth: 1)
                                        )
                                )
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 140)
                }
            }
            .refreshable {
                await appState.syncNow()
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

private struct QuickAccessTile: View {
    let title: String
    let coverUrl: String?
    let seed: String
    let isLikedTile: Bool
    let action: () -> Void

    var body: some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            HStack(spacing: 10) {
                if isLikedTile {
                    ZStack {
                        MuseTheme.brandGradient
                        Image(systemName: "heart.fill")
                            .foregroundStyle(.white)
                            .font(.system(size: 18, weight: .bold))
                    }
                    .frame(width: 54, height: 54)
                } else {
                    ArtworkView(urlString: coverUrl, seed: seed, size: 54, cornerRadius: 0)
                }
                Text(title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(MuseTheme.primaryText)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 4)
            }
            .frame(height: 54)
            .background(MuseTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(MuseTheme.hairline, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
