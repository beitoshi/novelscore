import NovelScoreCore
import SwiftUI

struct ChapterSoundtrackSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @State private var customQuery: String = ""

    var body: some View {
        NavigationStack {
            List {
                if let soundtrack = appState.activeChapterSoundtrack {
                    Section("Detected Chapter Mood") {
                        HStack {
                            Label(soundtrack.mood.primaryMood.displayName, systemImage: soundtrack.mood.primaryMood.sfSymbol)
                                .font(.headline)
                            Spacer()
                            Text(soundtrack.mood.source.displayName)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        if let cue = soundtrack.mood.settingCue {
                            LabeledContent("Setting Cue", value: cue.capitalized)
                        }
                        LabeledContent("Instrumentation", value: soundtrack.mood.instrumentationHint.capitalized)

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Energy: \(Int(soundtrack.mood.energy * 100))%")
                                .font(.caption)
                            ProgressView(value: soundtrack.mood.energy)
                            Text("Tension: \(Int(soundtrack.mood.tension * 100))%")
                                .font(.caption)
                            ProgressView(value: soundtrack.mood.tension)
                        }
                        .padding(.vertical, 4)

                        Text(soundtrack.mood.rationale)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Section("Candidate Tracks") {
                        ForEach(Array(soundtrack.tracks.enumerated()), id: \.element.id) { index, track in
                            Button {
                                Task { await appState.selectTrack(at: index) }
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(track.title)
                                            .font(.subheadline.weight(.medium))
                                        if let attribution = track.attribution {
                                            Text("\(track.artist) • \(attribution.sourceName) • \(attribution.licenseName)")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                        } else {
                                            Text("\(track.artist) • \(track.album)")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                        }
                                    }
                                    Spacer()
                                    if index == soundtrack.selectedTrackIndex {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(.tint)
                                    }
                                }
                            }
                            .tint(.primary)
                        }
                    }

                    if let attribution = soundtrack.selectedTrack?.attribution {
                        Section("Track Credit & License") {
                            Text(attribution.noticeText)
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            HStack(spacing: 16) {
                                Link("incompetech.com", destination: attribution.sourceURL)
                                    .buttonStyle(.borderless)
                                Link("CC-BY 4.0 License", destination: attribution.licenseURL)
                                    .buttonStyle(.borderless)
                            }
                            .font(.subheadline.weight(.medium))

                            NavigationLink("All Music Credits & Licenses") {
                                MusicCreditsView()
                            }
                        }
                    }
                } else {
                    Section {
                        Button("Analyze Current Chapter") {
                            Task { await appState.prepareAndOptionallyPlayCurrentChapter(autoPlay: true) }
                        }
                    }
                }

                Section("Custom Search Override") {
                    HStack {
                        TextField("e.g. rainy jazz piano", text: $customQuery)
                        Button("Search") {
                            let query = customQuery
                            Task {
                                await appState.prepareAndOptionallyPlayCurrentChapter(
                                    autoPlay: true,
                                    forceRefresh: true,
                                    customQuery: query
                                )
                            }
                        }
                        .disabled(customQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }

                if let pref = appState.activeBook?.musicPreference {
                    Section("Book Music Preferences") {
                        Picker("Reading Vibe", selection: Binding(
                            get: { pref.vibeMode },
                            set: { newValue in
                                appState.updateBookPreference { $0.vibeMode = newValue }
                            }
                        )) {
                            ForEach(MusicVibeMode.allCases) { mode in
                                Label(mode.displayName, systemImage: mode.sfSymbol).tag(mode)
                            }
                        }

                        Toggle("Prefer Instrumental / Ambient", isOn: Binding(
                            get: { pref.instrumentalOnly },
                            set: { newValue in
                                appState.updateBookPreference { $0.instrumentalOnly = newValue }
                            }
                        ))
                        Toggle("Auto-Switch on Chapter Change", isOn: Binding(
                            get: { pref.autoSwitchOnChapterChange },
                            set: { newValue in
                                appState.updateBookPreference { $0.autoSwitchOnChapterChange = newValue }
                            }
                        ))
                        Toggle("Loop Chapter Music", isOn: Binding(
                            get: { pref.loopChapterMusic },
                            set: { newValue in
                                appState.updateBookPreference { $0.loopChapterMusic = newValue }
                            }
                        ))

                        Button {
                            Task {
                                await appState.prepareAndOptionallyPlayCurrentChapter(autoPlay: true, forceRefresh: true)
                            }
                        } label: {
                            Label("Re-score Current Chapter", systemImage: "arrow.clockwise")
                        }
                    }
                }
            }
            .navigationTitle("Chapter Soundtrack")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
