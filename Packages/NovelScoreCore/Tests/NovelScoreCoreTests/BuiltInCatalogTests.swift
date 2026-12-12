import XCTest
@testable import NovelScoreCore

final class BuiltInCatalogTests: XCTestCase {
    func testCatalogContainsThirtyMultiComposerAttributedTracks() {
        XCTAssertEqual(BuiltInCatalog.entries.count, 30)

        let ids = Set(BuiltInCatalog.entries.map(\.id))
        XCTAssertEqual(ids.count, 30)

        let composers = Set(BuiltInCatalog.entries.map(\.composer))
        XCTAssertEqual(composers, ["Kevin MacLeod", "Scott Buckley", "HoliznaCC0"])

        for entry in BuiltInCatalog.entries {
            XCTAssertGreaterThanOrEqual(entry.durationMs, 100_000, "\(entry.id) should be at least 100s")
            XCTAssertFalse(entry.resourceName.isEmpty)
            XCTAssertTrue(entry.attributionNotice.contains(entry.composer))
            XCTAssertTrue(entry.attributionNotice.contains(entry.sourceName))

            let track = entry.toMusicTrack()
            XCTAssertEqual(track.providerID, "builtin")
            XCTAssertEqual(track.artist, entry.composer)
            XCTAssertNotNil(track.attribution)
            XCTAssertEqual(track.attribution?.licenseName, entry.licenseName)
        }
    }

    func testEveryMoodCategoryAndVibeModeHasStrongCoverage() {
        for mood in MoodCategory.allCases {
            let count = BuiltInCatalog.entries.filter { $0.moods.contains(mood) }.count
            XCTAssertGreaterThanOrEqual(count, 2, "Mood \(mood.rawValue) should have at least 2 tracks")
        }

        for vibe in [MusicVibeMode.chillLoFi, .calmAmbient, .cinematic] {
            let count = BuiltInCatalog.entries.filter { $0.vibes.contains(vibe) }.count
            XCTAssertGreaterThanOrEqual(count, 8, "Vibe \(vibe.rawValue) should have at least 8 tracks")
        }
    }

    func testEntryLookupByURIAndID() {
        let first = BuiltInCatalog.entries[0]
        XCTAssertEqual(BuiltInCatalog.entry(forURI: first.uri)?.id, first.id)
        XCTAssertEqual(BuiltInCatalog.entry(forURI: first.id)?.id, first.id)
        XCTAssertNil(BuiltInCatalog.entry(forURI: "novelscore:builtin:does_not_exist"))
    }

    func testVibeAwareSearchMatchesDedicatedTracks() {
        let lofiResults = BuiltInCatalog.search(query: "warm chillhop study beats lofi", limit: 5)
        XCTAssertEqual(lofiResults.count, 5)
        for track in lofiResults {
            let entry = BuiltInCatalog.entry(forURI: track.uri)
            XCTAssertTrue(entry?.vibes.contains(.chillLoFi) == true, "\(track.id) should be a Chill & Lo-Fi track")
        }

        let ambientResults = BuiltInCatalog.search(query: "soft ambient soundscape minimalist", limit: 5)
        XCTAssertEqual(ambientResults.count, 5)
        for track in ambientResults {
            let entry = BuiltInCatalog.entry(forURI: track.uri)
            XCTAssertTrue(entry?.vibes.contains(.calmAmbient) == true, "\(track.id) should be a Calm Ambient track")
        }

        let cinematicResults = BuiltInCatalog.search(query: "epic cinematic film score orchestral", limit: 5)
        XCTAssertEqual(cinematicResults.count, 5)
        for track in cinematicResults {
            let entry = BuiltInCatalog.entry(forURI: track.uri)
            XCTAssertTrue(entry?.vibes.contains(.cinematic) == true, "\(track.id) should be a Cinematic Score track")
        }

        let fallbackResults = BuiltInCatalog.search(query: "zzzzzz", limit: 4)
        XCTAssertEqual(fallbackResults.count, 4)
    }
}
