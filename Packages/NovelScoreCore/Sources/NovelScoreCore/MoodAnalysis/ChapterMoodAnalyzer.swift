import Foundation

public protocol ChapterMoodAnalyzing: Sendable {
    var activeEngineName: String { get }
    func analyzeBookTone(metadata: BookMetadata, sampleChapters: [Chapter]) async -> BookToneProfile
    func analyzeChapter(
        _ chapter: Chapter,
        bookTone: BookToneProfile,
        preference: BookMusicPreference
    ) async -> ChapterMoodAnalysis
}

public enum ChapterTextSampler {
    public static func sample(text: String, maxLength: Int = 3200) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count > maxLength else {
            return trimmed
        }

        let openingCount = Int(Double(maxLength) * 0.40)
        let middleCount = Int(Double(maxLength) * 0.30)
        let endingCount = maxLength - openingCount - middleCount

        let opening = String(trimmed.prefix(openingCount))
        let midStart = trimmed.index(trimmed.startIndex, offsetBy: max(0, (trimmed.count - middleCount) / 2))
        let midEnd = trimmed.index(midStart, offsetBy: min(middleCount, trimmed.distance(from: midStart, to: trimmed.endIndex)))
        let middle = String(trimmed[midStart..<midEnd])
        let ending = String(trimmed.suffix(endingCount))

        return "\(opening)\n...\n\(middle)\n...\n\(ending)"
    }
}

public enum MoodQueryBuilder {
    public static func buildQueries(
        primaryMood: MoodCategory,
        secondaryMood: MoodCategory?,
        settingCue: String?,
        instrumentationHint: String,
        bookTone: BookToneProfile,
        preference: BookMusicPreference
    ) -> [String] {
        if let override = preference.styleOverride?.trimmingCharacters(in: .whitespacesAndNewlines),
           !override.isEmpty {
            let suffix = preference.instrumentalOnly ? " instrumental" : ""
            return [
                "\(primaryMood.displayName.lowercased()) \(override)\(suffix)",
                "\(override) \(instrumentationHint)",
                "\(primaryMood.instrumentalDescriptors.first ?? "ambient") \(override)"
            ]
        }

        var queries: [String] = []
        let suffix = preference.instrumentalOnly ? " instrumental" : ""

        switch preference.vibeMode {
        case .chillLoFi:
            switch primaryMood {
            case .tense, .mysterious, .ominous, .chaotic:
                queries = [
                    "dark lofi chill beats\(suffix)",
                    "moody rainy lofi\(suffix)",
                    "late night chillhop piano\(suffix)"
                ]
            case .cozy, .serene, .nostalgic:
                queries = [
                    "cozy rainy lofi piano\(suffix)",
                    "warm chillhop study beats\(suffix)",
                    "mellow lofi acoustic\(suffix)"
                ]
            case .romantic, .whimsical:
                queries = [
                    "dreamy lofi jazz\(suffix)",
                    "warm soft lofi beats\(suffix)",
                    "chillhop piano romance\(suffix)"
                ]
            case .epic, .adventurous, .melancholic:
                queries = [
                    "atmospheric chillwave lofi\(suffix)",
                    "melancholic lofi piano\(suffix)",
                    "chill ambient lofi beats\(suffix)"
                ]
            }

        case .calmAmbient:
            switch primaryMood {
            case .tense, .mysterious, .ominous, .chaotic:
                queries = [
                    "dark ambient soundscape\(suffix)",
                    "soft cello ambient drone\(suffix)",
                    "quiet atmospheric ambient"
                ]
            case .melancholic, .nostalgic:
                queries = [
                    "soft felt piano ambient",
                    "melancholic ambient strings\(suffix)",
                    "peaceful rain ambient"
                ]
            default:
                queries = [
                    "peaceful ambient piano",
                    "soft ambient soundscape\(suffix)",
                    "calm minimalist ambient"
                ]
            }

        case .cinematic:
            let settingFlavor = bookTone.primarySetting.queryFlavor
            queries = [
                "\(primaryMood.displayName.lowercased()) cinematic film score\(suffix)",
                "\(settingFlavor) orchestral soundtrack\(suffix)",
                "\(instrumentationHint) film score"
            ]

        case .dynamic:
            let descriptors = preference.instrumentalOnly
                ? primaryMood.instrumentalDescriptors
                : primaryMood.vocalDescriptors

            let firstDescriptor = descriptors.first ?? primaryMood.displayName.lowercased()
            let secondDescriptor = descriptors.dropFirst().first ?? firstDescriptor
            let settingFlavor = bookTone.primarySetting.queryFlavor

            if preference.instrumentalOnly {
                queries.append("\(instrumentationHint) \(primaryMood.displayName.lowercased())")
                queries.append("\(firstDescriptor) \(settingFlavor)")
                if let secondary = secondaryMood {
                    queries.append("\(secondary.displayName.lowercased()) \(secondDescriptor)")
                } else {
                    queries.append("\(secondDescriptor) soundtrack")
                }
            } else {
                queries.append("\(firstDescriptor) \(primaryMood.displayName.lowercased())")
                queries.append("\(secondDescriptor) \(settingFlavor)")
                if let settingCue, !settingCue.isEmpty {
                    queries.append("\(primaryMood.displayName.lowercased()) \(settingCue)")
                } else {
                    queries.append("\(primaryMood.displayName.lowercased()) music")
                }
            }
        }

        var seen = Set<String>()
        return queries
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && seen.insert($0.lowercased()).inserted }
    }
}
