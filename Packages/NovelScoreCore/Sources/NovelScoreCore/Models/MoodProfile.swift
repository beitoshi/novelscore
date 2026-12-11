import Foundation

public enum MoodCategory: String, Codable, Sendable, CaseIterable {
    case serene
    case melancholic
    case tense
    case mysterious
    case epic
    case romantic
    case whimsical
    case ominous
    case cozy
    case adventurous
    case nostalgic
    case chaotic

    public var displayName: String {
        switch self {
        case .serene: "Serene"
        case .melancholic: "Melancholic"
        case .tense: "Tense"
        case .mysterious: "Mysterious"
        case .epic: "Epic"
        case .romantic: "Romantic"
        case .whimsical: "Whimsical"
        case .ominous: "Ominous"
        case .cozy: "Cozy"
        case .adventurous: "Adventurous"
        case .nostalgic: "Nostalgic"
        case .chaotic: "Chaotic"
        }
    }

    public var sfSymbol: String {
        switch self {
        case .serene: "leaf.fill"
        case .melancholic: "cloud.rain.fill"
        case .tense: "bolt.heart.fill"
        case .mysterious: "moon.stars.fill"
        case .epic: "flame.fill"
        case .romantic: "heart.fill"
        case .whimsical: "sparkles"
        case .ominous: "eye.fill"
        case .cozy: "cup.and.saucer.fill"
        case .adventurous: "safari.fill"
        case .nostalgic: "clock.arrow.circlepath"
        case .chaotic: "tornado"
        }
    }

    public var accentHex: String {
        switch self {
        case .serene: "#4EA898"
        case .melancholic: "#5B7C99"
        case .tense: "#D95D39"
        case .mysterious: "#6A5ACD"
        case .epic: "#C87D28"
        case .romantic: "#C85A7C"
        case .whimsical: "#8E7CC3"
        case .ominous: "#5C4D7D"
        case .cozy: "#B57C4A"
        case .adventurous: "#2E8B57"
        case .nostalgic: "#9E7B66"
        case .chaotic: "#B83A3A"
        }
    }

    public var instrumentalDescriptors: [String] {
        switch self {
        case .serene: ["ambient piano", "soft acoustic", "peaceful instrumental"]
        case .melancholic: ["sad cello", "melancholic piano", "solo violin"]
        case .tense: ["suspense film score", "dark minimalist strings", "thriller soundtrack"]
        case .mysterious: ["mysterious ambient", "noir cello", "ethereal dark score"]
        case .epic: ["epic orchestral", "cinematic soundtrack", "sweeping strings"]
        case .romantic: ["romantic piano", "tender strings", "warm acoustic"]
        case .whimsical: ["whimsical celesta", "light chamber music", "playful orchestral"]
        case .ominous: ["dark drone ambient", "ominous orchestral", "gothic horror score"]
        case .cozy: ["warm lo-fi acoustic", "rainy day jazz piano", "hearthside guitar"]
        case .adventurous: ["adventure film score", "folk orchestral", "soaring strings"]
        case .nostalgic: ["nostalgic felt piano", "warm tape ambient", "bittersweet strings"]
        case .chaotic: ["intense percussion score", "frenetic strings", "dramatic action score"]
        }
    }

    public var vocalDescriptors: [String] {
        switch self {
        case .serene: ["dreamy indie folk", "calm acoustic", "soft ambient pop"]
        case .melancholic: ["melancholic indie", "slow sad acoustic", "chamber folk"]
        case .tense: ["dark trip hop", "moody electronic", "brooding alt rock"]
        case .mysterious: ["ethereal dream pop", "dark indie", "atmospheric noir"]
        case .epic: ["cinematic post rock", "anthemic orchestral rock", "dramatic indie"]
        case .romantic: ["warm indie soul", "intimate acoustic", "lush dream pop"]
        case .whimsical: ["quirky chamber pop", "storybook indie folk", "bright baroque pop"]
        case .ominous: ["gothic darkwave", "haunting folk", "dark ambient"]
        case .cozy: ["cozy coffeehouse", "warm indie folk", "mellow jazz"]
        case .adventurous: ["uplifting indie folk", "world fusion", "anthemic folk rock"]
        case .nostalgic: ["vintage indie", "warm shoegaze", "bittersweet folk"]
        case .chaotic: ["post punk", "urgent electronic", "dramatic rock"]
        }
    }
}

public enum LiterarySetting: String, Codable, Sendable, CaseIterable {
    case fantasy
    case sciFi
    case noir
    case historical
    case horror
    case contemporary
    case nature
    case maritime
    case urban
    case gothic

    public var displayName: String {
        switch self {
        case .fantasy: "Fantasy"
        case .sciFi: "Sci-Fi"
        case .noir: "Noir"
        case .historical: "Historical"
        case .horror: "Horror"
        case .contemporary: "Contemporary"
        case .nature: "Nature"
        case .maritime: "Maritime"
        case .urban: "Urban"
        case .gothic: "Gothic"
        }
    }

    public var queryFlavor: String {
        switch self {
        case .fantasy: "fantasy"
        case .sciFi: "sci-fi synth"
        case .noir: "noir jazz"
        case .historical: "chamber strings"
        case .horror: "dark ambient"
        case .contemporary: "modern"
        case .nature: "pastoral"
        case .maritime: "sea ambient"
        case .urban: "lo-fi"
        case .gothic: "gothic"
        }
    }
}

public struct BookToneProfile: Codable, Sendable, Equatable {
    public var primarySetting: LiterarySetting
    public var overallMood: MoodCategory
    public var styleKeywords: [String]

    public init(
        primarySetting: LiterarySetting,
        overallMood: MoodCategory,
        styleKeywords: [String] = []
    ) {
        self.primarySetting = primarySetting
        self.overallMood = overallMood
        self.styleKeywords = styleKeywords
    }
}

public enum AnalysisSource: String, Codable, Sendable {
    case appleIntelligence
    case onDeviceNLP

    public var displayName: String {
        switch self {
        case .appleIntelligence: "Apple Intelligence"
        case .onDeviceNLP: "On-Device NLP"
        }
    }
}

public struct ChapterMoodAnalysis: Codable, Sendable, Equatable {
    public var primaryMood: MoodCategory
    public var secondaryMood: MoodCategory?
    public var energy: Double
    public var tension: Double
    public var settingCue: String?
    public var instrumentationHint: String
    public var searchQueries: [String]
    public var rationale: String
    public var source: AnalysisSource

    public init(
        primaryMood: MoodCategory,
        secondaryMood: MoodCategory? = nil,
        energy: Double,
        tension: Double,
        settingCue: String? = nil,
        instrumentationHint: String,
        searchQueries: [String],
        rationale: String,
        source: AnalysisSource
    ) {
        self.primaryMood = primaryMood
        self.secondaryMood = secondaryMood
        self.energy = min(max(energy, 0.0), 1.0)
        self.tension = min(max(tension, 0.0), 1.0)
        self.settingCue = settingCue
        self.instrumentationHint = instrumentationHint
        self.searchQueries = searchQueries
        self.rationale = rationale
        self.source = source
    }
}
