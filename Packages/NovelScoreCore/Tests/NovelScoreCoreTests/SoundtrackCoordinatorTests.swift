import Foundation
import Testing
@testable import NovelScoreCore

@Suite("Soundtrack Coordinator Tests")
struct SoundtrackCoordinatorTests {
    @Test("Builds full book playlist with distinct tracks per chapter")
    func buildBookPlaylist() async throws {
        let book = try EPUBParser().parse(data: SampleBookFactory.makeSampleEPUBData())
        let analyzer = OnDeviceNLPMoodAnalyzer()
        let provider = MockMusicProvider()
        let coordinator = SoundtrackCoordinator(analyzer: analyzer, provider: provider)
        let tone = await analyzer.analyzeBookTone(metadata: book.metadata, sampleChapters: book.chapters)

        let result = try await coordinator.buildBookPlaylist(
            book: book,
            bookTone: tone,
            preference: BookMusicPreference()
        )

        #expect(result.soundtracks.count == 3)
        #expect(result.trackURIs.count == 3)
        #expect(Set(result.trackURIs).count == 3)
    }

    @Test("ChapterSoundtrack.matchesProvider checks track presence and provider ID")
    func matchesProvider() {
        let mood = ChapterMoodAnalysis(
            primaryMood: .cozy,
            energy: 0.3,
            tension: 0.2,
            instrumentationHint: "piano",
            searchQueries: ["cozy piano"],
            rationale: "Test",
            source: .onDeviceNLP
        )
        let empty = ChapterSoundtrack(chapterID: "ch1", mood: mood, tracks: [])
        #expect(!empty.matchesProvider("builtin"))

        let builtInTrack = MusicTrack(
            id: "b1",
            uri: "novelscore:builtin:b1",
            title: "Built-In",
            artist: "Composer",
            album: "Catalog",
            durationMs: 120_000,
            providerID: "builtin"
        )
        let builtInSoundtrack = ChapterSoundtrack(chapterID: "ch1", mood: mood, tracks: [builtInTrack])
        #expect(builtInSoundtrack.matchesProvider("builtin"))
        #expect(!builtInSoundtrack.matchesProvider("spotify"))
    }

    @Test("buildBookPlaylist ignores cached soundtracks from another provider")
    func buildBookPlaylistIgnoresMismatchedProviderCache() async throws {
        let book = try EPUBParser().parse(data: SampleBookFactory.makeSampleEPUBData())
        let analyzer = OnDeviceNLPMoodAnalyzer()
        let provider = MockMusicProvider()
        let coordinator = SoundtrackCoordinator(analyzer: analyzer, provider: provider)
        let tone = await analyzer.analyzeBookTone(metadata: book.metadata, sampleChapters: book.chapters)

        let firstChapter = try #require(book.chapters.first)
        let staleMood = ChapterMoodAnalysis(
            primaryMood: .cozy,
            energy: 0.3,
            tension: 0.2,
            instrumentationHint: "piano",
            searchQueries: ["cozy piano"],
            rationale: "Stale",
            source: .onDeviceNLP
        )
        let staleSpotifyTrack = MusicTrack(
            id: "sp1",
            uri: "spotify:track:sp1",
            title: "Stale Spotify Track",
            artist: "Artist",
            album: "Album",
            durationMs: 180_000,
            providerID: "spotify"
        )
        let staleCache: [String: ChapterSoundtrack] = [
            firstChapter.id: ChapterSoundtrack(
                chapterID: firstChapter.id,
                mood: staleMood,
                tracks: [staleSpotifyTrack]
            )
        ]

        let result = try await coordinator.buildBookPlaylist(
            book: book,
            bookTone: tone,
            preference: BookMusicPreference(),
            existingSoundtracks: staleCache
        )

        #expect(result.soundtracks.count == 3)
        #expect(result.soundtracks.allSatisfy { $0.matchesProvider(provider.id) })
        #expect(!result.trackURIs.contains("spotify:track:sp1"))
    }
}
