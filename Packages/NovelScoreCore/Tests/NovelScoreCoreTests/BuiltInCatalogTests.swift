import XCTest
@testable import NovelScoreCore

final class BuiltInCatalogTests: XCTestCase {
    func testCatalogContainsTwentyEightWellPacedAttributedTracks() {
        XCTAssertEqual(BuiltInCatalog.entries.count, 28)

        let ids = Set(BuiltInCatalog.entries.map(\.id))
        XCTAssertEqual(ids.count, 28)

        for entry in BuiltInCatalog.entries {
            XCTAssertGreaterThanOrEqual(entry.durationMs, 100_000, "\(entry.id) should be at least 100s")
            XCTAssertFalse(entry.resourceName.isEmpty)
            XCTAssertTrue(entry.attributionNotice.contains("Kevin MacLeod"))
            XCTAssertTrue(entry.attributionNotice.contains("incompetech.com"))
            XCTAssertTrue(entry.attributionNotice.contains("https://creativecommons.org/licenses/by/4.0/"))

            let track = entry.toMusicTrack()
            XCTAssertEqual(track.providerID, "builtin")
            XCTAssertEqual(track.artist, "Kevin MacLeod")
            XCTAssertNotNil(track.attribution)
            XCTAssertEqual(track.attribution?.licenseName, "CC-BY 4.0")
        }
    }

    func testEveryMoodCategoryHasMultipleMatchingTracks() {
        for mood in MoodCategory.allCases {
            let count = BuiltInCatalog.entries.filter { $0.moods.contains(mood) }.count
            XCTAssertGreaterThanOrEqual(count, 2, "Mood \(mood.rawValue) should have at least 2 tracks")
        }
    }

    func testEntryLookupByURIAndID() {
        let first = BuiltInCatalog.entries[0]
        XCTAssertEqual(BuiltInCatalog.entry(forURI: first.uri)?.id, first.id)
        XCTAssertEqual(BuiltInCatalog.entry(forURI: first.id)?.id, first.id)
        XCTAssertNil(BuiltInCatalog.entry(forURI: "novelscore:builtin:does_not_exist"))
    }

    func testSearchPrioritizesMatchingMoodsAndTags() {
        let lofiResults = BuiltInCatalog.search(query: "chill lofi study beats", limit: 4)
        XCTAssertEqual(lofiResults.count, 4)
        XCTAssertEqual(lofiResults.first?.id, "study_and_relax")

        let ambientResults = BuiltInCatalog.search(query: "rainy ambient calm peaceful", limit: 3)
        XCTAssertEqual(ambientResults.first?.id, "luminous_rain")

        let darkResults = BuiltInCatalog.search(query: "dark ominous gothic", limit: 3)
        XCTAssertEqual(darkResults.first?.id, "darkest_child")

        let epicResults = BuiltInCatalog.search(query: "epic orchestral heroic battle", limit: 3)
        XCTAssertEqual(epicResults.first?.id, "crusade")

        let fallbackResults = BuiltInCatalog.search(query: "zzzzzz", limit: 4)
        XCTAssertEqual(fallbackResults.count, 4)
    }
}
