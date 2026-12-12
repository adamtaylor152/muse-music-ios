import MuseAudio
import MuseCore
import MuseSync
import SwiftUI

struct LibraryView: View {
    @Environment(AppState.self) private var appState
    @State private var tab: LibraryTab = .tracks
    @State private var qualityFilter: TrackQualityFilter = .all

    enum LibraryTab: String, CaseIterable {
        case tracks = "Tracks"
        case albums = "Albums"
        case playlists = "Playlists"
        case artists = "Artists"
    }

    private var filteredTracks: [SyncTrackDto] {
        switch qualityFilter {
        case .all: appState.tracks
        case .hiRes: appState.tracks.filter(\.hiRes)
        case .lossless: appState.tracks.filter(\.lossless)
        case .liked: appState.tracks.filter { appState.isTrackLiked($0.fileId) }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                MuseAmbientBackdrop(tint: MuseTheme.brandIndigo, secondaryTint: MuseTheme.brandViolet, intensity: 0.18)

                VStack(spacing: 0) {
                    Picker("Library Section", selection: $tab) {
                        ForEach(LibraryTab.allCases, id: \.self) { t in
                            Text(t.rawValue).tag(t)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)

                    if tab == .tracks {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(TrackQualityFilter.allCases, id: \.self) { f in
                                    let selected = qualityFilter == f
                                    Button {
                                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                        qualityFilter = f
                                    } label: {
                                        Text(f.label)
                                            .font(.caption.weight(.bold))
                                            .padding(.horizontal, 13)
                                            .padding(.vertical, 7)
                                            .foregroundStyle(selected ? .white : MuseTheme.secondaryText)
                                            .background {
                                                if selected {
                                                    Capsule().fill(MuseTheme.brandGradient)
                                                } else {
                                                    Capsule()
                                                        .fill(MuseTheme.surfaceElevated)
                                                        .overlay(Capsule().stroke(MuseTheme.hairline, lineWidth: 1))
                                                }
                                            }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.bottom, 10)
                        }

                        ScrollView {
                            LazyVStack(spacing: 6) {
                                ForEach(Array(filteredTracks.enumerated()), id: \.element.id) { idx, track in
                                    TrackRowView(track: track) {
                                        appState.player.playTracks(filteredTracks, startIndex: idx)
                                    }
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.bottom, 140)
                        }
                    } else if tab == .albums {
                        let cols = [GridItem(.adaptive(minimum: 152), spacing: 14)]
                        ScrollView {
                            LazyVGrid(columns: cols, spacing: 16) {
                                ForEach(appState.albums) { album in
                                    NavigationLink {
                                        AlbumDetailView(album: album)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 7) {
                                            ArtworkView(urlString: album.coverUrl, seed: album.workId, size: 158, cornerRadius: 14)
                                                .shadow(color: .black.opacity(0.4), radius: 10, y: 5)
                                            Text(album.title)
                                                .font(.subheadline.weight(.semibold))
                                                .lineLimit(1)
                                                .foregroundStyle(MuseTheme.primaryText)
                                            Text(album.artistName)
                                                .font(.caption)
                                                .lineLimit(1)
                                                .foregroundStyle(MuseTheme.secondaryText)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.top, 4)
                            .padding(.bottom, 140)
                        }
                    } else if tab == .playlists {
                        List {
                            ForEach(appState.playlists) { pl in
                                NavigationLink {
                                    PlaylistDetailView(playlist: pl)
                                } label: {
                                    HStack(spacing: 12) {
                                        ArtworkView(urlString: pl.coverUrl, seed: pl.id, size: 50, cornerRadius: 10)
                                        VStack(alignment: .leading, spacing: 3) {
                                            HStack(spacing: 6) {
                                                if pl.pinned {
                                                    Image(systemName: "pin.fill")
                                                        .font(.caption2)
                                                        .foregroundStyle(MuseTheme.brandCyan)
                                                }
                                                Text(pl.title)
                                                    .font(.subheadline.weight(.semibold))
                                                    .foregroundStyle(MuseTheme.primaryText)
                                            }
                                            Text("\(pl.folderName.map { "\($0) · " } ?? "")\(pl.trackCount) songs")
                                                .font(.caption)
                                                .foregroundStyle(MuseTheme.secondaryText)
                                        }
                                    }
                                }
                                .listRowBackground(MuseTheme.surface)
                            }
                        }
                        .scrollContentBackground(.hidden)
                        .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 110) }
                    } else {
                        List {
                            ForEach(appState.artists) { artist in
                                HStack(spacing: 12) {
                                    ArtworkView(urlString: artist.coverUrl, seed: artist.workId, size: 46, cornerRadius: 23)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(artist.name)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(MuseTheme.primaryText)
                                        Text("\(artist.albumCount) \(artist.albumCount == 1 ? "album" : "albums")")
                                            .font(.caption)
                                            .foregroundStyle(MuseTheme.secondaryText)
                                    }
                                }
                                .listRowBackground(MuseTheme.surface)
                            }
                        }
                        .scrollContentBackground(.hidden)
                        .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 110) }
                    }
                }
            }
            .navigationTitle("Your Library")
        }
    }
}

struct TrackRowView: View {
    @Environment(AppState.self) private var appState
    let track: SyncTrackDto
    let onPlay: () -> Void

    var body: some View {
        let isCurrent = appState.player.currentItem?.id == "file:\(track.fileId)"
        HStack(spacing: 12) {
            ArtworkView(urlString: track.coverUrl, seed: track.fileId, size: 48, cornerRadius: 9)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    if isCurrent {
                        Image(systemName: "waveform")
                            .font(.caption2.bold())
                            .foregroundStyle(MuseTheme.brandCyan)
                    }
                    Text(track.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isCurrent ? MuseTheme.brandCyan : MuseTheme.primaryText)
                        .lineLimit(1)
                }
                HStack(spacing: 6) {
                    if appState.isTrackDownloaded(track.fileId) {
                        Image(systemName: "arrow.down.circle.fill")
                            .font(.caption2)
                            .foregroundStyle(MuseTheme.brandCyan)
                    }
                    Text(track.artistName)
                        .font(.caption)
                        .foregroundStyle(MuseTheme.secondaryText)
                        .lineLimit(1)
                    if track.hiRes || track.lossless {
                        QualityBadgePill(text: track.qualityBadge, isHiRes: track.hiRes, isLossless: track.lossless)
                    }
                }
            }
            Spacer()
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                Task { await appState.toggleLike(track) }
            } label: {
                Image(systemName: appState.isTrackLiked(track.fileId) ? "heart.fill" : "heart")
                    .foregroundStyle(appState.isTrackLiked(track.fileId) ? MuseTheme.brandViolet : .white.opacity(0.45))
                    .frame(width: 30, height: 30)
            }
            .buttonStyle(.plain)
            Menu {
                Button { appState.player.playNext(.track(track)) } label: {
                    Label("Play Next", systemImage: "text.line.first.and.arrowtriangle.forward")
                }
                Button { appState.player.appendToQueue(.track(track)) } label: {
                    Label("Add to Queue", systemImage: "text.append")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .foregroundStyle(.white.opacity(0.55))
                    .frame(width: 28, height: 28)
            }
        }
        .padding(.vertical, 5)
        .contentShape(Rectangle())
        .onTapGesture(perform: onPlay)
    }
}

struct AlbumDetailView: View {
    @Environment(AppState.self) private var appState
    let album: SyncAlbumDto
    @State private var songs: [SyncTrackDto] = []

    var body: some View {
        ZStack {
            MuseAmbientBackdrop(tint: MuseTheme.accentColor(for: album.workId), secondaryTint: MuseTheme.brandIndigo, intensity: 0.28)

            ScrollView {
                VStack(spacing: 18) {
                    ArtworkView(urlString: album.coverUrl, seed: album.workId, size: 224, cornerRadius: 18)
                        .shadow(color: MuseTheme.accentColor(for: album.workId).opacity(0.42), radius: 26, y: 12)
                    VStack(spacing: 4) {
                        Text(album.title)
                            .font(.title2.bold())
                            .foregroundStyle(MuseTheme.primaryText)
                            .multilineTextAlignment(.center)
                        Text([album.artistName, album.year.map(String.init)].compactMap { $0 }.joined(separator: " · "))
                            .font(.subheadline)
                            .foregroundStyle(MuseTheme.secondaryText)
                    }
                    HStack(spacing: 12) {
                        Button {
                            if !songs.isEmpty { appState.player.playTracks(songs, startIndex: 0) }
                        } label: {
                            Label("Play", systemImage: "play.fill")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(MusePrimaryButtonStyle(cornerRadius: 14))

                        Button {
                            if !songs.isEmpty { appState.player.playTracks(songs.shuffled(), startIndex: 0) }
                        } label: {
                            Label("Shuffle", systemImage: "shuffle")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(MuseGlassButtonStyle(cornerRadius: 14))

                        let bundleKey = "album:\(album.workId)"
                        let isPinned = appState.isBundlePinned(bundleKey)
                        Button {
                            Task {
                                if isPinned {
                                    await appState.unpinOffline(bundleKey: bundleKey)
                                } else {
                                    await appState.pinOffline(items: [BatchOfflineManifestItemRequest(kind: "album", id: album.workId, mbid: album.mbid)])
                                }
                            }
                        } label: {
                            Image(systemName: isPinned ? "checkmark.circle.fill" : "arrow.down.circle")
                                .font(.title3)
                                .foregroundStyle(isPinned ? MuseTheme.brandCyan : MuseTheme.primaryText)
                                .frame(width: 46, height: 46)
                        }
                        .buttonStyle(MuseGlassButtonStyle(cornerRadius: 14))
                        .accessibilityLabel(isPinned ? "Remove Offline Download" : "Download Album Offline")
                    }

                    LazyVStack(spacing: 6) {
                        ForEach(Array(songs.enumerated()), id: \.element.id) { idx, track in
                            TrackRowView(track: track) {
                                appState.player.playTracks(songs, startIndex: idx)
                            }
                        }
                    }
                }
                .padding(16)
                .padding(.bottom, 140)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task {
            songs = await appState.albumTracks(workId: album.workId)
        }
    }
}

struct PlaylistDetailView: View {
    @Environment(AppState.self) private var appState
    let playlist: SyncPlaylistDto

    var body: some View {
        ZStack {
            MuseAmbientBackdrop(tint: MuseTheme.accentColor(for: playlist.id), secondaryTint: MuseTheme.brandViolet, intensity: 0.26)

            ScrollView {
                VStack(spacing: 18) {
                    ArtworkView(urlString: playlist.coverUrl, seed: playlist.id, size: 204, cornerRadius: 18)
                        .shadow(color: MuseTheme.accentColor(for: playlist.id).opacity(0.38), radius: 24, y: 10)
                    VStack(spacing: 4) {
                        Text(playlist.title)
                            .font(.title2.bold())
                            .foregroundStyle(MuseTheme.primaryText)
                            .multilineTextAlignment(.center)
                        if let desc = playlist.description, !desc.isEmpty {
                            Text(desc)
                                .font(.caption)
                                .foregroundStyle(MuseTheme.secondaryText)
                                .multilineTextAlignment(.center)
                        }
                    }
                    HStack(spacing: 12) {
                        Button {
                            Task { await appState.playPlaylist(playlist, startIndex: 0) }
                        } label: {
                            Label("Play Playlist", systemImage: "play.fill")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(MusePrimaryButtonStyle(cornerRadius: 14))

                        let bundleKey = "playlist:\(playlist.id)"
                        let isPinned = appState.isBundlePinned(bundleKey)
                        Button {
                            Task {
                                if isPinned {
                                    await appState.unpinOffline(bundleKey: bundleKey)
                                } else {
                                    await appState.pinOffline(items: [BatchOfflineManifestItemRequest(kind: "playlist", id: playlist.id)])
                                }
                            }
                        } label: {
                            Image(systemName: isPinned ? "checkmark.circle.fill" : "arrow.down.circle")
                                .font(.title3)
                                .foregroundStyle(isPinned ? MuseTheme.brandCyan : MuseTheme.primaryText)
                                .frame(width: 46, height: 46)
                        }
                        .buttonStyle(MuseGlassButtonStyle(cornerRadius: 14))
                        .accessibilityLabel(isPinned ? "Remove Offline Download" : "Download Playlist Offline")
                    }

                    LazyVStack(spacing: 10) {
                        ForEach(Array(playlist.tracks.enumerated()), id: \.element.id) { idx, pt in
                            HStack(spacing: 12) {
                                ArtworkView(urlString: pt.coverUrl, seed: pt.id, size: 46, cornerRadius: 9)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(pt.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(MuseTheme.primaryText)
                                        .lineLimit(1)
                                    Text(pt.artistName)
                                        .font(.caption)
                                        .foregroundStyle(MuseTheme.secondaryText)
                                        .lineLimit(1)
                                }
                                Spacer()
                                if pt.fileId == nil {
                                    QualityBadgePill(text: "Unowned")
                                }
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                Task { await appState.playPlaylist(playlist, startIndex: idx) }
                            }
                        }
                    }
                }
                .padding(16)
                .padding(.bottom, 140)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}
