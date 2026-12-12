import Foundation
import NovelScoreCore
import SwiftUI
import UIKit

public enum ReaderTheme: String, CaseIterable, Identifiable, Sendable {
    case paper
    case sepia
    case charcoal
    case midnight

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .paper: "Paper"
        case .sepia: "Sepia"
        case .charcoal: "Charcoal"
        case .midnight: "Midnight"
        }
    }

    public var backgroundColor: Color {
        switch self {
        case .paper: Color(red: 0.980, green: 0.973, blue: 0.953)
        case .sepia: Color(red: 0.95, green: 0.91, blue: 0.83)
        case .charcoal: Color(red: 0.14, green: 0.14, blue: 0.16)
        case .midnight: .black
        }
    }

    public var preferredColorScheme: ColorScheme {
        switch self {
        case .paper, .sepia: .light
        case .charcoal, .midnight: .dark
        }
    }

    public var textColor: Color {
        switch self {
        case .paper: Color(red: 0.125, green: 0.129, blue: 0.141)
        case .sepia: Color(red: 0.24, green: 0.18, blue: 0.13)
        case .charcoal: Color(red: 0.90, green: 0.89, blue: 0.86)
        case .midnight: Color(red: 0.84, green: 0.85, blue: 0.88)
        }
    }

    public var secondaryTextColor: Color {
        textColor.opacity(0.65)
    }

    public var uiBackgroundColor: UIColor {
        switch self {
        case .paper: UIColor(red: 0.980, green: 0.973, blue: 0.953, alpha: 1.0)
        case .sepia: UIColor(red: 0.95, green: 0.91, blue: 0.83, alpha: 1.0)
        case .charcoal: UIColor(red: 0.14, green: 0.14, blue: 0.16, alpha: 1.0)
        case .midnight: .black
        }
    }

    public var uiTextColor: UIColor {
        switch self {
        case .paper: UIColor(red: 0.14, green: 0.14, blue: 0.16, alpha: 1.0)
        case .sepia: UIColor(red: 0.24, green: 0.18, blue: 0.13, alpha: 1.0)
        case .charcoal: UIColor(red: 0.90, green: 0.89, blue: 0.86, alpha: 1.0)
        case .midnight: UIColor(red: 0.84, green: 0.85, blue: 0.88, alpha: 1.0)
        }
    }

    public var uiSecondaryTextColor: UIColor {
        uiTextColor.withAlphaComponent(0.65)
    }
}

public enum ReadingMode: String, CaseIterable, Identifiable, Sendable {
    case paginated
    case fade
    case scroll

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .paginated: "Curl"
        case .fade: "Fade"
        case .scroll: "Scroll"
        }
    }

    public var isPaginated: Bool {
        self != .scroll
    }
}

public enum ReaderFontChoice: String, CaseIterable, Identifiable, Sendable {
    case georgia
    case palatino
    case newYork
    case system

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .georgia: "Georgia"
        case .palatino: "Palatino"
        case .newYork: "New York"
        case .system: "System"
        }
    }

    public func font(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        switch self {
        case .georgia: .custom("Georgia", size: size)
        case .palatino: .custom("Palatino", size: size)
        case .newYork: .system(size: size, weight: weight, design: .serif)
        case .system: .system(size: size, weight: weight, design: .default)
        }
    }

    public func uiFont(size: CGFloat, isBold: Bool = false, isItalic: Bool = false) -> UIFont {
        var base: UIFont
        switch self {
        case .georgia:
            base = UIFont(name: "Georgia", size: size) ?? .systemFont(ofSize: size)
        case .palatino:
            base = UIFont(name: "Palatino", size: size) ?? .systemFont(ofSize: size)
        case .newYork:
            let sys = UIFont.systemFont(ofSize: size, weight: isBold ? .semibold : .regular)
            if let desc = sys.fontDescriptor.withDesign(.serif) {
                base = UIFont(descriptor: desc, size: size)
            } else {
                base = sys
            }
        case .system:
            base = .systemFont(ofSize: size, weight: isBold ? .semibold : .regular)
        }

        var traits: UIFontDescriptor.SymbolicTraits = []
        if isBold { traits.insert(.traitBold) }
        if isItalic { traits.insert(.traitItalic) }
        if !traits.isEmpty, let styled = base.fontDescriptor.withSymbolicTraits(traits) {
            return UIFont(descriptor: styled, size: size)
        }
        return base
    }
}

@MainActor
@Observable
final class AppState {
    // MARK: - Library & Reader
    var books: [StoredBook] = []
    var isLoadingLibrary: Bool = true
    var activeBookID: UUID?
    var activeParsedBook: ParsedBook?
    var activeChapterIndex: Int = 0

    // MARK: - Reader Appearance
    var readerTheme: ReaderTheme = .paper {
        didSet { UserDefaults.standard.set(readerTheme.rawValue, forKey: "readerTheme") }
    }
    var readerFont: ReaderFontChoice = .georgia {
        didSet { UserDefaults.standard.set(readerFont.rawValue, forKey: "readerFont") }
    }
    var fontSize: Double = 18 {
        didSet { UserDefaults.standard.set(fontSize, forKey: "readerFontSize") }
    }
    var lineSpacing: Double = 7 {
        didSet { UserDefaults.standard.set(lineSpacing, forKey: "readerLineSpacing") }
    }
    var readingMode: ReadingMode = .paginated {
        didSet { UserDefaults.standard.set(readingMode.rawValue, forKey: "readerReadingMode") }
    }
    var pendingLandAtChapterEnd: Bool = false

    // MARK: - Music & Spotify
    var spotifyClientID: String = "" {
        didSet { UserDefaults.standard.set(spotifyClientID, forKey: "spotifyClientID") }
    }
    var isSpotifyConnected: Bool = false
    var useDemoMusicMode: Bool = true {
        didSet { UserDefaults.standard.set(useDemoMusicMode, forKey: "useDemoMusicMode") }
    }
    var defaultVibeMode: MusicVibeMode = .dynamic {
        didSet { UserDefaults.standard.set(defaultVibeMode.rawValue, forKey: "defaultMusicVibeMode") }
    }
    var defaultInstrumentalOnly: Bool = true {
        didSet { UserDefaults.standard.set(defaultInstrumentalOnly, forKey: "defaultInstrumentalOnly") }
    }
    var playbackState = MusicPlaybackState()
    var isAnalyzingChapter = false
    var statusBanner: String?
    var wakeSpotifyURI: String?

    // MARK: - Playlist Export
    var isExportingPlaylist = false
    var exportProgressText: String = ""

    // MARK: - Services
    let libraryStore = LibraryStore()
    let moodAnalyzer: ChapterMoodAnalyzing = HybridOnDeviceMoodAnalyzer()
    private let authSessionManager = SpotifyAuthSessionManager()
    let spotifyAuthManager: SpotifyAuthManager
    private let spotifyClient: SpotifyWebAPIClient
    private let builtInProvider = BuiltInAudioProvider()
    private let prefetcher = SoundtrackPrefetcher()
    private var chapterSwitchTask: Task<Void, Never>?
    private var prefetchScheduleTask: Task<Void, Never>?
    private var foregroundSyncTask: Task<Void, Never>?
    private var didRecentlyWakeSpotify = false

    init() {
        let savedClientID = UserDefaults.standard.string(forKey: "spotifyClientID") ?? ""
        self.spotifyClientID = savedClientID
        let auth = SpotifyAuthManager(configuration: SpotifyConfiguration(clientID: savedClientID))
        self.spotifyAuthManager = auth
        self.spotifyClient = SpotifyWebAPIClient(authManager: auth)

        if let themeRaw = UserDefaults.standard.string(forKey: "readerTheme"),
           let theme = ReaderTheme(rawValue: themeRaw) {
            self.readerTheme = theme
        }
        if let fontRaw = UserDefaults.standard.string(forKey: "readerFont"),
           let font = ReaderFontChoice(rawValue: fontRaw) {
            self.readerFont = font
        }
        let savedSize = UserDefaults.standard.double(forKey: "readerFontSize")
        if savedSize >= 12 { self.fontSize = savedSize }
        let savedSpacing = UserDefaults.standard.double(forKey: "readerLineSpacing")
        if savedSpacing >= 2 { self.lineSpacing = savedSpacing }
        if let modeRaw = UserDefaults.standard.string(forKey: "readerReadingMode"),
           let mode = ReadingMode(rawValue: modeRaw) {
            self.readingMode = mode
        }
        if UserDefaults.standard.object(forKey: "useDemoMusicMode") != nil {
            self.useDemoMusicMode = UserDefaults.standard.bool(forKey: "useDemoMusicMode")
        }
        if let vibeRaw = UserDefaults.standard.string(forKey: "defaultMusicVibeMode"),
           let vibe = MusicVibeMode(rawValue: vibeRaw) {
            self.defaultVibeMode = vibe
        }
        if UserDefaults.standard.object(forKey: "defaultInstrumentalOnly") != nil {
            self.defaultInstrumentalOnly = UserDefaults.standard.bool(forKey: "defaultInstrumentalOnly")
        }

        Task {
            await bootstrap()
        }
    }

    var isUsingSpotify: Bool {
        isSpotifyConnected && !useDemoMusicMode
    }

    var activeProvider: MusicProvider {
        isUsingSpotify ? spotifyClient : builtInProvider
    }

    var activeBook: StoredBook? {
        guard let activeBookID else { return nil }
        return books.first { $0.id == activeBookID }
    }

    var activeChapter: Chapter? {
        guard let chapters = activeParsedBook?.chapters,
              chapters.indices.contains(activeChapterIndex) else {
            return nil
        }
        return chapters[activeChapterIndex]
    }

    var activeChapterSoundtrack: ChapterSoundtrack? {
        guard let chapter = activeChapter,
              let soundtrack = activeBook?.cachedSoundtracks[chapter.id],
              soundtrack.matchesProvider(activeProvider.id) else {
            return nil
        }
        return soundtrack
    }

    func bootstrap() async {
        let loadedBooks = await libraryStore.loadBooks()
        let spotifyConnected = await spotifyAuthManager.isAuthenticated()
        let hasExplicitMusicSourcePreference = UserDefaults.standard.object(forKey: "useDemoMusicMode") != nil
        withAnimation(.easeInOut(duration: 0.25)) {
            books = loadedBooks
            isSpotifyConnected = spotifyConnected
            if spotifyConnected && !hasExplicitMusicSourcePreference {
                useDemoMusicMode = false
            }
            isLoadingLibrary = false
        }
        if isUsingSpotify {
            await syncPlaybackState()
        }
    }

    func setUseDemoMusicMode(_ useBuiltIn: Bool) {
        guard useDemoMusicMode != useBuiltIn else { return }
        let previousProvider = activeProvider
        let wasPlaying = playbackState.isPlaying

        chapterSwitchTask?.cancel()
        chapterSwitchTask = nil
        foregroundSyncTask?.cancel()
        foregroundSyncTask = nil
        cancelPrefetch()

        useDemoMusicMode = useBuiltIn
        wakeSpotifyURI = nil
        didRecentlyWakeSpotify = false
        statusBanner = nil
        playbackState = MusicPlaybackState()

        if wasPlaying {
            Task {
                try? await previousProvider.pause()
            }
        }

        if isUsingSpotify {
            Task {
                await syncPlaybackState()
            }
        }

        if let book = activeBook {
            scheduleChapterSoundtrack(autoPlay: book.musicPreference.autoSwitchOnChapterChange)
        }
    }

    // MARK: - Library Actions

    func importEPUB(url: URL) async {
        do {
            var (stored, parsed) = try await libraryStore.importEPUB(from: url)
            stored.musicPreference.vibeMode = defaultVibeMode
            stored.musicPreference.instrumentalOnly = defaultInstrumentalOnly
            books.insert(stored, at: 0)
            await libraryStore.saveBooks(books)
            openBook(stored, preloaded: parsed)
        } catch {
            statusBanner = "Could not import EPUB: \(error.localizedDescription)"
        }
    }

    func loadSampleBook() async {
        do {
            var (stored, parsed) = try await libraryStore.importSampleBook()
            stored.musicPreference.vibeMode = defaultVibeMode
            stored.musicPreference.instrumentalOnly = defaultInstrumentalOnly
            books.insert(stored, at: 0)
            await libraryStore.saveBooks(books)
            openBook(stored, preloaded: parsed)
        } catch {
            statusBanner = "Could not load sample book: \(error.localizedDescription)"
        }
    }

    func deleteBook(_ book: StoredBook) async {
        cancelPrefetch()
        books.removeAll { $0.id == book.id }
        await libraryStore.deleteBook(book)
        await libraryStore.saveBooks(books)
        if activeBookID == book.id {
            activeBookID = nil
            activeParsedBook = nil
        }
    }

    func openBook(_ book: StoredBook, preloaded: ParsedBook? = nil) {
        if !isUsingSpotify {
            wakeSpotifyURI = nil
            didRecentlyWakeSpotify = false
        }
        if activeBookID != book.id {
            cancelPrefetch()
        }
        activeBookID = book.id
        activeChapterIndex = book.lastChapterIndex
        if let preloaded {
            activeParsedBook = preloaded
            scheduleChapterSoundtrack(autoPlay: book.musicPreference.autoSwitchOnChapterChange)
        } else {
            Task {
                do {
                    let parsed = try await libraryStore.loadParsedBook(for: book)
                    activeParsedBook = parsed
                    scheduleChapterSoundtrack(autoPlay: book.musicPreference.autoSwitchOnChapterChange)
                } catch {
                    statusBanner = "Failed to open book: \(error.localizedDescription)"
                }
            }
        }
    }

    func selectChapter(index: Int, landAtEnd: Bool = false) {
        guard let parsed = activeParsedBook, parsed.chapters.indices.contains(index) else { return }
        pendingLandAtChapterEnd = landAtEnd
        activeChapterIndex = index
        updateActiveBook {
            $0.lastChapterIndex = index
            $0.lastChapterProgress = landAtEnd ? 1.0 : 0.0
        }
        let autoPlay = activeBook?.musicPreference.autoSwitchOnChapterChange ?? true
        scheduleChapterSoundtrack(autoPlay: autoPlay)
    }

    func updateChapterProgress(_ progress: Double) {
        let clamped = min(max(progress, 0.0), 1.0)
        updateActiveBook { $0.lastChapterProgress = clamped }
    }

    // MARK: - Soundtrack & Playback

    func scheduleChapterSoundtrack(autoPlay: Bool) {
        chapterSwitchTask?.cancel()
        prefetchScheduleTask?.cancel()
        let isCached = !(activeChapterSoundtrack?.tracks.isEmpty ?? true)
        let delayMs: Int = isCached ? 220 : 900
        chapterSwitchTask = Task {
            try? await Task.sleep(for: .milliseconds(delayMs))
            guard !Task.isCancelled else { return }
            await prepareAndOptionallyPlayCurrentChapter(autoPlay: autoPlay)
        }
    }

    func prepareAndOptionallyPlayCurrentChapter(autoPlay: Bool, forceRefresh: Bool = false, customQuery: String? = nil) async {
        guard let book = activeBook, let parsed = activeParsedBook, let chapter = activeChapter else { return }
        let provider = activeProvider

        let normalizedCustomQuery = customQuery?.trimmingCharacters(in: .whitespacesAndNewlines)
        let isDefaultRequest = !forceRefresh && (normalizedCustomQuery?.isEmpty ?? true)

        if isDefaultRequest,
           let cached = book.cachedSoundtracks[chapter.id],
           cached.matchesProvider(provider.id) {
            if autoPlay {
                await playSoundtrack(cached, loop: book.musicPreference.loopChapterMusic)
            }
            scheduleNextChapterPrefetch()
            return
        }

        isAnalyzingChapter = true
        defer { isAnalyzingChapter = false }

        if isDefaultRequest {
            let key = prefetchKey(for: book, chapter: chapter)
            if let prefetched = await prefetcher.awaitInFlight(for: key),
               !Task.isCancelled,
               activeProvider.id == provider.id,
               prefetched.matchesProvider(provider.id) {
                updateActiveBook { $0.cachedSoundtracks[chapter.id] = prefetched }
                if autoPlay {
                    await playSoundtrack(prefetched, loop: book.musicPreference.loopChapterMusic)
                }
                scheduleNextChapterPrefetch()
                return
            }
        }

        let tone: BookToneProfile
        if let existingTone = book.bookTone {
            tone = existingTone
        } else {
            tone = await moodAnalyzer.analyzeBookTone(metadata: parsed.metadata, sampleChapters: parsed.chapters)
            updateActiveBook { $0.bookTone = tone }
        }

        let usedIDs = Set(
            book.cachedSoundtracks.values
                .filter { $0.matchesProvider(provider.id) }
                .compactMap { $0.selectedTrack?.id }
        )
        let coordinator = SoundtrackCoordinator(analyzer: moodAnalyzer, provider: provider)

        do {
            let soundtrack = try await coordinator.prepareSoundtrack(
                for: chapter,
                bookTone: tone,
                preference: book.musicPreference,
                usedTrackIDs: usedIDs,
                customQuery: customQuery
            )
            guard !Task.isCancelled, activeProvider.id == provider.id else { return }
            updateActiveBook { $0.cachedSoundtracks[chapter.id] = soundtrack }
            if autoPlay {
                await playSoundtrack(soundtrack, loop: book.musicPreference.loopChapterMusic)
            }
            if normalizedCustomQuery?.isEmpty ?? true {
                scheduleNextChapterPrefetch()
            }
        } catch {
            guard !Task.isCancelled, activeProvider.id == provider.id else { return }
            handleMusicError(error)
        }
    }

    func playCurrentChapter() async {
        await prepareAndOptionallyPlayCurrentChapter(autoPlay: true)
    }

    func togglePlayPause() async {
        let provider = activeProvider
        if isUsingSpotify,
           let live = try? await provider.fetchPlaybackState() {
            guard activeProvider.id == provider.id else { return }
            playbackState = live
            if live.isPlaying || live.activeDeviceName != nil {
                wakeSpotifyURI = nil
            }
        }

        do {
            if playbackState.isPlaying {
                try await provider.pause()
                guard activeProvider.id == provider.id else { return }
                playbackState.isPlaying = false
            } else if let currentTrack = playbackState.currentTrack,
                      currentTrack.providerID == provider.id {
                try await provider.resume()
                guard activeProvider.id == provider.id else { return }
                playbackState.isPlaying = true
            } else {
                await playCurrentChapter()
            }
        } catch {
            guard activeProvider.id == provider.id else { return }
            handleMusicError(error)
        }
    }

    func syncPlaybackState() async {
        guard isUsingSpotify else { return }
        guard let state = try? await activeProvider.fetchPlaybackState() else { return }
        guard isUsingSpotify else { return }
        playbackState = state
        if state.isPlaying || state.activeDeviceName != nil {
            wakeSpotifyURI = nil
        }
    }

    func syncPlaybackStateOnForeground() async {
        foregroundSyncTask?.cancel()
        foregroundSyncTask = Task {
            await syncPlaybackState()
            if didRecentlyWakeSpotify && !playbackState.isPlaying {
                try? await Task.sleep(for: .milliseconds(1200))
                guard !Task.isCancelled else { return }
                await syncPlaybackState()
            }
            didRecentlyWakeSpotify = false
        }
        await foregroundSyncTask?.value
    }

    func selectTrack(at index: Int) async {
        guard let chapter = activeChapter,
              var soundtrack = activeChapterSoundtrack,
              soundtrack.tracks.indices.contains(index) else { return }

        soundtrack.selectedTrackIndex = index
        soundtrack.isUserPinned = true
        updateActiveBook { $0.cachedSoundtracks[chapter.id] = soundtrack }
        await playSoundtrack(soundtrack, loop: activeBook?.musicPreference.loopChapterMusic ?? true)
    }

    func playNextCandidateTrack() async {
        guard let soundtrack = activeChapterSoundtrack, !soundtrack.tracks.isEmpty else { return }
        let nextIndex = (soundtrack.selectedTrackIndex + 1) % soundtrack.tracks.count
        await selectTrack(at: nextIndex)
    }

    func setDefaultVibeMode(_ mode: MusicVibeMode) {
        cancelPrefetch()
        defaultVibeMode = mode
        for index in books.indices {
            books[index].musicPreference.vibeMode = mode
            books[index].cachedSoundtracks = books[index].cachedSoundtracks.filter { $0.value.isUserPinned }
        }
        let snapshot = books
        Task {
            await libraryStore.saveBooks(snapshot)
            if activeBook != nil {
                let autoPlay = activeBook?.musicPreference.autoSwitchOnChapterChange ?? true
                await prepareAndOptionallyPlayCurrentChapter(autoPlay: autoPlay, forceRefresh: true)
            }
        }
    }

    func setDefaultInstrumentalOnly(_ instrumental: Bool) {
        cancelPrefetch()
        defaultInstrumentalOnly = instrumental
        for index in books.indices {
            books[index].musicPreference.instrumentalOnly = instrumental
            books[index].cachedSoundtracks = books[index].cachedSoundtracks.filter { $0.value.isUserPinned }
        }
        let snapshot = books
        Task {
            await libraryStore.saveBooks(snapshot)
            if activeBook != nil {
                let autoPlay = activeBook?.musicPreference.autoSwitchOnChapterChange ?? true
                await prepareAndOptionallyPlayCurrentChapter(autoPlay: autoPlay, forceRefresh: true)
            }
        }
    }

    func updateBookPreference(_ transform: (inout BookMusicPreference) -> Void) {
        let oldVibe = activeBook?.musicPreference.vibeMode
        let oldInstrumental = activeBook?.musicPreference.instrumentalOnly
        updateActiveBook { stored in
            transform(&stored.musicPreference)
            if stored.musicPreference.vibeMode != oldVibe || stored.musicPreference.instrumentalOnly != oldInstrumental {
                stored.cachedSoundtracks = stored.cachedSoundtracks.filter { $0.value.isUserPinned }
            }
        }
        let newVibe = activeBook?.musicPreference.vibeMode
        let newInstrumental = activeBook?.musicPreference.instrumentalOnly
        if newVibe != oldVibe || newInstrumental != oldInstrumental {
            cancelPrefetch()
            let autoPlay = activeBook?.musicPreference.autoSwitchOnChapterChange ?? true
            Task {
                await prepareAndOptionallyPlayCurrentChapter(autoPlay: autoPlay, forceRefresh: true)
            }
        }
    }

    func exportBookPlaylist(isPublic: Bool = false) async -> CreatedPlaylist? {
        guard let book = activeBook, let parsed = activeParsedBook else { return nil }
        isExportingPlaylist = true
        exportProgressText = "Preparing chapters..."
        defer {
            isExportingPlaylist = false
            exportProgressText = ""
        }

        let tone: BookToneProfile
        if let existing = book.bookTone {
            tone = existing
        } else {
            tone = await moodAnalyzer.analyzeBookTone(metadata: parsed.metadata, sampleChapters: parsed.chapters)
            updateActiveBook { $0.bookTone = tone }
        }

        let coordinator = SoundtrackCoordinator(analyzer: moodAnalyzer, provider: activeProvider)
        do {
            let result = try await coordinator.buildBookPlaylist(
                book: parsed,
                bookTone: tone,
                preference: book.musicPreference,
                existingSoundtracks: book.cachedSoundtracks
            ) { current, total in
                Task { @MainActor in
                    self.exportProgressText = "Analyzing chapter \(current) of \(total)..."
                }
            }

            updateActiveBook { stored in
                for item in result.soundtracks {
                    stored.cachedSoundtracks[item.chapterID] = item
                }
            }

            let playlist = try await activeProvider.createPlaylist(
                name: "\(parsed.metadata.title) — Soundtrack",
                description: "Generated by NovelScore for \(parsed.metadata.title) by \(parsed.metadata.author).",
                trackURIs: result.trackURIs,
                isPublic: isPublic
            )
            updateActiveBook { $0.exportedPlaylist = playlist }
            return playlist
        } catch {
            handleMusicError(error)
            return nil
        }
    }

    // MARK: - Spotify Auth

    func connectSpotify() async {
        let previousProvider = activeProvider
        let wasPlaying = playbackState.isPlaying

        chapterSwitchTask?.cancel()
        chapterSwitchTask = nil
        foregroundSyncTask?.cancel()
        foregroundSyncTask = nil
        cancelPrefetch()

        await spotifyAuthManager.updateClientID(spotifyClientID)
        do {
            _ = try await authSessionManager.signIn(using: spotifyAuthManager)
            if wasPlaying {
                try? await previousProvider.pause()
            }
            isSpotifyConnected = true
            useDemoMusicMode = false
            wakeSpotifyURI = nil
            didRecentlyWakeSpotify = false
            playbackState = MusicPlaybackState()
            statusBanner = "Connected to Spotify."
            await syncPlaybackState()
        } catch {
            statusBanner = error.localizedDescription
        }
    }

    func disconnectSpotify() {
        chapterSwitchTask?.cancel()
        chapterSwitchTask = nil
        foregroundSyncTask?.cancel()
        foregroundSyncTask = nil
        cancelPrefetch()
        Task {
            try? await spotifyAuthManager.signOut()
        }
        isSpotifyConnected = false
        useDemoMusicMode = true
        wakeSpotifyURI = nil
        didRecentlyWakeSpotify = false
        statusBanner = nil
        playbackState = MusicPlaybackState()
    }

    func wakeSpotify(uri: String) {
        guard isUsingSpotify, let url = activeProvider.wakeUpURL(for: uri) else {
            wakeSpotifyURI = nil
            return
        }
        didRecentlyWakeSpotify = true
        UIApplication.shared.open(url)
        wakeSpotifyURI = nil
    }

    // MARK: - Private Helpers

    private func prefetchKey(for book: StoredBook, chapter: Chapter) -> SoundtrackPrefetcher.RequestKey {
        SoundtrackPrefetcher.RequestKey(
            bookID: book.id,
            chapterID: chapter.id,
            vibeMode: book.musicPreference.vibeMode,
            instrumentalOnly: book.musicPreference.instrumentalOnly,
            providerID: activeProvider.id
        )
    }

    private func cancelPrefetch() {
        prefetchScheduleTask?.cancel()
        prefetchScheduleTask = nil
        Task {
            await prefetcher.cancelAll()
        }
    }

    private func scheduleNextChapterPrefetch() {
        prefetchScheduleTask?.cancel()

        let nextIndex = activeChapterIndex + 1
        guard let book = activeBook,
              let parsed = activeParsedBook,
              parsed.chapters.indices.contains(nextIndex),
              book.bookTone != nil else {
            return
        }

        let nextChapter = parsed.chapters[nextIndex]
        let activeProviderID = activeProvider.id
        let isAlreadyCached = book.cachedSoundtracks[nextChapter.id]?.matchesProvider(activeProviderID) ?? false
        let thermalState = ProcessInfo.processInfo.thermalState
        let isThermalConstrained = (thermalState == .serious || thermalState == .critical)
        guard SoundtrackPrefetcher.shouldPrefetch(
            isLowPowerMode: ProcessInfo.processInfo.isLowPowerModeEnabled,
            isThermalConstrained: isThermalConstrained,
            isAlreadyCached: isAlreadyCached
        ) else {
            return
        }

        let targetBookID = book.id
        prefetchScheduleTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.5))
            guard !Task.isCancelled, let self else { return }

            guard let currentBook = self.activeBook,
                  currentBook.id == targetBookID,
                  let currentParsed = self.activeParsedBook,
                  self.activeChapterIndex + 1 == nextIndex,
                  currentParsed.chapters.indices.contains(nextIndex),
                  let tone = currentBook.bookTone else {
                return
            }

            let targetChapter = currentParsed.chapters[nextIndex]
            let currentProvider = self.activeProvider
            let stillCached = currentBook.cachedSoundtracks[targetChapter.id]?.matchesProvider(currentProvider.id) ?? false
            let currentThermal = ProcessInfo.processInfo.thermalState
            guard SoundtrackPrefetcher.shouldPrefetch(
                isLowPowerMode: ProcessInfo.processInfo.isLowPowerModeEnabled,
                isThermalConstrained: currentThermal == .serious || currentThermal == .critical,
                isAlreadyCached: stillCached
            ) else {
                return
            }

            let key = self.prefetchKey(for: currentBook, chapter: targetChapter)
            let usedIDs = Set(
                currentBook.cachedSoundtracks.values
                    .filter { $0.matchesProvider(currentProvider.id) }
                    .compactMap { $0.selectedTrack?.id }
            )
            let task = await self.prefetcher.startPrefetch(
                key: key,
                chapter: targetChapter,
                bookTone: tone,
                preference: currentBook.musicPreference,
                usedTrackIDs: usedIDs,
                analyzer: self.moodAnalyzer,
                provider: currentProvider
            )

            let result = await task.value
            guard !Task.isCancelled, let soundtrack = result, !soundtrack.tracks.isEmpty else { return }
            await self.prefetcher.clearIfMatching(key)

            guard let bookIdx = self.books.firstIndex(where: { $0.id == targetBookID }) else { return }
            let latestBook = self.books[bookIdx]
            guard latestBook.musicPreference.vibeMode == key.vibeMode,
                  latestBook.musicPreference.instrumentalOnly == key.instrumentalOnly,
                  self.activeProvider.id == key.providerID else {
                return
            }
            if let existing = latestBook.cachedSoundtracks[targetChapter.id],
               existing.matchesProvider(key.providerID),
               (existing.isUserPinned || !existing.tracks.isEmpty) {
                return
            }

            self.books[bookIdx].cachedSoundtracks[targetChapter.id] = soundtrack
            let snapshot = self.books
            Task {
                await self.libraryStore.saveBooks(snapshot)
            }
        }
    }

    private func playSoundtrack(_ soundtrack: ChapterSoundtrack, loop: Bool) async {
        let provider = activeProvider
        guard soundtrack.matchesProvider(provider.id),
              let track = soundtrack.selectedTrack else { return }
        if playbackState.isPlaying && playbackState.currentTrack?.uri == track.uri {
            return
        }
        let uris = [track.uri] + soundtrack.tracks.filter { $0.id != track.id }.map(\.uri)
        do {
            try await provider.play(trackURIs: uris, loopContext: loop)
            guard !Task.isCancelled, activeProvider.id == provider.id else { return }
            wakeSpotifyURI = nil
            playbackState = MusicPlaybackState(
                isPlaying: true,
                currentTrack: track,
                progressMs: 0,
                durationMs: track.durationMs,
                activeDeviceName: provider.displayName
            )
        } catch {
            guard !Task.isCancelled, activeProvider.id == provider.id else { return }
            handleMusicError(error)
        }
    }

    private func handleMusicError(_ error: Error) {
        if let providerError = error as? MusicProviderError {
            if case .noActiveDevice(let uri) = providerError {
                wakeSpotifyURI = isUsingSpotify ? uri : nil
            }
            statusBanner = providerError.localizedDescription
        } else {
            statusBanner = error.localizedDescription
        }
    }

    private func updateActiveBook(_ mutate: (inout StoredBook) -> Void) {
        guard let id = activeBookID, let index = books.firstIndex(where: { $0.id == id }) else { return }
        mutate(&books[index])
        let snapshot = books
        Task {
            await libraryStore.saveBooks(snapshot)
        }
    }
}
