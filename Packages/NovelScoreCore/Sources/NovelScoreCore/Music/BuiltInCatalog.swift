import Foundation

public enum BuiltInCatalog {
    public struct Entry: Sendable, Equatable {
        public let id: String
        public let uri: String
        public let title: String
        public let resourceName: String
        public let durationMs: Int
        public let moods: [MoodCategory]
        public let vibes: [MusicVibeMode]
        public let tags: [String]
        public let composer: String
        public let sourceName: String
        public let sourceURL: URL
        public let licenseName: String
        public let licenseURL: URL

        public var attributionNotice: String {
            if licenseName.hasPrefix("CC0") {
                return "\"\(title)\" by \(composer) (\(sourceName)) — Dedicated to the Public Domain under \(licenseName) (\(licenseURL.absoluteString))."
            }
            return "\"\(title)\" by \(composer) (\(sourceName)) — Licensed under Creative Commons: By Attribution 4.0 License (\(licenseURL.absoluteString))."
        }

        public init(
            id: String,
            title: String,
            resourceName: String,
            durationMs: Int,
            moods: [MoodCategory],
            vibes: [MusicVibeMode] = [.dynamic],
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
            self.vibes = vibes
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
                album: "\(sourceName) (\(licenseName))",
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

    private static let holiznaSourceURL = URL(string: "https://freemusicarchive.org/music/holiznacc0/")!
    private static let cc0LicenseURL = URL(string: "https://creativecommons.org/publicdomain/zero/1.0/")!
    private static let scottSourceURL = URL(string: "https://www.scottbuckley.com.au/library/")!
    private static let ccByLicenseURL = URL(string: "https://creativecommons.org/licenses/by/4.0/")!

    public static let entries: [Entry] = [
        // MARK: - Chill & Lo-Fi (10): 6 HoliznaCC0 (CC0 1.0) + 4 Kevin MacLeod (CC-BY 4.0)
        Entry(
            id: "calm_currents",
            title: "Calm Currents",
            resourceName: "calm_currents",
            durationMs: 147_648,
            moods: [.cozy, .serene],
            vibes: [.chillLoFi, .dynamic],
            tags: ["lofi", "lo-fi", "chill", "chillhop", "study", "calm", "relax", "beats", "warm", "piano", "instrumental"],
            composer: "HoliznaCC0",
            sourceName: "freemusicarchive.org",
            sourceURL: holiznaSourceURL,
            licenseName: "CC0 1.0",
            licenseURL: cc0LicenseURL
        ),
        Entry(
            id: "fire_place",
            title: "Fire Place",
            resourceName: "fire_place",
            durationMs: 170_280,
            moods: [.cozy, .nostalgic],
            vibes: [.chillLoFi, .dynamic],
            tags: ["lofi", "lo-fi", "chill", "chillhop", "cozy", "warm", "fireplace", "study", "beats", "acoustic", "instrumental"],
            composer: "HoliznaCC0",
            sourceName: "freemusicarchive.org",
            sourceURL: holiznaSourceURL,
            licenseName: "CC0 1.0",
            licenseURL: cc0LicenseURL
        ),
        Entry(
            id: "snow_drift",
            title: "Snow Drift",
            resourceName: "snow_drift",
            durationMs: 173_616,
            moods: [.serene, .melancholic, .cozy],
            vibes: [.chillLoFi, .dynamic],
            tags: ["lofi", "lo-fi", "chill", "chillhop", "winter", "soft", "piano", "rainy", "dreamy", "beats", "instrumental"],
            composer: "HoliznaCC0",
            sourceName: "freemusicarchive.org",
            sourceURL: holiznaSourceURL,
            licenseName: "CC0 1.0",
            licenseURL: cc0LicenseURL
        ),
        Entry(
            id: "ocean_memory",
            title: "Ocean Memory",
            resourceName: "ocean_memory",
            durationMs: 150_840,
            moods: [.nostalgic, .melancholic, .romantic],
            vibes: [.chillLoFi, .dynamic],
            tags: ["lofi", "lo-fi", "chill", "chillwave", "nostalgic", "dreamy", "soft", "beats", "ambient", "instrumental"],
            composer: "HoliznaCC0",
            sourceName: "freemusicarchive.org",
            sourceURL: holiznaSourceURL,
            licenseName: "CC0 1.0",
            licenseURL: cc0LicenseURL
        ),
        Entry(
            id: "a_little_shade",
            title: "A Little Shade",
            resourceName: "a_little_shade",
            durationMs: 178_560,
            moods: [.mysterious, .cozy, .tense],
            vibes: [.chillLoFi, .dynamic],
            tags: ["lofi", "lo-fi", "chill", "dark", "moody", "rainy", "late", "night", "chillhop", "beats", "instrumental"],
            composer: "HoliznaCC0",
            sourceName: "freemusicarchive.org",
            sourceURL: holiznaSourceURL,
            licenseName: "CC0 1.0",
            licenseURL: cc0LicenseURL
        ),
        Entry(
            id: "before_everything",
            title: "Before Everything",
            resourceName: "before_everything",
            durationMs: 171_192,
            moods: [.nostalgic, .melancholic, .cozy],
            vibes: [.chillLoFi, .dynamic],
            tags: ["lofi", "lo-fi", "chill", "nostalgic", "chillhop", "piano", "warm", "melancholic", "study", "instrumental"],
            composer: "HoliznaCC0",
            sourceName: "freemusicarchive.org",
            sourceURL: holiznaSourceURL,
            licenseName: "CC0 1.0",
            licenseURL: cc0LicenseURL
        ),
        Entry(
            id: "study_and_relax",
            title: "Study And Relax",
            resourceName: "study_and_relax",
            durationMs: 223_333,
            moods: [.cozy, .serene],
            vibes: [.chillLoFi, .dynamic],
            tags: ["lofi", "lo-fi", "chill", "study", "relax", "calm", "soft", "piano", "beats", "instrumental"]
        ),
        Entry(
            id: "late_night_radio",
            title: "Late Night Radio",
            resourceName: "late_night_radio",
            durationMs: 263_542,
            moods: [.cozy, .nostalgic, .melancholic],
            vibes: [.chillLoFi, .dynamic],
            tags: ["lofi", "lo-fi", "chill", "night", "rain", "rainy", "jazz", "warm", "nostalgic", "soft", "instrumental"]
        ),
        Entry(
            id: "i_knew_a_guy",
            title: "I Knew a Guy",
            resourceName: "i_knew_a_guy",
            durationMs: 166_880,
            moods: [.nostalgic, .melancholic],
            vibes: [.chillLoFi, .dynamic],
            tags: ["jazz", "noir", "rain", "rainy", "lofi", "chill", "piano", "saxophone", "slow", "moody", "instrumental"]
        ),
        Entry(
            id: "comfortable_mystery",
            title: "Comfortable Mystery",
            resourceName: "comfortable_mystery",
            durationMs: 236_374,
            moods: [.mysterious, .cozy],
            vibes: [.chillLoFi, .dynamic],
            tags: ["mystery", "investigation", "detective", "quiet", "chill", "lofi", "subtle", "noir", "instrumental"]
        ),

        // MARK: - Calm Ambient (9): 4 Scott Buckley (CC-BY 4.0) + 5 Kevin MacLeod (CC-BY 4.0)
        Entry(
            id: "aurora",
            title: "Aurora",
            resourceName: "aurora",
            durationMs: 498_767,
            moods: [.serene, .romantic],
            vibes: [.calmAmbient, .dynamic],
            tags: ["ambient", "calm", "serene", "peaceful", "soundscape", "pads", "warm", "strings", "minimalist", "instrumental"],
            composer: "Scott Buckley",
            sourceName: "scottbuckley.com.au",
            sourceURL: scottSourceURL,
            licenseName: "CC-BY 4.0",
            licenseURL: ccByLicenseURL
        ),
        Entry(
            id: "penumbra",
            title: "Penumbra",
            resourceName: "penumbra",
            durationMs: 449_783,
            moods: [.melancholic, .serene, .nostalgic],
            vibes: [.calmAmbient, .dynamic],
            tags: ["ambient", "calm", "melancholic", "strings", "soundscape", "soft", "reflective", "peaceful", "minimalist", "instrumental"],
            composer: "Scott Buckley",
            sourceName: "scottbuckley.com.au",
            sourceURL: scottSourceURL,
            licenseName: "CC-BY 4.0",
            licenseURL: ccByLicenseURL
        ),
        Entry(
            id: "meanwhile",
            title: "Meanwhile",
            resourceName: "meanwhile",
            durationMs: 325_830,
            moods: [.serene, .whimsical, .romantic],
            vibes: [.calmAmbient, .dynamic],
            tags: ["ambient", "piano", "calm", "dreamy", "ethereal", "peaceful", "soundscape", "felt", "soft", "instrumental"],
            composer: "Scott Buckley",
            sourceName: "scottbuckley.com.au",
            sourceURL: scottSourceURL,
            licenseName: "CC-BY 4.0",
            licenseURL: ccByLicenseURL
        ),
        Entry(
            id: "unraveling",
            title: "Unraveling",
            resourceName: "unraveling",
            durationMs: 444_024,
            moods: [.melancholic, .mysterious, .serene],
            vibes: [.calmAmbient, .dynamic],
            tags: ["ambient", "dark", "soundscape", "cello", "drone", "atmospheric", "quiet", "strings", "minimalist", "instrumental"],
            composer: "Scott Buckley",
            sourceName: "scottbuckley.com.au",
            sourceURL: scottSourceURL,
            licenseName: "CC-BY 4.0",
            licenseURL: ccByLicenseURL
        ),
        Entry(
            id: "clear_waters",
            title: "Clear Waters",
            resourceName: "clear_waters",
            durationMs: 128_038,
            moods: [.serene, .romantic],
            vibes: [.calmAmbient, .dynamic],
            tags: ["ambient", "calm", "serene", "peaceful", "meditation", "water", "gentle", "nature", "soundscape", "instrumental"]
        ),
        Entry(
            id: "luminous_rain",
            title: "Luminous Rain",
            resourceName: "luminous_rain",
            durationMs: 114_077,
            moods: [.serene, .melancholic],
            vibes: [.calmAmbient, .dynamic],
            tags: ["rain", "rainy", "ambient", "calm", "gentle", "peaceful", "soft", "soundscape", "piano", "instrumental"]
        ),
        Entry(
            id: "calmant",
            title: "Calmant",
            resourceName: "calmant",
            durationMs: 204_000,
            moods: [.serene, .melancholic, .nostalgic],
            vibes: [.calmAmbient, .dynamic],
            tags: ["piano", "calm", "ambient", "serene", "minimal", "quiet", "reflective", "peaceful", "sleep", "instrumental"]
        ),
        Entry(
            id: "evening_fall_piano",
            title: "Evening Fall - Piano",
            resourceName: "evening_fall_piano",
            durationMs: 165_068,
            moods: [.romantic, .melancholic, .nostalgic],
            vibes: [.calmAmbient, .dynamic],
            tags: ["piano", "romantic", "ambient", "evening", "tender", "soft", "gentle", "calm", "reflective", "instrumental"]
        ),
        Entry(
            id: "evening_fall_harp",
            title: "Evening Fall - Harp",
            resourceName: "evening_fall_harp",
            durationMs: 145_215,
            moods: [.serene, .romantic, .whimsical],
            vibes: [.calmAmbient, .dynamic],
            tags: ["harp", "calm", "serene", "romantic", "dreamy", "peaceful", "ethereal", "ambient", "gentle", "instrumental"]
        ),

        // MARK: - Cinematic Score & Dramatic/Fantasy (11): 5 Scott Buckley (CC-BY 4.0) + 6 Kevin MacLeod (CC-BY 4.0)
        Entry(
            id: "signal_to_noise",
            title: "Signal to Noise",
            resourceName: "signal_to_noise",
            durationMs: 353_525,
            moods: [.mysterious, .tense, .melancholic],
            vibes: [.cinematic, .dynamic],
            tags: ["cinematic", "film", "score", "soundtrack", "cello", "piano", "mysterious", "orchestral", "thriller", "instrumental"],
            composer: "Scott Buckley",
            sourceName: "scottbuckley.com.au",
            sourceURL: scottSourceURL,
            licenseName: "CC-BY 4.0",
            licenseURL: ccByLicenseURL
        ),
        Entry(
            id: "the_long_dark",
            title: "The Long Dark",
            resourceName: "the_long_dark",
            durationMs: 439_811,
            moods: [.tense, .ominous, .epic],
            vibes: [.cinematic, .dynamic],
            tags: ["cinematic", "film", "score", "orchestral", "soundtrack", "tense", "dramatic", "strings", "suspense", "instrumental"],
            composer: "Scott Buckley",
            sourceName: "scottbuckley.com.au",
            sourceURL: scottSourceURL,
            licenseName: "CC-BY 4.0",
            licenseURL: ccByLicenseURL
        ),
        Entry(
            id: "shoulders_of_giants",
            title: "Shoulders Of Giants",
            resourceName: "shoulders_of_giants",
            durationMs: 443_200,
            moods: [.epic, .adventurous, .nostalgic],
            vibes: [.cinematic, .dynamic],
            tags: ["cinematic", "film", "score", "orchestral", "soundtrack", "epic", "noble", "sweeping", "strings", "instrumental"],
            composer: "Scott Buckley",
            sourceName: "scottbuckley.com.au",
            sourceURL: scottSourceURL,
            licenseName: "CC-BY 4.0",
            licenseURL: ccByLicenseURL
        ),
        Entry(
            id: "balefire",
            title: "Balefire",
            resourceName: "balefire",
            durationMs: 339_971,
            moods: [.ominous, .tense, .chaotic],
            vibes: [.cinematic, .dynamic],
            tags: ["cinematic", "film", "score", "orchestral", "soundtrack", "dark", "fantasy", "suspense", "battle", "instrumental"],
            composer: "Scott Buckley",
            sourceName: "scottbuckley.com.au",
            sourceURL: scottSourceURL,
            licenseName: "CC-BY 4.0",
            licenseURL: ccByLicenseURL
        ),
        Entry(
            id: "rise_above",
            title: "Rise Above",
            resourceName: "rise_above",
            durationMs: 267_862,
            moods: [.epic, .adventurous],
            vibes: [.cinematic, .dynamic],
            tags: ["cinematic", "film", "score", "orchestral", "soundtrack", "epic", "heroic", "triumphant", "adventure", "instrumental"],
            composer: "Scott Buckley",
            sourceName: "scottbuckley.com.au",
            sourceURL: scottSourceURL,
            licenseName: "CC-BY 4.0",
            licenseURL: ccByLicenseURL
        ),
        Entry(
            id: "midnight_tale",
            title: "Midnight Tale",
            resourceName: "midnight_tale",
            durationMs: 161_507,
            moods: [.whimsical, .mysterious],
            vibes: [.dynamic, .cinematic],
            tags: ["whimsical", "fantasy", "storybook", "magic", "curious", "playful", "night", "celesta", "score", "instrumental"]
        ),
        Entry(
            id: "enchanted_journey",
            title: "Enchanted Journey",
            resourceName: "enchanted_journey",
            durationMs: 269_500,
            moods: [.whimsical, .adventurous, .serene],
            vibes: [.dynamic, .cinematic, .calmAmbient],
            tags: ["fantasy", "magical", "adventure", "wonder", "ambient", "ethereal", "calm", "cinematic", "instrumental"]
        ),
        Entry(
            id: "magic_forest",
            title: "Magic Forest",
            resourceName: "magic_forest",
            durationMs: 260_000,
            moods: [.whimsical, .serene, .mysterious],
            vibes: [.dynamic, .calmAmbient],
            tags: ["fantasy", "forest", "magical", "whimsical", "ethereal", "wonder", "flute", "ambient", "nature", "instrumental"]
        ),
        Entry(
            id: "myst_on_the_moor",
            title: "Myst on the Moor",
            resourceName: "myst_on_the_moor",
            durationMs: 228_966,
            moods: [.mysterious, .melancholic, .ominous],
            vibes: [.dynamic, .cinematic, .calmAmbient],
            tags: ["mystery", "fog", "moor", "gothic", "atmospheric", "ambient", "haunting", "suspense", "eerie", "instrumental"]
        ),
        Entry(
            id: "darkest_child",
            title: "Darkest Child",
            resourceName: "darkest_child",
            durationMs: 238_605,
            moods: [.ominous, .melancholic, .mysterious],
            vibes: [.dynamic, .cinematic],
            tags: ["dark", "ominous", "gothic", "haunting", "eerie", "horror", "piano", "shadow", "score", "instrumental"]
        ),
        Entry(
            id: "volatile_reaction",
            title: "Volatile Reaction",
            resourceName: "volatile_reaction",
            durationMs: 165_290,
            moods: [.chaotic, .tense, .epic],
            vibes: [.dynamic, .cinematic],
            tags: ["chaotic", "intense", "battle", "cinematic", "urgent", "action", "dramatic", "orchestral", "score", "instrumental"]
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

        let tokenSet = Set(tokens)
        let detectedVibe = detectVibe(from: tokenSet)

        let scored: [(offset: Int, entry: Entry, score: Int)] = entries.enumerated().map { index, entry in
            let titleLower = entry.title.lowercased()
            let moodValues = Set(entry.moods.map { $0.rawValue.lowercased() })
            let tagSet = Set(entry.tags.map { $0.lowercased() })

            var score = 0
            if let detectedVibe, entry.vibes.contains(detectedVibe) {
                score += 8
            }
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

    private static func detectVibe(from tokens: Set<String>) -> MusicVibeMode? {
        if !tokens.isDisjoint(with: ["lofi", "lo", "chillhop", "chillwave"]) {
            return .chillLoFi
        }
        if !tokens.isDisjoint(with: ["cinematic", "orchestral", "film", "score", "soundtrack"]) {
            return .cinematic
        }
        if !tokens.isDisjoint(with: ["ambient", "soundscape", "drone", "minimalist"]) {
            return .calmAmbient
        }
        return nil
    }
}
