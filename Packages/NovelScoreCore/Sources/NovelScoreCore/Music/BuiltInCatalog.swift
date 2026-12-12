import Foundation

public enum BuiltInCatalog {
    public struct Entry: Sendable, Equatable {
        public let id: String
        public let uri: String
        public let title: String
        public let resourceName: String
        public let durationMs: Int
        public let moods: [MoodCategory]
        public let tags: [String]
        public let composer: String
        public let sourceName: String
        public let sourceURL: URL
        public let licenseName: String
        public let licenseURL: URL

        public var attributionNotice: String {
            "\"\(title)\" \(composer) (\(sourceName)) — Licensed under Creative Commons: By Attribution 4.0 License (\(licenseURL.absoluteString))."
        }

        public init(
            id: String,
            title: String,
            resourceName: String,
            durationMs: Int,
            moods: [MoodCategory],
            tags: [String],
            composer: String = "Kevin MacLeod",
            sourceName: String = "incompetech.com",
            sourceURL: URL = URL(string: "https://incompetech.com/")!,
            licenseName: String = "CC-BY 4.0",
            licenseURL: URL = URL(string: "https://creativecommons.org/licenses/by/4.0/")!
        ) {
            self.id = id
            self.uri = "novelscore:builtin:\(id)"
            self.title = title
            self.resourceName = resourceName
            self.durationMs = durationMs
            self.moods = moods
            self.tags = tags
            self.composer = composer
            self.sourceName = sourceName
            self.sourceURL = sourceURL
            self.licenseName = licenseName
            self.licenseURL = licenseURL
        }

        public func toMusicTrack() -> MusicTrack {
            MusicTrack(
                id: id,
                uri: uri,
                title: title,
                artist: composer,
                album: "Incompetech (CC-BY 4.0)",
                artworkURL: nil,
                durationMs: durationMs,
                providerID: "builtin",
                attribution: TrackAttribution(
                    composer: composer,
                    sourceName: sourceName,
                    sourceURL: sourceURL,
                    licenseName: licenseName,
                    licenseURL: licenseURL,
                    noticeText: attributionNotice
                )
            )
        }
    }

    public static let entries: [Entry] = [
        // MARK: - Chill & Lo-Fi / Cozy / Jazz (8)
        Entry(
            id: "study_and_relax",
            title: "Study And Relax",
            resourceName: "study_and_relax",
            durationMs: 223_333,
            moods: [.cozy, .serene],
            tags: ["lofi", "lo-fi", "chill", "study", "relax", "calm", "soft", "piano", "beats", "instrumental", "ambient"]
        ),
        Entry(
            id: "late_night_radio",
            title: "Late Night Radio",
            resourceName: "late_night_radio",
            durationMs: 263_542,
            moods: [.cozy, .nostalgic, .melancholic],
            tags: ["lofi", "lo-fi", "chill", "night", "rain", "rainy", "jazz", "warm", "nostalgic", "soft", "instrumental"]
        ),
        Entry(
            id: "i_knew_a_guy",
            title: "I Knew a Guy",
            resourceName: "i_knew_a_guy",
            durationMs: 166_880,
            moods: [.nostalgic, .melancholic],
            tags: ["jazz", "noir", "rain", "rainy", "lofi", "chill", "piano", "saxophone", "slow", "moody", "instrumental"]
        ),
        Entry(
            id: "comfortable_mystery",
            title: "Comfortable Mystery",
            resourceName: "comfortable_mystery",
            durationMs: 236_374,
            moods: [.mysterious, .cozy],
            tags: ["mystery", "investigation", "detective", "quiet", "ambient", "chill", "subtle", "noir", "instrumental"]
        ),
        Entry(
            id: "chill_wave",
            title: "Chill Wave",
            resourceName: "chill_wave",
            durationMs: 240_000,
            moods: [.cozy, .serene],
            tags: ["lofi", "lo-fi", "chill", "synth", "smooth", "study", "calm", "beats", "relax", "warm", "instrumental"]
        ),
        Entry(
            id: "vibing_over_venus",
            title: "Vibing Over Venus",
            resourceName: "vibing_over_venus",
            durationMs: 411_064,
            moods: [.cozy, .whimsical, .nostalgic],
            tags: ["lofi", "lo-fi", "chill", "jazz", "groove", "smooth", "study", "warm", "cafe", "cozy", "instrumental"]
        ),
        Entry(
            id: "bossa_antigua",
            title: "Bossa Antigua",
            resourceName: "bossa_antigua",
            durationMs: 283_286,
            moods: [.cozy, .romantic, .nostalgic],
            tags: ["bossa", "jazz", "acoustic", "warm", "chill", "lofi", "cafe", "gentle", "soft", "guitar", "instrumental"]
        ),
        Entry(
            id: "night_on_the_docks_sax",
            title: "Night on the Docks - Sax",
            resourceName: "night_on_the_docks_sax",
            durationMs: 174_000,
            moods: [.nostalgic, .mysterious, .cozy],
            tags: ["jazz", "noir", "saxophone", "night", "rain", "rainy", "chill", "lofi", "smoky", "moody", "instrumental"]
        ),

        // MARK: - Calm Ambient / Serene / Romantic / Melancholic (8)
        Entry(
            id: "clear_waters",
            title: "Clear Waters",
            resourceName: "clear_waters",
            durationMs: 128_038,
            moods: [.serene, .romantic],
            tags: ["ambient", "calm", "serene", "peaceful", "meditation", "water", "gentle", "nature", "soundscape", "instrumental"]
        ),
        Entry(
            id: "luminous_rain",
            title: "Luminous Rain",
            resourceName: "luminous_rain",
            durationMs: 114_077,
            moods: [.serene, .melancholic],
            tags: ["rain", "rainy", "ambient", "calm", "gentle", "peaceful", "soft", "soundscape", "piano", "instrumental"]
        ),
        Entry(
            id: "calmant",
            title: "Calmant",
            resourceName: "calmant",
            durationMs: 204_000,
            moods: [.serene, .melancholic, .nostalgic],
            tags: ["piano", "calm", "ambient", "serene", "minimal", "quiet", "reflective", "peaceful", "sleep", "instrumental"]
        ),
        Entry(
            id: "evening_fall_piano",
            title: "Evening Fall - Piano",
            resourceName: "evening_fall_piano",
            durationMs: 165_068,
            moods: [.romantic, .melancholic, .nostalgic],
            tags: ["piano", "romantic", "evening", "tender", "soft", "gentle", "calm", "emotional", "reflective", "instrumental"]
        ),
        Entry(
            id: "evening_fall_harp",
            title: "Evening Fall - Harp",
            resourceName: "evening_fall_harp",
            durationMs: 145_215,
            moods: [.serene, .romantic, .whimsical],
            tags: ["harp", "calm", "serene", "romantic", "dreamy", "peaceful", "ethereal", "ambient", "gentle", "instrumental"]
        ),
        Entry(
            id: "windswept",
            title: "Windswept",
            resourceName: "windswept",
            durationMs: 208_291,
            moods: [.serene, .nostalgic, .romantic],
            tags: ["ambient", "calm", "acoustic", "warm", "breeze", "nature", "reflective", "peaceful", "uplifting", "instrumental"]
        ),
        Entry(
            id: "floating_cities",
            title: "Floating Cities",
            resourceName: "floating_cities",
            durationMs: 184_000,
            moods: [.serene, .mysterious],
            tags: ["ambient", "atmospheric", "ethereal", "space", "calm", "floating", "soundscape", "meditative", "dreamy", "instrumental"]
        ),
        Entry(
            id: "touching_moments_two",
            title: "Touching Moments Two - Higher",
            resourceName: "touching_moments_two",
            durationMs: 174_182,
            moods: [.romantic, .melancholic],
            tags: ["romantic", "emotional", "piano", "strings", "tender", "heartfelt", "warm", "cinematic", "calm", "instrumental"]
        ),

        // MARK: - Mysterious / Whimsical / Fantasy / Melancholic (6)
        Entry(
            id: "midnight_tale",
            title: "Midnight Tale",
            resourceName: "midnight_tale",
            durationMs: 161_507,
            moods: [.whimsical, .mysterious],
            tags: ["whimsical", "fantasy", "storybook", "magic", "curious", "playful", "night", "celesta", "instrumental"]
        ),
        Entry(
            id: "enchanted_journey",
            title: "Enchanted Journey",
            resourceName: "enchanted_journey",
            durationMs: 269_500,
            moods: [.whimsical, .adventurous, .serene],
            tags: ["fantasy", "magical", "adventure", "wonder", "ambient", "ethereal", "calm", "cinematic", "instrumental"]
        ),
        Entry(
            id: "magic_forest",
            title: "Magic Forest",
            resourceName: "magic_forest",
            durationMs: 260_000,
            moods: [.whimsical, .serene, .mysterious],
            tags: ["fantasy", "forest", "magical", "whimsical", "ethereal", "wonder", "flute", "ambient", "nature", "instrumental"]
        ),
        Entry(
            id: "myst_on_the_moor",
            title: "Myst on the Moor",
            resourceName: "myst_on_the_moor",
            durationMs: 228_966,
            moods: [.mysterious, .melancholic, .ominous],
            tags: ["mystery", "fog", "moor", "gothic", "atmospheric", "ambient", "haunting", "suspense", "eerie", "instrumental"]
        ),
        Entry(
            id: "teller_of_the_tales",
            title: "Teller of the Tales",
            resourceName: "teller_of_the_tales",
            durationMs: 212_308,
            moods: [.whimsical, .adventurous, .cozy],
            tags: ["storybook", "fantasy", "folk", "medieval", "acoustic", "tavern", "whimsical", "playful", "adventure", "instrumental"]
        ),
        Entry(
            id: "past_sadness",
            title: "Past Sadness",
            resourceName: "past_sadness",
            durationMs: 213_333,
            moods: [.melancholic, .nostalgic],
            tags: ["melancholic", "nostalgic", "reflective", "piano", "chill", "sad", "rain", "quiet", "emotional", "slow", "instrumental"]
        ),

        // MARK: - Cinematic / Epic / Tense / Ominous / Chaotic (6)
        Entry(
            id: "sovereign",
            title: "Sovereign",
            resourceName: "sovereign",
            durationMs: 371_507,
            moods: [.epic, .adventurous],
            tags: ["cinematic", "orchestral", "score", "fantasy", "noble", "journey", "sweeping", "strings", "instrumental"]
        ),
        Entry(
            id: "darkest_child",
            title: "Darkest Child",
            resourceName: "darkest_child",
            durationMs: 238_605,
            moods: [.ominous, .melancholic, .mysterious],
            tags: ["dark", "ominous", "gothic", "haunting", "eerie", "horror", "piano", "shadow", "instrumental"]
        ),
        Entry(
            id: "volatile_reaction",
            title: "Volatile Reaction",
            resourceName: "volatile_reaction",
            durationMs: 165_290,
            moods: [.chaotic, .tense, .epic],
            tags: ["chaotic", "intense", "battle", "cinematic", "urgent", "action", "dramatic", "orchestral", "instrumental"]
        ),
        Entry(
            id: "crusade",
            title: "Crusade",
            resourceName: "crusade",
            durationMs: 198_667,
            moods: [.epic, .adventurous, .tense],
            tags: ["epic", "cinematic", "orchestral", "heroic", "battle", "journey", "score", "dramatic", "adventure", "strings", "instrumental"]
        ),
        Entry(
            id: "nerves",
            title: "Nerves",
            resourceName: "nerves",
            durationMs: 172_153,
            moods: [.tense, .ominous, .mysterious],
            tags: ["tense", "suspense", "thriller", "dark", "anxious", "pulse", "investigation", "cinematic", "eerie", "instrumental"]
        ),
        Entry(
            id: "day_of_chaos",
            title: "Day of Chaos",
            resourceName: "day_of_chaos",
            durationMs: 249_609,
            moods: [.chaotic, .tense, .ominous],
            tags: ["chaotic", "intense", "dark", "dramatic", "action", "urgent", "cinematic", "battle", "suspense", "instrumental"]
        )
    ]

    public static func entry(forURI uri: String) -> Entry? {
        entries.first { $0.uri == uri || $0.id == uri }
    }

    public static func search(query: String, limit: Int = 5) -> [MusicTrack] {
        let clampedLimit = max(1, limit)
        let tokens = query
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count >= 2 }

        if tokens.isEmpty {
            return Array(entries.prefix(clampedLimit)).map { $0.toMusicTrack() }
        }

        let scored: [(offset: Int, entry: Entry, score: Int)] = entries.enumerated().map { index, entry in
            let titleLower = entry.title.lowercased()
            let moodValues = Set(entry.moods.map { $0.rawValue.lowercased() })
            let tagSet = Set(entry.tags.map { $0.lowercased() })

            var score = 0
            for token in tokens {
                if moodValues.contains(token) || tagSet.contains(token) {
                    score += 3
                } else if titleLower.contains(token) || entry.tags.contains(where: { $0.contains(token) }) {
                    score += 1
                }
            }
            return (index, entry, score)
        }

        let sorted = scored.sorted { lhs, rhs in
            if lhs.score != rhs.score {
                return lhs.score > rhs.score
            }
            return lhs.offset < rhs.offset
        }

        return Array(sorted.prefix(clampedLimit)).map { $0.entry.toMusicTrack() }
    }
}
