import Foundation

public struct HybridOnDeviceMoodAnalyzer: ChapterMoodAnalyzing, Sendable {
    private let nlpFallback = OnDeviceNLPMoodAnalyzer()

    public init() {}

    public var activeEngineName: String {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, *), AppleIntelligenceMoodAnalyzer.isAvailable {
            return "Apple Intelligence + On-Device NLP"
        }
        #endif
        return nlpFallback.activeEngineName
    }

    public func analyzeBookTone(metadata: BookMetadata, sampleChapters: [Chapter]) async -> BookToneProfile {
        await nlpFallback.analyzeBookTone(metadata: metadata, sampleChapters: sampleChapters)
    }

    public func analyzeChapter(
        _ chapter: Chapter,
        bookTone: BookToneProfile,
        preference: BookMusicPreference
    ) async -> ChapterMoodAnalysis {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, *), AppleIntelligenceMoodAnalyzer.isAvailable {
            do {
                let analyzer = AppleIntelligenceMoodAnalyzer()
                return try await analyzer.analyzeChapter(chapter, bookTone: bookTone, preference: preference)
            } catch {
                // Fall back silently on guardrail refusals, timeouts, or transient model errors.
            }
        }
        #endif
        return await nlpFallback.analyzeChapter(chapter, bookTone: bookTone, preference: preference)
    }
}
