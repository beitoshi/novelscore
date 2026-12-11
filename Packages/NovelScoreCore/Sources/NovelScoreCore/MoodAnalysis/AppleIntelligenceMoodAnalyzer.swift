import Foundation

#if canImport(FoundationModels)
import FoundationModels

@available(iOS 26.0, macOS 26.0, *)
@Generable
struct GeneratedChapterMood {
    @Guide(description: "Primary mood from: serene, melancholic, tense, mysterious, epic, romantic, whimsical, ominous, cozy, adventurous, nostalgic, chaotic")
    var primaryMood: String

    @Guide(description: "Optional secondary mood from the same list, or empty string")
    var secondaryMood: String

    @Guide(description: "Energy level from 0 to 100")
    var energyPercent: Int

    @Guide(description: "Tension level from 0 to 100")
    var tensionPercent: Int

    @Guide(description: "Short 2-4 word setting cue, e.g. rainy bookshop or stormy lighthouse")
    var settingCue: String

    @Guide(description: "Short instrumentation hint, e.g. solo cello and ambient pads")
    var instrumentationHint: String

    @Guide(description: "Concise Spotify search query 1 matching the chapter mood")
    var spotifyQuery1: String

    @Guide(description: "Concise Spotify search query 2 matching the chapter mood")
    var spotifyQuery2: String

    @Guide(description: "One-sentence explanation of why this music fits the chapter")
    var rationale: String
}

@available(iOS 26.0, macOS 26.0, *)
public struct AppleIntelligenceMoodAnalyzer: Sendable {
    public init() {}

    public static var isAvailable: Bool {
        SystemLanguageModel.default.availability == .available
    }

    public func analyzeChapter(
        _ chapter: Chapter,
        bookTone: BookToneProfile,
        preference: BookMusicPreference
    ) async throws -> ChapterMoodAnalysis {
        let sample = ChapterTextSampler.sample(text: chapter.plainText, maxLength: 2800)
        let styleInstruction = preference.instrumentalOnly
            ? "Prefer instrumental, film score, ambient, or acoustic music without distracting vocals."
            : "Match the literary mood with either instrumental or vocal music."

        let session = LanguageModelSession(
            instructions: "You are a literary music supervisor. Analyze the chapter excerpt and choose background music mood and Spotify search queries. \(styleInstruction) \(preference.vibeMode.llmGuidance)"
        )

        let prompt = """
        Book setting: \(bookTone.primarySetting.displayName)
        Reading vibe: \(preference.vibeMode.displayName)
        Chapter title: \(chapter.title)
        Excerpt:
        \(sample)
        """

        let response = try await session.respond(to: prompt, generating: GeneratedChapterMood.self)
        let generated = response.content

        let primary = MoodCategory(rawValue: generated.primaryMood.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())
            ?? bookTone.overallMood
        let secondary = MoodCategory(rawValue: generated.secondaryMood.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())

        let builtQueries = MoodQueryBuilder.buildQueries(
            primaryMood: primary,
            secondaryMood: secondary,
            settingCue: generated.settingCue,
            instrumentationHint: generated.instrumentationHint,
            bookTone: bookTone,
            preference: preference
        )

        let llmQueries = [generated.spotifyQuery1, generated.spotifyQuery2]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let rawEnergy = Double(min(max(generated.energyPercent, 0), 100)) / 100.0
        let cappedEnergy = min(rawEnergy, preference.vibeMode.maxEnergyCap)

        return ChapterMoodAnalysis(
            primaryMood: primary,
            secondaryMood: secondary,
            energy: cappedEnergy,
            tension: Double(min(max(generated.tensionPercent, 0), 100)) / 100.0,
            settingCue: generated.settingCue.isEmpty ? nil : generated.settingCue,
            instrumentationHint: generated.instrumentationHint.isEmpty ? "ambient soundtrack" : generated.instrumentationHint,
            searchQueries: Array((llmQueries + builtQueries).prefix(3)),
            rationale: generated.rationale.isEmpty ? "Matched via Apple Intelligence." : generated.rationale,
            source: .appleIntelligence
        )
    }
}
#endif
