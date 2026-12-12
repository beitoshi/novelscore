import SwiftUI
import NovelScoreCore

struct MusicCreditsView: View {
    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        BookmarkWaveformMark(size: 44)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Built-In Reading Soundtrack")
                                .font(.headline)
                                .foregroundStyle(NovelScorePalette.inkPrimary)
                            Text("\(BuiltInCatalog.entries.count) Tracks • CC-BY 4.0 & CC0 1.0")
                                .font(.caption)
                                .foregroundStyle(NovelScorePalette.inkSecondary)
                        }
                    }

                    Text("NovelScore includes a curated \(BuiltInCatalog.entries.count)-track library spanning Lo-Fi, Calm Ambient, and Cinematic Score by HoliznaCC0 (CC0 1.0), Scott Buckley (CC-BY 4.0), and Kevin MacLeod (CC-BY 4.0).")
                        .font(.subheadline)
                        .foregroundStyle(NovelScorePalette.inkSecondary)

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            Link(destination: URL(string: "https://freemusicarchive.org/music/holiznacc0/")!) {
                                MaterialTonalPill(
                                    title: "HoliznaCC0",
                                    systemImage: "music.note.house",
                                    backgroundColor: NovelScorePalette.greenContainer,
                                    foregroundColor: NovelScorePalette.onGreenContainer
                                )
                            }
                            .buttonStyle(.borderless)

                            Link(destination: URL(string: "https://www.scottbuckley.com.au/library/")!) {
                                MaterialTonalPill(
                                    title: "Scott Buckley",
                                    systemImage: "music.note.house",
                                    backgroundColor: NovelScorePalette.blueContainer,
                                    foregroundColor: NovelScorePalette.onBlueContainer
                                )
                            }
                            .buttonStyle(.borderless)

                            Link(destination: URL(string: "https://incompetech.com/")!) {
                                MaterialTonalPill(
                                    title: "Kevin MacLeod",
                                    systemImage: "music.note.house",
                                    backgroundColor: NovelScorePalette.blueContainer,
                                    foregroundColor: NovelScorePalette.onBlueContainer
                                )
                            }
                            .buttonStyle(.borderless)
                        }

                        HStack(spacing: 8) {
                            Link(destination: URL(string: "https://creativecommons.org/licenses/by/4.0/")!) {
                                MaterialTonalPill(
                                    title: "CC-BY 4.0 License",
                                    systemImage: "doc.text",
                                    backgroundColor: NovelScorePalette.amberContainer,
                                    foregroundColor: NovelScorePalette.onAmberContainer
                                )
                            }
                            .buttonStyle(.borderless)

                            Link(destination: URL(string: "https://creativecommons.org/publicdomain/zero/1.0/")!) {
                                MaterialTonalPill(
                                    title: "CC0 1.0 Public Domain",
                                    systemImage: "doc.text",
                                    backgroundColor: NovelScorePalette.greenContainer,
                                    foregroundColor: NovelScorePalette.onGreenContainer
                                )
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                    .padding(.top, 2)
                }
                .padding(.vertical, 4)
            } header: {
                Text("About & Licensing")
            }

            Section {
                ForEach(BuiltInCatalog.entries, id: \.id) { entry in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(entry.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(NovelScorePalette.inkPrimary)
                            Spacer()
                            Text(formattedDuration(entry.durationMs))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(NovelScorePalette.inkSecondary)
                        }

                        HStack(spacing: 6) {
                            Text(entry.composer)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(NovelScorePalette.inkSecondary)
                            Text("•")
                                .font(.caption)
                                .foregroundStyle(NovelScorePalette.inkSecondary)
                            Text(entry.licenseName)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(entry.licenseName.hasPrefix("CC0") ? NovelScorePalette.onGreenContainer : NovelScorePalette.onBlueContainer)
                            if !entry.moods.isEmpty {
                                Text("•")
                                    .font(.caption)
                                    .foregroundStyle(NovelScorePalette.inkSecondary)
                                Text(entry.moods.map { $0.rawValue.capitalized }.joined(separator: ", "))
                                    .font(.caption)
                                    .foregroundStyle(NovelScorePalette.inkSecondary)
                                    .lineLimit(1)
                            }
                        }

                        Text(entry.attributionNotice)
                            .font(.caption2)
                            .foregroundStyle(NovelScorePalette.inkSecondary)

                        HStack(spacing: 12) {
                            Link("Composer Site", destination: entry.sourceURL)
                                .font(.caption2.weight(.medium))
                                .buttonStyle(.borderless)
                            Link(entry.licenseName, destination: entry.licenseURL)
                                .font(.caption2.weight(.medium))
                                .buttonStyle(.borderless)
                        }
                        .padding(.top, 2)
                    }
                    .padding(.vertical, 4)
                }
            } header: {
                Text("Track Attributions (\(BuiltInCatalog.entries.count))")
            }
        }
        .scrollContentBackground(.hidden)
        .background(NovelScorePalette.surfaceBackground)
        .navigationTitle("Music Credits & Licenses")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func formattedDuration(_ durationMs: Int) -> String {
        let totalSeconds = max(0, durationMs / 1000)
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
