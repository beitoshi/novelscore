import NovelScoreCore
import SwiftUI

struct BookPlaylistSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @State private var isPublic = false
    @State private var createdPlaylist: CreatedPlaylist?

    var body: some View {
        NavigationStack {
            List {
                if let book = appState.activeBook, let parsed = appState.activeParsedBook {
                    Section {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(parsed.metadata.title)
                                .font(.headline)
                            Text("Generates a \(parsed.chapters.count)-chapter soundtrack playlist in \(appState.activeProvider.displayName).")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Toggle("Public Playlist", isOn: $isPublic)
                    }

                    if appState.isExportingPlaylist {
                        Section {
                            HStack(spacing: 12) {
                                ProgressView()
                                Text(appState.exportProgressText)
                                    .font(.subheadline)
                            }
                        }
                    } else if let playlist = createdPlaylist ?? book.exportedPlaylist {
                        Section("Saved Playlist") {
                            LabeledContent("Name", value: playlist.name)
                            LabeledContent("Tracks", value: "\(playlist.trackCount)")
                            if let url = playlist.externalURL {
                                Link("Open in Spotify", destination: url)
                            }
                        }
                    }

                    Section {
                        Button {
                            Task {
                                createdPlaylist = await appState.exportBookPlaylist(isPublic: isPublic)
                            }
                        } label: {
                            Label("Save Book Playlist", systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .disabled(appState.isExportingPlaylist)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(NovelScorePalette.surfaceBackground)
            .navigationTitle("Book Playlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
