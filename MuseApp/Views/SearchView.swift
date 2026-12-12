import MuseCore
import MuseSync
import SwiftUI

struct SearchView: View {
    @Environment(AppState.self) private var appState
    @State private var query = ""
    @State private var results = LocalSearchResults(tracks: [], albums: [], artists: [], playlists: [], radioStations: [])

    private let browseCols = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationStack {
            ZStack {
                MuseAmbientBackdrop(tint: MuseTheme.brandCyan, secondaryTint: MuseTheme.brandIndigo, intensity: 0.16)

                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Browse Your Library")
                                    .font(.headline)
                                    .foregroundStyle(MuseTheme.primaryText)
                                Text("\(appState.stats.totalTracks) synced tracks · \(appState.stats.totalAlbums) albums · instant offline search")
                                    .font(.caption)
                                    .foregroundStyle(MuseTheme.secondaryText)
                            }

                            LazyVGrid(columns: browseCols, spacing: 12) {
                                browseTile(
                                    title: "Hi-Res Audio",
                                    subtitle: "\(appState.stats.hiResTracks) tracks",
                                    icon: "sparkles",
                                    colors: [MuseTheme.hiResGold.opacity(0.45), MuseTheme.surfaceElevated]
                                ) {
                                    let hiRes = appState.tracks.filter(\.hiRes)
                                    if !hiRes.isEmpty { appState.player.playTracks(hiRes, startIndex: 0) }
                                }
                                browseTile(
                                    title: "Lossless FLAC",
                                    subtitle: "\(appState.stats.losslessTracks) tracks",
                                    icon: "waveform",
                                    colors: [MuseTheme.brandCyan.opacity(0.45), MuseTheme.surfaceElevated]
                                ) {
                                    let lossless = appState.tracks.filter(\.lossless)
                                    if !lossless.isEmpty { appState.player.playTracks(lossless, startIndex: 0) }
                                }
                                browseTile(
                                    title: "Liked Songs",
                                    subtitle: "\(appState.stats.likedCount) favorites",
                                    icon: "heart.fill",
                                    colors: [MuseTheme.brandViolet.opacity(0.50), MuseTheme.surfaceElevated]
                                ) {
                                    appState.playLikedSongs()
                                }
                                browseTile(
                                    title: "Saved Radio",
                                    subtitle: "\(appState.radioStations.count) stations",
                                    icon: "dot.radiowaves.left.and.right",
                                    colors: [MuseTheme.brandIndigo.opacity(0.50), MuseTheme.surfaceElevated]
                                ) {
                                    if let first = appState.radioStations.first {
                                        appState.player.playRadio(first)
                                    }
                                }
                            }
                        }
                        .padding(16)
                        .padding(.bottom, 140)
                    }
                } else {
                    List {
                        if !results.tracks.isEmpty {
                            Section("Tracks") {
                                ForEach(Array(results.tracks.enumerated()), id: \.element.id) { idx, track in
                                    TrackRowView(track: track) {
                                        appState.player.playTracks(results.tracks, startIndex: idx)
                                    }
                                    .listRowBackground(MuseTheme.surface)
                                }
                            }
                        }
                        if !results.albums.isEmpty {
                            Section("Albums") {
                                ForEach(results.albums) { album in
                                    NavigationLink {
                                        AlbumDetailView(album: album)
                                    } label: {
                                        HStack(spacing: 12) {
                                            ArtworkView(urlString: album.coverUrl, seed: album.workId, size: 46, cornerRadius: 9)
                                            VStack(alignment: .leading) {
                                                Text(album.title).font(.subheadline.weight(.semibold))
                                                Text(album.artistName).font(.caption).foregroundStyle(MuseTheme.secondaryText)
                                            }
                                        }
                                    }
                                    .listRowBackground(MuseTheme.surface)
                                }
                            }
                        }
                        if !results.playlists.isEmpty {
                            Section("Playlists") {
                                ForEach(results.playlists) { pl in
                                    NavigationLink {
                                        PlaylistDetailView(playlist: pl)
                                    } label: {
                                        HStack(spacing: 12) {
                                            ArtworkView(urlString: pl.coverUrl, seed: pl.id, size: 46, cornerRadius: 9)
                                            VStack(alignment: .leading) {
                                                Text(pl.title).font(.subheadline.weight(.semibold))
                                                Text("\(pl.trackCount) songs").font(.caption).foregroundStyle(MuseTheme.secondaryText)
                                            }
                                        }
                                    }
                                    .listRowBackground(MuseTheme.surface)
                                }
                            }
                        }
                        if !results.radioStations.isEmpty {
                            Section("Saved Radio") {
                                ForEach(results.radioStations) { st in
                                    Button {
                                        appState.player.playRadio(st)
                                    } label: {
                                        HStack {
                                            Label(st.name, systemImage: "dot.radiowaves.left.and.right")
                                            Spacer()
                                            QualityBadgePill(text: "LIVE", isLossless: true)
                                        }
                                    }
                                    .listRowBackground(MuseTheme.surface)
                                }
                            }
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 110) }
                }
            }
            .navigationTitle("Search")
            .searchable(text: $query, prompt: "Songs, artists, albums, playlists…")
            .onChange(of: query) { _, newValue in
                Task {
                    results = await appState.searchLocal(query: newValue)
                }
            }
        }
    }

    private func browseTile(title: String, subtitle: String, icon: String, colors: [Color], action: @escaping () -> Void) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon)
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                Spacer()
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.bold())
                        .foregroundStyle(MuseTheme.primaryText)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(MuseTheme.primaryText.opacity(0.72))
                }
            }
            .frame(maxWidth: .infinity, minHeight: 104, alignment: .leading)
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(MuseTheme.hairlineStrong, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
