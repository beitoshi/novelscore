import Foundation
import Testing
@testable import NovelScoreCore

@Suite("On-Device Mood Analyzer Tests")
struct MoodAnalyzerTests {
    @Test("Differentiates cozy, mysterious, and epic chapters")
    func chapterMoodDifferentiation() async throws {
        let book = try EPUBParser().parse(data: SampleBookFactory.makeSampleEPUBData())
        let analyzer = OnDeviceNLPMoodAnalyzer()
        let tone = await analyzer.analyzeBookTone(metadata: book.metadata, sampleChapters: book.chapters)
        let pref = BookMusicPreference(instrumentalOnly: true)

        let ch1 = await analyzer.analyzeChapter(book.chapters[0], bookTone: tone, preference: pref)
        let ch2 = await analyzer.analyzeChapter(book.chapters[1], bookTone: tone, preference: pref)
        let ch3 = await analyzer.analyzeChapter(book.chapters[2], bookTone: tone, preference: pref)

        #expect(ch1.primaryMood == .cozy || ch1.primaryMood == .serene)
        #expect(ch2.primaryMood == .mysterious || ch2.primaryMood == .tense)
        #expect(ch3.primaryMood == .epic || ch3.primaryMood == .chaotic || ch3.primaryMood == .ominous)
        #expect(ch3.energy > ch1.energy)
        #expect(ch1.source == .onDeviceNLP)
        #expect(!ch1.searchQueries.isEmpty)
    }

    @Test("Respects instrumentalOnly preference in generated queries")
    func instrumentalPreferenceInQueries() async throws {
        let book = try EPUBParser().parse(data: SampleBookFactory.makeSampleEPUBData())
        let analyzer = OnDeviceNLPMoodAnalyzer()
        let tone = await analyzer.analyzeBookTone(metadata: book.metadata, sampleChapters: book.chapters)

        let instrumental = await analyzer.analyzeChapter(
            book.chapters[0],
            bookTone: tone,
            preference: BookMusicPreference(instrumentalOnly: true)
        )
        let vocal = await analyzer.analyzeChapter(
            book.chapters[0],
            bookTone: tone,
            preference: BookMusicPreference(instrumentalOnly: false)
        )

        #expect(instrumental.searchQueries != vocal.searchQueries)
    }

    @Test("Chill & Lo-Fi and Calm Ambient cap energy and tailor queries even on intense chapters")
    func vibeModesCapEnergyAndTailorQueries() async throws {
        let book = try EPUBParser().parse(data: SampleBookFactory.makeSampleEPUBData())
        let analyzer = OnDeviceNLPMoodAnalyzer()
        let tone = await analyzer.analyzeBookTone(metadata: book.metadata, sampleChapters: book.chapters)
        let stormyChapter = book.chapters[2]

        let dynamicResult = await analyzer.analyzeChapter(
            stormyChapter,
            bookTone: tone,
            preference: BookMusicPreference(instrumentalOnly: true, vibeMode: .dynamic)
        )
        let lofiResult = await analyzer.analyzeChapter(
            stormyChapter,
            bookTone: tone,
            preference: BookMusicPreference(instrumentalOnly: true, vibeMode: .chillLoFi)
        )
        let ambientResult = await analyzer.analyzeChapter(
            stormyChapter,
            bookTone: tone,
            preference: BookMusicPreference(instrumentalOnly: true, vibeMode: .calmAmbient)
        )

        #expect(dynamicResult.energy > 0.45)
        #expect(lofiResult.energy <= 0.45)
        #expect(lofiResult.searchQueries.contains { $0.localizedCaseInsensitiveContains("lofi") || $0.localizedCaseInsensitiveContains("chill") })
        #expect(ambientResult.energy <= 0.30)
        #expect(ambientResult.searchQueries.contains { $0.localizedCaseInsensitiveContains("ambient") })
    }

    @Test("Legacy BookMusicPreference JSON without vibeMode decodes to .dynamic")
    func legacyBookMusicPreferenceDecoding() throws {
        let legacyJSON = #"{"instrumentalOnly":true,"autoSwitchOnChapterChange":true,"loopChapterMusic":true}"#
        let decoded = try JSONDecoder().decode(BookMusicPreference.self, from: Data(legacyJSON.utf8))
        #expect(decoded.vibeMode == .dynamic)
    }
}
