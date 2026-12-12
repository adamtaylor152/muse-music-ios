import MuseCore
import SwiftUI

struct RadioView: View {
    @Environment(AppState.self) private var appState
    @State private var query = ""
    @State private var selectedTag: String?
    @State private var directory: [RadioDirectoryStationDto] = []
    @State private var loading = false

    private let tags = ["lofi", "jazz", "ambient", "electronic", "indie", "classical", "rock", "chillout"]

    var body: some View {
        NavigationStack {
            ZStack {
                MuseAmbientBackdrop(tint: MuseTheme.brandCyan, secondaryTint: MuseTheme.brandViolet, intensity: 0.18)

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        if !appState.radioStations.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Saved Stations")
                                    .font(.title3.bold())
                                    .foregroundStyle(MuseTheme.primaryText)
                                ForEach(appState.radioStations) { st in
                                    HStack(spacing: 12) {
                                        ArtworkView(urlString: st.favicon, seed: st.id, size: 46, cornerRadius: 10)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(st.name)
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundStyle(MuseTheme.primaryText)
                                                .lineLimit(1)
                                            Text([st.country, st.codec].compactMap { $0 }.joined(separator: " · "))
                                                .font(.caption)
                                                .foregroundStyle(MuseTheme.secondaryText)
                                        }
                                        Spacer()
                                        Button {
                                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                            appState.player.playRadio(st)
                                        } label: {
                                            Image(systemName: "play.fill")
                                                .font(.caption.bold())
                                                .foregroundStyle(.white)
                                                .frame(width: 34, height: 34)
                                                .background(MuseTheme.brandGradient, in: Circle())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    .padding(12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .fill(MuseTheme.surface)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                    .stroke(MuseTheme.hairline, lineWidth: 1)
                                            )
                                    )
                                }
                            }
                        }

                        // Worldwide Radio Browser Directory
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Discover Worldwide Radio")
                                .font(.title3.bold())
                                .foregroundStyle(MuseTheme.primaryText)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(tags, id: \.self) { tag in
                                        let isSelected = selectedTag == tag
                                        Button {
                                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                            selectedTag = isSelected ? nil : tag
                                            Task { await loadDirectory() }
                                        } label: {
                                            Text("#\(tag)")
                                                .font(.caption.weight(.bold))
                                                .padding(.horizontal, 13)
                                                .padding(.vertical, 7)
                                                .foregroundStyle(isSelected ? .white : MuseTheme.secondaryText)
                                                .background {
                                                    if isSelected {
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
                            }

                            if loading {
                                ProgressView()
                                    .tint(MuseTheme.brandCyan)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 24)
                            } else {
                                ForEach(directory) { st in
                                    let isSaved = appState.radioStations.contains(where: { $0.streamUrl == st.streamUrl })
                                    HStack(spacing: 12) {
                                        ArtworkView(urlString: st.favicon, seed: st.stationUuid, size: 46, cornerRadius: 10)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(st.name)
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundStyle(MuseTheme.primaryText)
                                                .lineLimit(1)
                                            Text([st.country, st.codec.map { c in st.bitrate.map { "\(c) \($0)k" } ?? c }].compactMap { $0 }.joined(separator: " · "))
                                                .font(.caption)
                                                .foregroundStyle(MuseTheme.secondaryText)
                                                .lineLimit(1)
                                        }
                                        Spacer()
                                        Button {
                                            Task { await appState.toggleSaveRadioStation(st) }
                                        } label: {
                                            Image(systemName: isSaved ? "star.fill" : "star")
                                                .foregroundStyle(isSaved ? MuseTheme.hiResGold : .white.opacity(0.55))
                                                .frame(width: 30, height: 30)
                                        }
                                        .buttonStyle(.plain)
                                        Button {
                                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                            let dto = SyncRadioStationDto(
                                                id: st.stationUuid,
                                                stationUuid: st.stationUuid,
                                                name: st.name,
                                                streamUrl: st.streamUrl,
                                                proxyUrl: "",
                                                favicon: st.favicon,
                                                country: st.country,
                                                tags: st.tags,
                                                codec: st.codec,
                                                bitrate: st.bitrate,
                                                createdAt: "",
                                                updatedAt: ""
                                            )
                                            appState.player.playRadio(dto)
                                        } label: {
                                            Image(systemName: "play.fill")
                                                .font(.caption.bold())
                                                .foregroundStyle(.white)
                                                .frame(width: 34, height: 34)
                                                .background(MuseTheme.brandGradient, in: Circle())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    .padding(12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .fill(MuseTheme.surface)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                    .stroke(MuseTheme.hairline, lineWidth: 1)
                                            )
                                    )
                                }
                            }
                        }
                    }
                    .padding(16)
                    .padding(.bottom, 140)
                }
            }
            .navigationTitle("Live Radio")
            .searchable(text: $query, prompt: "Search 40,000+ worldwide radio stations…")
            .onSubmit(of: .search) {
                Task { await loadDirectory() }
            }
            .task {
                if directory.isEmpty { await loadDirectory() }
            }
        }
    }

    private func loadDirectory() async {
        loading = true
        defer { loading = false }
        directory = (try? await appState.apiClient.searchRadioDirectory(query: query, tag: selectedTag)) ?? []
    }
}
