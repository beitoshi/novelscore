import XCTest
@testable import NovelScoreCore

private actor MockPrefetchCounters {
    var analyzeCount = 0
    var searchCount = 0

    func incrementAnalyze() {
        analyzeCount += 1
    }

    func incrementSearch() {
        searchCount += 1
    }
}

private struct MockPrefetchAnalyzer: ChapterMoodAnalyzing {
    let activeEngineName = "Mock"
    let counters: MockPrefetchCounters
    let delayMs: UInt64

    func analyzeBookTone(metadata: BookMetadata, sampleChapters: [Chapter]) async -> BookToneProfile {
        BookToneProfile(primarySetting: .contemporary, overallMood: .cozy)
    }

    func analyzeChapter(_ chapter: Chapter, bookTone: BookToneProfile, preference: BookMusicPreference) async -> ChapterMoodAnalysis {
        await counters.incrementAnalyze()
        if delayMs > 0 {
            try? await Task.sleep(for: .milliseconds(delayMs))
        }
        return ChapterMoodAnalysis(
            primaryMood: .cozy,
            energy: 0.3,
            tension: 0.2,
            instrumentationHint: "piano",
            searchQueries: ["cozy lofi piano"],
            rationale: "Mock",
            source: .onDeviceNLP
        )
    }
}

private struct MockPrefetchProvider: MusicProvider {
    let id = "mock"
    let displayName = "Mock"
    let counters: MockPrefetchCounters

    func isAuthenticated() async -> Bool { true }

    func searchTracks(query: String, instrumentalPreferred: Bool, limit: Int) async throws -> [MusicTrack] {
        await counters.incrementSearch()
        return [
            MusicTrack(id: "t1", uri: "mock:t1", title: "Track 1", artist: "Artist", album: "Album", durationMs: 180_000, providerID: id),
            MusicTrack(id: "t2", uri: "mock:t2", title: "Track 2", artist: "Artist", album: "Album", durationMs: 180_000, providerID: id)
        ]
    }

    func play(trackURIs: [String], loopContext: Bool) async throws {}
    func pause() async throws {}
    func resume() async throws {}
    func skipToNext() async throws {}
    func fetchPlaybackState() async throws -> MusicPlaybackState { MusicPlaybackState() }
    func createPlaylist(name: String, description: String, trackURIs: [String], isPublic: Bool) async throws -> CreatedPlaylist {
        CreatedPlaylist(id: "p1", name: name, uri: "mock:p1", trackCount: trackURIs.count)
    }
    func wakeUpURL(for trackURI: String) -> URL? { nil }
}

final class SoundtrackPrefetcherTests: XCTestCase {
    private func makeChapter(id: String = "ch2") -> Chapter {
        Chapter(
            id: id,
            index: 1,
            title: "Chapter 2",
            href: "ch2.xhtml",
            blocks: [
                ReaderBlock(id: UUID(), kind: .paragraph(runs: [StyledRun(text: "Quiet rain fell outside.")]))
            ],
            plainText: "Quiet rain fell outside.",
            wordCount: 4
        )
    }

    private func makeTone() -> BookToneProfile {
        BookToneProfile(primarySetting: .contemporary, overallMood: .cozy)
    }

    func testShouldPrefetchRespectsCachePowerAndThermalGuards() {
        XCTAssertTrue(SoundtrackPrefetcher.shouldPrefetch(isLowPowerMode: false, isThermalConstrained: false, isAlreadyCached: false))
        XCTAssertFalse(SoundtrackPrefetcher.shouldPrefetch(isLowPowerMode: true, isThermalConstrained: false, isAlreadyCached: false))
        XCTAssertFalse(SoundtrackPrefetcher.shouldPrefetch(isLowPowerMode: false, isThermalConstrained: true, isAlreadyCached: false))
        XCTAssertFalse(SoundtrackPrefetcher.shouldPrefetch(isLowPowerMode: false, isThermalConstrained: false, isAlreadyCached: true))
    }

    func testPrefetchAvoidsUsedTrackIDsAndCoalescesInFlightRequests() async {
        let counters = MockPrefetchCounters()
        let analyzer = MockPrefetchAnalyzer(counters: counters, delayMs: 80)
        let provider = MockPrefetchProvider(counters: counters)
        let prefetcher = SoundtrackPrefetcher()

        let key = SoundtrackPrefetcher.RequestKey(
            bookID: UUID(),
            chapterID: "ch2",
            vibeMode: .chillLoFi,
            instrumentalOnly: true,
            providerID: "mock"
        )

        _ = await prefetcher.startPrefetch(
            key: key,
            chapter: makeChapter(),
            bookTone: makeTone(),
            preference: BookMusicPreference(vibeMode: .chillLoFi),
            usedTrackIDs: ["t1"],
            analyzer: analyzer,
            provider: provider
        )

        // Second identical start + awaitInFlight must coalesce and invoke analyzer/provider only once.
        _ = await prefetcher.startPrefetch(
            key: key,
            chapter: makeChapter(),
            bookTone: makeTone(),
            preference: BookMusicPreference(vibeMode: .chillLoFi),
            usedTrackIDs: ["t1"],
            analyzer: analyzer,
            provider: provider
        )

        let soundtrack = await prefetcher.awaitInFlight(for: key)
        XCTAssertNotNil(soundtrack)
        XCTAssertEqual(soundtrack?.selectedTrack?.id, "t2")

        let analyzeCount = await counters.analyzeCount
        let searchCount = await counters.searchCount
        XCTAssertEqual(analyzeCount, 1)
        XCTAssertEqual(searchCount, 1)
    }

    func testCancelAndKeyReplacementInvalidateOldPrefetch() async {
        let counters = MockPrefetchCounters()
        let analyzer = MockPrefetchAnalyzer(counters: counters, delayMs: 250)
        let provider = MockPrefetchProvider(counters: counters)
        let prefetcher = SoundtrackPrefetcher()

        let bookID = UUID()
        let oldKey = SoundtrackPrefetcher.RequestKey(
            bookID: bookID,
            chapterID: "ch2",
            vibeMode: .dynamic,
            instrumentalOnly: true,
            providerID: "mock"
        )
        let newKey = SoundtrackPrefetcher.RequestKey(
            bookID: bookID,
            chapterID: "ch2",
            vibeMode: .chillLoFi,
            instrumentalOnly: true,
            providerID: "mock"
        )

        _ = await prefetcher.startPrefetch(
            key: oldKey,
            chapter: makeChapter(),
            bookTone: makeTone(),
            preference: BookMusicPreference(vibeMode: .dynamic),
            usedTrackIDs: [],
            analyzer: analyzer,
            provider: provider
        )

        await prefetcher.cancelAll()
        let cancelledResult = await prefetcher.awaitInFlight(for: oldKey)
        XCTAssertNil(cancelledResult)

        _ = await prefetcher.startPrefetch(
            key: oldKey,
            chapter: makeChapter(),
            bookTone: makeTone(),
            preference: BookMusicPreference(vibeMode: .dynamic),
            usedTrackIDs: [],
            analyzer: analyzer,
            provider: provider
        )
        _ = await prefetcher.startPrefetch(
            key: newKey,
            chapter: makeChapter(),
            bookTone: makeTone(),
            preference: BookMusicPreference(vibeMode: .chillLoFi),
            usedTrackIDs: [],
            analyzer: analyzer,
            provider: provider
        )

        let staleOld = await prefetcher.awaitInFlight(for: oldKey)
        XCTAssertNil(staleOld)

        let freshNew = await prefetcher.awaitInFlight(for: newKey)
        XCTAssertNotNil(freshNew)
    }
}
