import Foundation

public actor SoundtrackPrefetcher {
    public struct RequestKey: Hashable, Sendable {
        public let bookID: UUID
        public let chapterID: String
        public let vibeMode: MusicVibeMode
        public let instrumentalOnly: Bool
        public let providerID: String

        public init(
            bookID: UUID,
            chapterID: String,
            vibeMode: MusicVibeMode,
            instrumentalOnly: Bool,
            providerID: String
        ) {
            self.bookID = bookID
            self.chapterID = chapterID
            self.vibeMode = vibeMode
            self.instrumentalOnly = instrumentalOnly
            self.providerID = providerID
        }
    }

    private var inFlightKey: RequestKey?
    private var inFlightTask: Task<ChapterSoundtrack?, Never>?

    public init() {}

    public static func shouldPrefetch(
        isLowPowerMode: Bool,
        isThermalConstrained: Bool,
        isAlreadyCached: Bool
    ) -> Bool {
        !isAlreadyCached && !isLowPowerMode && !isThermalConstrained
    }

    @discardableResult
    public func startPrefetch(
        key: RequestKey,
        chapter: Chapter,
        bookTone: BookToneProfile,
        preference: BookMusicPreference,
        usedTrackIDs: Set<String>,
        analyzer: ChapterMoodAnalyzing,
        provider: MusicProvider
    ) -> Task<ChapterSoundtrack?, Never> {
        if inFlightKey == key, let existing = inFlightTask {
            return existing
        }

        inFlightTask?.cancel()
        inFlightKey = key

        let task = Task.detached(priority: .utility) { () -> ChapterSoundtrack? in
            guard !Task.isCancelled else { return nil }
            let coordinator = SoundtrackCoordinator(analyzer: analyzer, provider: provider)
            do {
                let soundtrack = try await coordinator.prepareSoundtrack(
                    for: chapter,
                    bookTone: bookTone,
                    preference: preference,
                    usedTrackIDs: usedTrackIDs
                )
                guard !Task.isCancelled, !soundtrack.tracks.isEmpty else { return nil }
                return soundtrack
            } catch {
                return nil
            }
        }

        inFlightTask = task
        return task
    }

    public func awaitInFlight(for key: RequestKey) async -> ChapterSoundtrack? {
        guard inFlightKey == key, let task = inFlightTask else {
            return nil
        }
        let result = await task.value
        if inFlightKey == key {
            inFlightKey = nil
            inFlightTask = nil
        }
        return result
    }

    public func clearIfMatching(_ key: RequestKey) {
        if inFlightKey == key {
            inFlightKey = nil
            inFlightTask = nil
        }
    }

    public func cancelAll() {
        inFlightTask?.cancel()
        inFlightKey = nil
        inFlightTask = nil
    }
}
