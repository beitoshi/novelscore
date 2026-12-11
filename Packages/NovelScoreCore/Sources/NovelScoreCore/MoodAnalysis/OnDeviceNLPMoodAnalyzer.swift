import Foundation
import NaturalLanguage

public struct OnDeviceNLPMoodAnalyzer: ChapterMoodAnalyzing, Sendable {
    public let activeEngineName = "On-Device NLP"

    public init() {}

    public func analyzeBookTone(metadata: BookMetadata, sampleChapters: [Chapter]) async -> BookToneProfile {
        let combinedSample = ([metadata.title, metadata.synopsis ?? ""] + sampleChapters.prefix(3).map {
            ChapterTextSampler.sample(text: $0.plainText, maxLength: 1500)
        }).joined(separator: "\n")

        let lower = combinedSample.lowercased()
        let setting = detectSetting(in: lower)
        let moodScores = scoreMoods(in: lower)
        let overallMood = moodScores.max(by: { $0.value < $1.value })?.key ?? .serene

        return BookToneProfile(
            primarySetting: setting,
            overallMood: overallMood,
            styleKeywords: [setting.displayName.lowercased(), overallMood.displayName.lowercased()]
        )
    }

    public func analyzeChapter(
        _ chapter: Chapter,
        bookTone: BookToneProfile,
        preference: BookMusicPreference
    ) async -> ChapterMoodAnalysis {
        let sample = ChapterTextSampler.sample(text: chapter.plainText, maxLength: 3200)
        let lower = sample.lowercased()

        var scores = scoreMoods(in: lower)
        let sentiment = averageSentiment(in: sample)
        let pacing = measurePacing(in: sample)

        // Blend sentiment & pacing into mood scores
        if sentiment > 0.25 {
            scores[.serene, default: 0] += 1.5
            scores[.cozy, default: 0] += 1.2
            scores[.romantic, default: 0] += 1.0
        } else if sentiment < -0.25 {
            scores[.melancholic, default: 0] += 1.5
            scores[.ominous, default: 0] += 1.2
            scores[.tense, default: 0] += 1.0
        }

        if pacing.exclamationDensity > 0.08 {
            scores[.epic, default: 0] += 1.4
            scores[.chaotic, default: 0] += 1.2
            scores[.tense, default: 0] += 1.0
        }

        let sorted = scores.sorted { $0.value > $1.value }
        let primary = (sorted.first?.value ?? 0) > 0 ? sorted[0].key : bookTone.overallMood
        let secondary = sorted.dropFirst().first.flatMap { $0.value > 0 ? $0.key : nil }

        let rawEnergy = clamp(0.32 + pacing.exclamationDensity * 3.0 + (primary == .epic || primary == .chaotic || primary == .adventurous ? 0.30 : 0.0) - (primary == .serene || primary == .cozy ? 0.15 : 0.0))
        let energy = min(rawEnergy, preference.vibeMode.maxEnergyCap)
        let tension = clamp(0.25 + (sentiment < 0 ? abs(sentiment) * 0.45 : 0.0) + (primary == .tense || primary == .ominous || primary == .mysterious || primary == .chaotic ? 0.35 : 0.0))

        let settingCue = detectSettingCue(in: lower) ?? bookTone.primarySetting.displayName.lowercased()
        let instrumentationHint: String = switch preference.vibeMode {
        case .chillLoFi:
            "mellow lo-fi & felt piano"
        case .calmAmbient:
            "soft ambient pads"
        case .cinematic:
            "orchestral film score"
        case .dynamic:
            preference.instrumentalOnly
                ? (primary.instrumentalDescriptors.first ?? "ambient soundtrack")
                : (primary.vocalDescriptors.first ?? "atmospheric indie")
        }

        let queries = MoodQueryBuilder.buildQueries(
            primaryMood: primary,
            secondaryMood: secondary,
            settingCue: settingCue,
            instrumentationHint: instrumentationHint,
            bookTone: bookTone,
            preference: preference
        )

        let vibeNote = preference.vibeMode == .dynamic ? "" : " Blended for \(preference.vibeMode.displayName) vibe."
        let rationale = "Detected \(primary.displayName.lowercased()) tone (\(settingCue)) via on-device sentiment and literary pacing.\(vibeNote)"

        return ChapterMoodAnalysis(
            primaryMood: primary,
            secondaryMood: secondary,
            energy: energy,
            tension: tension,
            settingCue: settingCue,
            instrumentationHint: instrumentationHint,
            searchQueries: queries,
            rationale: rationale,
            source: .onDeviceNLP
        )
    }

    private func averageSentiment(in text: String) -> Double {
        let tagger = NLTagger(tagSchemes: [.sentimentScore])
        tagger.string = text
        var total = 0.0
        var count = 0

        tagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .paragraph, scheme: .sentimentScore) { tag, _ in
            if let raw = tag?.rawValue, let value = Double(raw) {
                total += value
                count += 1
            }
            return true
        }

        return count > 0 ? total / Double(count) : 0.0
    }

    private func measurePacing(in text: String) -> (exclamationDensity: Double, averageSentenceLength: Double) {
        let sentences = text.split(whereSeparator: { $0 == "." || $0 == "!" || $0 == "?" })
        let exclamations = text.filter { $0 == "!" }.count
        let sentenceCount = max(sentences.count, 1)
        let wordCount = max(text.split(whereSeparator: { $0.isWhitespace }).count, 1)
        return (
            exclamationDensity: Double(exclamations) / Double(sentenceCount),
            averageSentenceLength: Double(wordCount) / Double(sentenceCount)
        )
    }

    private func scoreMoods(in lower: String) -> [MoodCategory: Double] {
        let lexicons: [MoodCategory: [String]] = [
            .cozy: ["tea", "kettle", "fireplace", "warm", "lamp", "bookshop", "blanket", "hearth", "smiling", "gentle", "coffee", "bakery"],
            .serene: ["peaceful", "quiet", "calm", "breeze", "meadow", "sunlight", "stillness", "softly", "tranquil", "garden", "dawn"],
            .melancholic: ["grief", "tears", "lonely", "sorrow", "ashes", "empty", "faded", "weeping", "farewell", "cold", "loss"],
            .tense: ["pulse", "froze", "heart", "hammering", "quickened", "knife", "escape", "breath", "urgent", "trap", "danger"],
            .mysterious: ["fog", "shadow", "secret", "whisper", "missing", "alley", "clue", "riddle", "disappeared", "midnight", "cobblestone"],
            .epic: ["thunder", "roaring", "battle", "blaze", "kingdom", "sword", "tempest", "towering", "lightning", "fierce", "destiny"],
            .romantic: ["kiss", "embrace", "beloved", "tender", "blushed", "longing", "hand in hand", "darling", "affection", "gaze"],
            .whimsical: ["lantern", "clockwork", "quirky", "sparkle", "curious", "teapot", "magician", "laughter", "wonder", "carousel"],
            .ominous: ["dread", "doom", "crept", "curse", "abyss", "omen", "haunted", "darkness", "grave", "sinister"],
            .adventurous: ["voyage", "compass", "horizon", "expedition", "mountain", "trail", "sail", "uncharted", "quest", "summit"],
            .nostalgic: ["remembered", "childhood", "years ago", "photograph", "attic", "memory", "autumn", "grandfather", "old"],
            .chaotic: ["screamed", "shattered", "chaos", "explosion", "panic", "frenzy", "collapse", "crash", "riot"]
        ]

        var scores: [MoodCategory: Double] = [:]
        for (mood, words) in lexicons {
            var score = 0.0
            for word in words {
                if lower.contains(word) {
                    score += 1.0
                }
            }
            scores[mood] = score
        }
        return scores
    }

    private func detectSetting(in lower: String) -> LiterarySetting {
        let settingKeywords: [(LiterarySetting, [String])] = [
            (.maritime, ["lighthouse", "harbor", "sea", "waves", "vessel", "reef", "sail", "ocean"]),
            (.gothic, ["cathedral", "crypt", "candlelight", "manor", "cobblestone", "fog", "apothecary"]),
            (.sciFi, ["starship", "orbit", "android", "quantum", "airlock", "nebula", "cyber"]),
            (.fantasy, ["kingdom", "dragon", "wizard", "enchanted", "spell", "sword", "realm"]),
            (.noir, ["detective", "alley", "fedora", "precinct", "cigarette", "whiskey", "ledger"]),
            (.horror, ["blood", "scream", "corpse", "nightmare", "monster", "ritual"]),
            (.nature, ["forest", "meadow", "river", "mountain", "pine", "wilderness"]),
            (.historical, ["carriage", "parliament", "empire", "duke", "telegraph", "gaslit"]),
            (.urban, ["subway", "apartment", "neon", "traffic", "skyscraper", "cafe"])
        ]

        var best: (LiterarySetting, Int) = (.contemporary, 0)
        for (setting, keywords) in settingKeywords {
            let count = keywords.filter { lower.contains($0) }.count
            if count > best.1 {
                best = (setting, count)
            }
        }
        return best.0
    }

    private func detectSettingCue(in lower: String) -> String? {
        let cues: [(String, [String])] = [
            ("rainy evening", ["rain", "kettle", "window", "tea"]),
            ("foggy midnight", ["fog", "midnight", "alley", "shadow"]),
            ("stormy sea", ["waves", "lighthouse", "thunder", "storm"]),
            ("ancient forest", ["forest", "trees", "moss", "woods"]),
            ("candlelit room", ["candle", "hearth", "fireplace", "lamp"]),
            ("starlit void", ["stars", "orbit", "space", "void"])
        ]
        for (cue, words) in cues {
            if words.filter({ lower.contains($0) }).count >= 2 {
                return cue
            }
        }
        return nil
    }

    private func clamp(_ value: Double) -> Double {
        min(max(value, 0.0), 1.0)
    }
}
