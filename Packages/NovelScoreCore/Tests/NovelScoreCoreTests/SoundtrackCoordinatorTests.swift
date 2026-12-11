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
}
