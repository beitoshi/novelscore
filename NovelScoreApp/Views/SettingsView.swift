import NovelScoreCore
import SwiftUI

struct SettingsView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var state = appState

        NavigationStack {
            Form {
                Section("Spotify Integration") {
                    TextField("Spotify Client ID", text: $state.spotifyClientID)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    if appState.isSpotifyConnected {
                        HStack {
                            Label("Connected to Spotify", systemImage: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                            Spacer()
                            Button("Disconnect", role: .destructive) {
                                appState.disconnectSpotify()
                            }
                        }
                    } else {
                        Button {
                            Task { await appState.connectSpotify() }
                        } label: {
                            Label("Connect Spotify (OAuth PKCE)", systemImage: "music.note")
                        }
                        .disabled(appState.spotifyClientID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }

                    Toggle("Use Built-In Library (No Sign-In)", isOn: $state.useDemoMusicMode)
                }

                Section {
                    ForEach(MusicVibeMode.allCases) { mode in
                        Button {
                            appState.setDefaultVibeMode(mode)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(appState.defaultVibeMode == mode ? NovelScorePalette.blueContainer : NovelScorePalette.surfaceSubtle)
                                        .frame(width: 32, height: 32)
                                    Image(systemName: mode.sfSymbol)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(appState.defaultVibeMode == mode ? NovelScorePalette.brandBlue : NovelScorePalette.inkSecondary)
                                }

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(mode.displayName)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(.primary)
                                    Text(mode.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Spacer()

                                if appState.defaultVibeMode == mode {
                                    Image(systemName: "checkmark")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(Color.accentColor)
                                }
                            }
                        }
                    }

                    Toggle("Prefer Instrumental / Ambient", isOn: Binding(
                        get: { appState.defaultInstrumentalOnly },
                        set: { appState.setDefaultInstrumentalOnly($0) }
                    ))
                } header: {
                    Text("Reading Music Vibe")
                } footer: {
                    Text("Controls the mood and intensity of background music across your books. Changing this updates unpinned chapters while keeping any tracks you've manually pinned.")
                }

                Section("On-Device Mood Engine") {
                    LabeledContent("Active Engine", value: appState.moodAnalyzer.activeEngineName)
                    Text("Chapter text is analyzed locally on your device. No book content is ever sent to external AI servers.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Music Providers") {
                    HStack {
                        Text("Built-In Library")
                        Spacer()
                        MaterialTonalPill(
                            title: "Ready • \(BuiltInCatalog.entries.count) Tracks",
                            dotColor: NovelScorePalette.brandBlue,
                            backgroundColor: NovelScorePalette.blueContainer,
                            foregroundColor: NovelScorePalette.onBlueContainer
                        )
                    }
                    HStack {
                        Text("Spotify")
                        Spacer()
                        MaterialTonalPill(
                            title: appState.isSpotifyConnected ? "Connected" : "Not Connected",
                            dotColor: appState.isSpotifyConnected ? NovelScorePalette.brandGreen : NovelScorePalette.inkSecondary,
                            backgroundColor: appState.isSpotifyConnected ? NovelScorePalette.greenContainer : NovelScorePalette.surfaceSubtle,
                            foregroundColor: appState.isSpotifyConnected ? NovelScorePalette.onGreenContainer : NovelScorePalette.inkSecondary
                        )
                    }
                    LabeledContent("Apple Music (MusicKit)", value: "Planned")
                        .foregroundStyle(.secondary)
                    NavigationLink("Music Credits & Licenses") {
                        MusicCreditsView()
                    }
                }

                Section("Spotify Setup Notes") {
                    Text("Register an app in the Spotify Developer Dashboard with Redirect URI: novelscore://spotify-callback. Spotify Development Mode requires a Spotify Premium account.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(NovelScorePalette.surfaceBackground)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
