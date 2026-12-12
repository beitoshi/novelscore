import NovelScoreCore
import SwiftUI

struct ReaderView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @State private var showChrome = false
    @State private var showChapters = false
    @State private var showAppearance = false
    @State private var showSoundtrackSheet = false
    @State private var showPlaylistSheet = false

    @State private var pages: [NSAttributedString] = []
    @State private var currentPageIndex: Int = 0
    @State private var lastPaginatedChapterID: String?
    @State private var layoutRevision: Int = 0

    private struct PaginationKey: Equatable {
        let chapterID: String
        let width: Int
        let height: Int
        let font: ReaderFontChoice
        let fontSize: Double
        let lineSpacing: Double
        let theme: ReaderTheme
    }

    var body: some View {
        ZStack {
            appState.readerTheme.backgroundColor
                .ignoresSafeArea()

            VStack(spacing: 0) {
                readingCanvas
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                ReaderFooterBar(
                    progressLabel: footerProgressText,
                    theme: appState.readerTheme,
                    onOpenSoundtrack: { showSoundtrackSheet = true }
                )
                .opacity(showChrome ? 0 : 1)
                .allowsHitTesting(!showChrome)
            }

            if showChrome {
                VStack(spacing: 0) {
                    ReaderTopBar(
                        bookTitle: appState.activeBook?.metadata.title ?? "",
                        chapterTitle: appState.activeChapter?.title ?? "",
                        onBack: { dismiss() },
                        onShowChapters: { showChapters = true },
                        onShowPlaylist: { showPlaylistSheet = true },
                        onShowAppearance: { showAppearance = true }
                    )
                    .transition(.move(edge: .top).combined(with: .opacity))

                    Spacer()

                    expandedBottomOverlay
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .preferredColorScheme(appState.readerTheme.preferredColorScheme)
        .sheet(isPresented: $showChapters) {
            ChapterListSheet()
        }
        .sheet(isPresented: $showAppearance) {
            ReaderAppearanceSheet()
                .presentationDetents([.medium])
        }
        .sheet(isPresented: $showSoundtrackSheet) {
            ChapterSoundtrackSheet()
        }
        .sheet(isPresented: $showPlaylistSheet) {
            BookPlaylistSheet()
        }
    }

    // MARK: - Reading Canvas

    @ViewBuilder
    private var readingCanvas: some View {
        if let chapter = appState.activeChapter {
            if appState.readingMode.isPaginated {
                paginatedReader(chapter: chapter)
            } else {
                scrollReader(chapter: chapter)
            }
        } else {
            ProgressView("Loading book...")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func paginatedReader(chapter: Chapter) -> some View {
        GeometryReader { geo in
            let horizontalPadding: CGFloat = 24
            let verticalPadding: CGFloat = 12
            let pageSize = CGSize(
                width: max(120, geo.size.width - horizontalPadding * 2),
                height: max(120, geo.size.height - verticalPadding * 2)
            )
            let key = PaginationKey(
                chapterID: chapter.id,
                width: Int(pageSize.width.rounded()),
                height: Int(pageSize.height.rounded()),
                font: appState.readerFont,
                fontSize: appState.fontSize,
                lineSpacing: appState.lineSpacing,
                theme: appState.readerTheme
            )

            let chapters = appState.activeParsedBook?.chapters ?? []
            let nextTitle = chapters.indices.contains(appState.activeChapterIndex + 1)
                ? chapters[appState.activeChapterIndex + 1].title
                : nil
            let prevTitle = appState.activeChapterIndex > 0 && chapters.indices.contains(appState.activeChapterIndex - 1)
                ? chapters[appState.activeChapterIndex - 1].title
                : nil

            Group {
                let effectiveChapterID = lastPaginatedChapterID ?? chapter.id
                if appState.readingMode == .fade {
                    BookPageFadeView(
                        chapterID: effectiveChapterID,
                        pages: pages,
                        currentPageIndex: currentPageIndex,
                        theme: appState.readerTheme,
                        fontChoice: appState.readerFont,
                        nextChapterTitle: nextTitle,
                        previousChapterTitle: prevTitle,
                        layoutRevision: layoutRevision,
                        onPageChanged: handlePageChanged,
                        onAdvanceChapter: handleAdvanceChapter,
                        onRetreatChapter: handleRetreatChapter,
                        onToggleChrome: handleToggleChrome,
                        onInteractionStarted: handleInteractionStarted
                    )
                } else {
                    BookPageCurlView(
                        chapterID: effectiveChapterID,
                        pages: pages,
                        currentPageIndex: currentPageIndex,
                        theme: appState.readerTheme,
                        fontChoice: appState.readerFont,
                        nextChapterTitle: nextTitle,
                        previousChapterTitle: prevTitle,
                        layoutRevision: layoutRevision,
                        onPageChanged: handlePageChanged,
                        onAdvanceChapter: handleAdvanceChapter,
                        onRetreatChapter: handleRetreatChapter,
                        onToggleChrome: handleToggleChrome,
                        onInteractionStarted: handleInteractionStarted
                    )
                }
            }
            .task(id: key) {
                repaginate(chapter: chapter, pageSize: pageSize)
            }
        }
    }

    private func handlePageChanged(_ newPage: Int) {
        currentPageIndex = newPage
        handleInteractionStarted()
        if pages.count > 1 {
            appState.updateChapterProgress(Double(newPage) / Double(pages.count - 1))
        } else {
            appState.updateChapterProgress(0)
        }
    }

    private func handleAdvanceChapter() {
        handleInteractionStarted()
        appState.selectChapter(index: appState.activeChapterIndex + 1, landAtEnd: false)
    }

    private func handleRetreatChapter() {
        handleInteractionStarted()
        appState.selectChapter(index: appState.activeChapterIndex - 1, landAtEnd: true)
    }

    private func handleToggleChrome() {
        withAnimation(.easeInOut(duration: 0.2)) {
            showChrome.toggle()
        }
    }

    private func handleInteractionStarted() {
        if showChrome {
            withAnimation(.easeInOut(duration: 0.2)) {
                showChrome = false
            }
        }
    }

    private func repaginate(chapter: Chapter, pageSize: CGSize) {
        let isSwitchingChapters = (lastPaginatedChapterID != nil && lastPaginatedChapterID != chapter.id)
        let newPages = ChapterPaginator.paginate(
            chapter: chapter,
            pageSize: pageSize,
            fontChoice: appState.readerFont,
            fontSize: CGFloat(appState.fontSize),
            lineSpacing: CGFloat(appState.lineSpacing),
            theme: appState.readerTheme
        )

        let targetPageIndex: Int
        if appState.pendingLandAtChapterEnd {
            appState.pendingLandAtChapterEnd = false
            targetPageIndex = max(0, newPages.count - 1)
        } else if isSwitchingChapters {
            targetPageIndex = 0
        } else {
            let progress = appState.activeBook?.lastChapterProgress ?? 0.0
            let target = Int((progress * Double(max(0, newPages.count - 1))).rounded())
            targetPageIndex = min(max(0, target), max(0, newPages.count - 1))
        }

        let pagesChanged = isSwitchingChapters || newPages != pages
        pages = newPages
        currentPageIndex = targetPageIndex
        lastPaginatedChapterID = chapter.id
        if pagesChanged {
            layoutRevision += 1
        }

        if newPages.count > 1 {
            appState.updateChapterProgress(Double(targetPageIndex) / Double(newPages.count - 1))
        } else {
            appState.updateChapterProgress(0)
        }
    }

    private func scrollReader(chapter: Chapter) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: appState.lineSpacing + 10) {
                    Color.clear
                        .frame(height: 1)
                        .id("chapter-top")

                    Text(chapter.title)
                        .font(appState.readerFont.font(size: appState.fontSize + 7, weight: .bold))
                        .foregroundStyle(appState.readerTheme.textColor)
                        .padding(.top, 14)
                        .padding(.bottom, 6)

                    ForEach(ChapterPaginator.filteredBlocks(for: chapter)) { block in
                        ReaderBlockView(
                            block: block,
                            theme: appState.readerTheme,
                            fontChoice: appState.readerFont,
                            fontSize: appState.fontSize,
                            lineSpacing: appState.lineSpacing
                        )
                    }

                    chapterNavigationFooter
                        .padding(.top, 24)
                        .padding(.bottom, 28)
                }
                .padding(.horizontal, 24)
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 18).onChanged { _ in
                    if showChrome {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showChrome = false
                        }
                    }
                }
            )
            .onChange(of: appState.activeChapterIndex) { _, _ in
                withAnimation(.easeOut(duration: 0.2)) {
                    proxy.scrollTo("chapter-top", anchor: .top)
                }
            }
            .onTapGesture {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showChrome.toggle()
                }
            }
        }
    }

    // MARK: - Expanded Chrome Overlays

    private var expandedBottomOverlay: some View {
        VStack(spacing: 8) {
            if appState.isUsingSpotify, let wakeURI = appState.wakeSpotifyURI {
                Button {
                    appState.wakeSpotify(uri: wakeURI)
                } label: {
                    Label("No active Spotify device — Tap to Wake Spotify", systemImage: "arrow.up.forward.app.fill")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Color.green, in: Capsule())
                        .foregroundStyle(.white)
                }
            }

            AmbientSoundtrackBar(
                onOpenSoundtrack: { showSoundtrackSheet = true }
            )
        }
        .padding(.horizontal, 14)
        .padding(.top, 6)
        .padding(.bottom, 10)
    }

    private var footerProgressText: String {
        let chapterNum = appState.activeChapterIndex + 1
        let totalChapters = max(1, appState.activeParsedBook?.chapters.count ?? 1)

        if appState.readingMode.isPaginated {
            let total = max(1, pages.count)
            let current = min(currentPageIndex + 1, total)
            if current == total, appState.activeChapterIndex + 1 < totalChapters {
                return "Ch. \(chapterNum) end · Swipe →"
            }
            return "Ch. \(chapterNum) · Page \(current) of \(total)"
        } else {
            if let title = appState.activeChapter?.title, !title.isEmpty {
                return "Ch. \(chapterNum)/\(totalChapters) · \(title)"
            }
            return "Ch. \(chapterNum) of \(totalChapters)"
        }
    }

    private var chapterNavigationFooter: some View {
        HStack {
            Button {
                appState.selectChapter(index: appState.activeChapterIndex - 1)
            } label: {
                Label("Previous", systemImage: "chevron.left")
            }
            .disabled(appState.activeChapterIndex <= 0)

            Spacer()

            Button {
                appState.selectChapter(index: appState.activeChapterIndex + 1)
            } label: {
                Label("Next Chapter", systemImage: "chevron.right")
            }
            .disabled(appState.activeChapterIndex >= (appState.activeParsedBook?.chapters.count ?? 1) - 1)
        }
        .buttonStyle(.bordered)
    }
}

private struct ReaderTopBar: View {
    let bookTitle: String
    let chapterTitle: String
    let onBack: () -> Void
    let onShowChapters: () -> Void
    let onShowPlaylist: () -> Void
    let onShowAppearance: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            TopBarIconButton(
                systemName: "chevron.left",
                accessibilityLabel: "Back",
                weight: .semibold,
                action: onBack
            )

            VStack(alignment: .leading, spacing: 1) {
                Text(bookTitle)
                    .font(.footnote.weight(.semibold))
                    .lineLimit(1)
                Text(chapterTitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 2) {
                TopBarIconButton(
                    systemName: "list.bullet",
                    accessibilityLabel: "Chapters",
                    action: onShowChapters
                )
                TopBarIconButton(
                    systemName: "music.note.list",
                    accessibilityLabel: "Book Playlist",
                    action: onShowPlaylist
                )
                TopBarIconButton(
                    systemName: "textformat.size",
                    accessibilityLabel: "Appearance",
                    action: onShowAppearance
                )
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial)
        .overlay(alignment: .bottom) {
            Divider().opacity(0.4)
        }
    }
}

private struct TopBarIconButton: View {
    let systemName: String
    let accessibilityLabel: String
    var weight: Font.Weight = .medium
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 17, weight: weight))
                .foregroundStyle(NovelScorePalette.inkPrimary)
                .frame(width: 38, height: 38)
                .background(Color.primary.opacity(0.07), in: Circle())
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(accessibilityLabel)
    }
}

private struct ReaderFooterBar: View {
    @Environment(AppState.self) private var appState
    let progressLabel: String
    let theme: ReaderTheme
    let onOpenSoundtrack: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Text(progressLabel)
                .font(.caption2.monospacedDigit())
                .foregroundStyle(theme.secondaryTextColor)
                .lineLimit(1)

            Spacer(minLength: 8)

            if appState.isUsingSpotify, let wakeURI = appState.wakeSpotifyURI {
                    Button {
                        appState.wakeSpotify(uri: wakeURI)
                    } label: {
                        Label("Wake Spotify", systemImage: "arrow.up.forward.app.fill")
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(NovelScorePalette.brandGreen, in: Capsule())
                            .foregroundStyle(.white)
                    }
            } else {
                HStack(spacing: 2) {
                    Button(action: onOpenSoundtrack) {
                        HStack(spacing: 5) {
                            if appState.isAnalyzingChapter {
                                ProgressView()
                                    .controlSize(.mini)
                            } else if let mood = appState.activeChapterSoundtrack?.mood.primaryMood {
                                Image(systemName: mood.sfSymbol)
                                    .font(.caption2)
                                    .foregroundStyle(appState.playbackState.isPlaying ? NovelScorePalette.brandAmber : NovelScorePalette.brandBlue)
                            } else {
                                Image(systemName: "waveform")
                                    .font(.caption2)
                                    .foregroundStyle(appState.playbackState.isPlaying ? NovelScorePalette.brandAmber : NovelScorePalette.brandBlue)
                            }

                            Text(minimizedTrackLabel)
                                .font(.caption2.weight(.medium))
                                .lineLimit(1)
                                .frame(maxWidth: 110, alignment: .leading)
                        }
                        .padding(.leading, 10)
                        .padding(.trailing, 6)
                        .padding(.vertical, 5)
                    }
                    .buttonStyle(.plain)

                    Divider()
                        .frame(height: 12)
                        .opacity(0.35)

                    Button {
                        Task { await appState.togglePlayPause() }
                    } label: {
                        Image(systemName: appState.playbackState.isPlaying ? "pause.fill" : "play.fill")
                            .font(.caption2.weight(.bold))
                            .frame(width: 28, height: 24)
                    }
                    .buttonStyle(.plain)
                }
                .foregroundStyle(theme.secondaryTextColor)
                .background(theme.textColor.opacity(0.07), in: Capsule())
            }
        }
        .padding(.horizontal, 20)
        .frame(height: 40)
    }

    private var minimizedTrackLabel: String {
        if appState.isAnalyzingChapter {
            return "Scoring..."
        }
        if let track = appState.playbackState.currentTrack ?? appState.activeChapterSoundtrack?.selectedTrack {
            return track.title
        }
        return "Soundtrack"
    }
}

private struct ReaderBlockView: View {
    let block: ReaderBlock
    let theme: ReaderTheme
    let fontChoice: ReaderFontChoice
    let fontSize: Double
    let lineSpacing: Double

    var body: some View {
        switch block.kind {
        case .heading(let level, let text):
            Text(text)
                .font(fontChoice.font(size: fontSize + CGFloat(max(1, 5 - level)), weight: .bold))
                .foregroundStyle(theme.textColor)
                .padding(.top, 8)

        case .paragraph(let runs):
            Text(attributedString(from: runs))
                .foregroundStyle(theme.textColor)
                .lineSpacing(lineSpacing)

        case .quote(let runs):
            Text(attributedString(from: runs))
                .foregroundStyle(theme.secondaryTextColor)
                .lineSpacing(lineSpacing)
                .padding(.leading, 14)
                .overlay(alignment: .leading) {
                    Rectangle()
                        .fill(theme.secondaryTextColor.opacity(0.4))
                        .frame(width: 3)
                }

        case .sceneBreak:
            Text("•  •  •")
                .font(.subheadline)
                .foregroundStyle(theme.secondaryTextColor)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.vertical, 8)
        }
    }

    private func attributedString(from runs: [StyledRun]) -> AttributedString {
        var result = AttributedString()
        for run in runs {
            var part = AttributedString(run.text)
            let base = fontChoice.font(size: fontSize, weight: run.isBold ? .semibold : .regular)
            part.font = run.isItalic ? base.italic() : base
            result.append(part)
        }
        return result
    }
}

private struct AmbientSoundtrackBar: View {
    @Environment(AppState.self) private var appState
    let onOpenSoundtrack: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onOpenSoundtrack) {
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(NovelScorePalette.blueContainer)
                            .frame(width: 38, height: 38)

                        if appState.isAnalyzingChapter {
                            ProgressView()
                                .controlSize(.small)
                        } else if appState.playbackState.isPlaying {
                            MaterialWaveformBars(isAnimating: true, barCount: 4)
                        } else if let mood = appState.activeChapterSoundtrack?.mood.primaryMood {
                            Image(systemName: mood.sfSymbol)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(NovelScorePalette.onBlueContainer)
                        } else {
                            Image(systemName: "waveform")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(NovelScorePalette.onBlueContainer)
                        }
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        if let track = appState.playbackState.currentTrack ?? appState.activeChapterSoundtrack?.selectedTrack {
                            Text(track.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(NovelScorePalette.inkPrimary)
                                .lineLimit(1)
                            if let attribution = track.attribution {
                                Text("\(attribution.composer) (\(attribution.sourceName)) • \(attribution.licenseName)")
                                    .font(.caption)
                                    .foregroundStyle(NovelScorePalette.inkSecondary)
                                    .lineLimit(1)
                            } else {
                                Text(track.artist)
                                    .font(.caption)
                                    .foregroundStyle(NovelScorePalette.inkSecondary)
                                    .lineLimit(1)
                            }
                        } else {
                            Text(appState.isAnalyzingChapter ? "Analyzing chapter mood..." : "Tap to choose soundtrack")
                                .font(.subheadline)
                                .foregroundStyle(NovelScorePalette.inkSecondary)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            Button {
                Task { await appState.togglePlayPause() }
            } label: {
                Image(systemName: appState.playbackState.isPlaying ? "pause.fill" : "play.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(NovelScorePalette.brandBlue, in: Circle())
            }
            .buttonStyle(.plain)

            Button {
                Task { await appState.playNextCandidateTrack() }
            } label: {
                Image(systemName: "forward.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(NovelScorePalette.inkPrimary)
                    .frame(width: 34, height: 34)
                    .background(NovelScorePalette.surfaceSubtle, in: Circle())
            }
            .buttonStyle(.plain)
            .disabled((appState.activeChapterSoundtrack?.tracks.count ?? 0) < 2)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(NovelScorePalette.surfaceCard, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(NovelScorePalette.surfaceBorder, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.10), radius: 14, y: 5)
    }
}

private struct ChapterListSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                List {
                    if let chapters = appState.activeParsedBook?.chapters {
                        ForEach(Array(chapters.enumerated()), id: \.element.id) { index, chapter in
                            let isCurrent = (index == appState.activeChapterIndex)
                            Button {
                                appState.selectChapter(index: index)
                                dismiss()
                            } label: {
                                HStack(spacing: 10) {
                                    if isCurrent {
                                        Image(systemName: "bookmark.fill")
                                            .font(.caption)
                                            .foregroundStyle(Color.accentColor)
                                    }

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(chapter.title)
                                            .font(.subheadline.weight(isCurrent ? .bold : .regular))
                                            .foregroundStyle(isCurrent ? Color.accentColor : .primary)
                                        HStack(spacing: 6) {
                                            Text("\(chapter.wordCount) words")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                            if isCurrent {
                                                Text("• Reading")
                                                    .font(.caption.weight(.semibold))
                                                    .foregroundStyle(Color.accentColor)
                                            }
                                        }
                                    }

                                    Spacer()

                                    if let mood = appState.activeBook?.cachedSoundtracks[chapter.id]?.mood.primaryMood {
                                        MaterialTonalPill(
                                            title: mood.displayName,
                                            systemImage: mood.sfSymbol,
                                            backgroundColor: NovelScorePalette.blueContainer,
                                            foregroundColor: NovelScorePalette.onBlueContainer
                                        )
                                    }
                                }
                            }
                            .tint(.primary)
                            .id(index)
                            .listRowBackground(isCurrent ? NovelScorePalette.blueContainer.opacity(0.6) : nil)
                        }
                    }
                }
                .scrollContentBackground(.hidden)
                .background(NovelScorePalette.surfaceBackground)
                .onAppear {
                    let target = appState.activeChapterIndex
                    DispatchQueue.main.async {
                        proxy.scrollTo(target, anchor: .center)
                    }
                }
            }
            .navigationTitle("Chapters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

private struct ReaderAppearanceSheet: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var state = appState

        NavigationStack {
            Form {
                Section("Reading Style") {
                    Picker("Reading Style", selection: $state.readingMode) {
                        ForEach(ReadingMode.allCases) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Theme") {
                    Picker("Theme", selection: $state.readerTheme) {
                        ForEach(ReaderTheme.allCases) { theme in
                            Text(theme.displayName).tag(theme)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Typography") {
                    Picker("Font", selection: $state.readerFont) {
                        ForEach(ReaderFontChoice.allCases) { font in
                            Text(font.displayName).tag(font)
                        }
                    }

                    VStack(alignment: .leading) {
                        Text("Font Size: \(Int(appState.fontSize)) pt")
                        Slider(value: $state.fontSize, in: 14...28, step: 1)
                    }

                    VStack(alignment: .leading) {
                        Text("Line Spacing: \(Int(appState.lineSpacing))")
                        Slider(value: $state.lineSpacing, in: 3...14, step: 1)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(NovelScorePalette.surfaceBackground)
            .navigationTitle("Appearance")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
