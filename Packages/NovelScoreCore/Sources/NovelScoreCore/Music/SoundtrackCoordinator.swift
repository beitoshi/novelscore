import Foundation

public struct SoundtrackCoordinator: Sendable {
    private let analyzer: ChapterMoodAnalyzing
    private let provider: MusicProvider

    public init(analyzer: ChapterMoodAnalyzing, provider: MusicProvider) {
        self.analyzer = analyzer
        self.provider = provider
    }

    public func prepareSoundtrack(
        for chapter: Chapter,
        bookTone: BookToneProfile,
        preference: BookMusicPreference,
        usedTrackIDs: Set<String> = [],
        customQuery: String? = nil
    ) async throws -> ChapterSoundtrack {
        var mood = await analyzer.analyzeChapter(chapter, bookTone: bookTone, preference: preference)
        if let customQuery = customQuery?.trimmingCharacters(in: .whitespacesAndNewlines), !customQuery.isEmpty {
            mood.searchQueries = [customQuery] + mood.searchQueries
        }

        var collected: [MusicTrack] = []
        var seenIDs = Set<String>()

        for query in mood.searchQueries.prefix(3) {
            let results = try await provider.searchTracks(
                query: query,
                instrumentalPreferred: preference.instrumentalOnly,
                limit: 8
            )
            for track in results where seenIDs.insert(track.id).inserted {
                collected.append(track)
            }
            if collected.count >= 5 {
                break
            }
        }

        // Prefer tracks not already used in adjacent chapters
        let fresh = collected.filter { !usedTrackIDs.contains($0.id) }
        let ordered = fresh + collected.filter { usedTrackIDs.contains($0.id) }

        return ChapterSoundtrack(
            chapterID: chapter.id,
            mood: mood,
            tracks: ordered,
            selectedTrackIndex: 0,
            isUserPinned: false,
            generatedAt: Date()
        )
    }

    public func buildBookPlaylist(
        book: ParsedBook,
        bookTone: BookToneProfile,
        preference: BookMusicPreference,
        existingSoundtracks: [String: ChapterSoundtrack] = [:],
        progress: (@Sendable (Int, Int) -> Void)? = nil
    ) async throws -> (soundtracks: [ChapterSoundtrack], trackURIs: [String]) {
        var soundtracks: [ChapterSoundtrack] = []
        var usedTrackIDs = Set<String>()
        var trackURIs: [String] = []
        var seenURIs = Set<String>()

        let total = book.chapters.count
        for (index, chapter) in book.chapters.enumerated() {
            try Task.checkCancellation()
            progress?(index + 1, total)

            let soundtrack: ChapterSoundtrack
            if let cached = existingSoundtracks[chapter.id], cached.matchesProvider(provider.id) {
                soundtrack = cached
            } else {
                soundtrack = try await prepareSoundtrack(
                    for: chapter,
                    bookTone: bookTone,
                    preference: preference,
                    usedTrackIDs: usedTrackIDs
                )
            }

            soundtracks.append(soundtrack)
            if let primaryTrack = soundtrack.selectedTrack {
                usedTrackIDs.insert(primaryTrack.id)
                if seenURIs.insert(primaryTrack.uri).inserted {
                    trackURIs.append(primaryTrack.uri)
                }
            }
        }

        return (soundtracks, trackURIs)
    }
}
