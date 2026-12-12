import SwiftUI
import NovelScoreCore

struct MusicCreditsView: View {
    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Built-In Reading Soundtrack")
                        .font(.headline)
                    Text("NovelScore includes a curated \(BuiltInCatalog.entries.count)-track ambient & instrumental library by Kevin MacLeod (incompetech.com), licensed under Creative Commons: By Attribution 4.0 (CC-BY 4.0).")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    HStack(spacing: 16) {
                        Link(destination: URL(string: "https://incompetech.com/")!) {
                            Label("incompetech.com", systemImage: "music.note.house")
                                .font(.subheadline.weight(.medium))
                        }
                        .buttonStyle(.borderless)
                        Link(destination: URL(string: "https://creativecommons.org/licenses/by/4.0/")!) {
                            Label("CC-BY 4.0 License", systemImage: "doc.text")
                                .font(.subheadline.weight(.medium))
                        }
                        .buttonStyle(.borderless)
                    }
                    .padding(.top, 4)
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
                            Spacer()
                            Text(formattedDuration(entry.durationMs))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }

                        if !entry.moods.isEmpty {
                            Text(entry.moods.map { $0.rawValue.capitalized }.joined(separator: " • "))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Text(entry.attributionNotice)
                            .font(.caption2)
                            .foregroundStyle(.secondary)

                        HStack(spacing: 12) {
                            Link("Composer Site", destination: entry.sourceURL)
                                .font(.caption2.weight(.medium))
                                .buttonStyle(.borderless)
                            Link("CC-BY 4.0", destination: entry.licenseURL)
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
