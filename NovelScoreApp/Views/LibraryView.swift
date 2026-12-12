import NovelScoreCore
import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    static let epub = UTType(importedAs: "org.idpf.epub-container")
}

struct LibraryView: View {
    @Environment(AppState.self) private var appState
    @State private var isImporterPresented = false
    @State private var isSettingsPresented = false

    private let columns = [
        GridItem(.adaptive(minimum: 155, maximum: 200), spacing: 18)
    ]

    var body: some View {
        ScrollView {
            if appState.isLoadingLibrary {
                loadingState
            } else if appState.books.isEmpty {
                emptyState
            } else {
                LazyVGrid(columns: columns, spacing: 22) {
                    ForEach(appState.books) { book in
                        BookCard(book: book)
                            .onTapGesture {
                                appState.openBook(book)
                            }
                            .contextMenu {
                                Button(role: .destructive) {
                                    Task { await appState.deleteBook(book) }
                                } label: {
                                    Label("Delete Book", systemImage: "trash")
                                }
                            }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
        }
        .background(NovelScorePalette.surfaceBackground.ignoresSafeArea())
        .navigationTitle("NovelScore")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    isSettingsPresented = true
                } label: {
                    let isSpotify = appState.isSpotifyConnected && !appState.useDemoMusicMode
                    MaterialTonalPill(
                        title: isSpotify ? "Spotify" : "Built-In",
                        dotColor: isSpotify ? NovelScorePalette.brandGreen : NovelScorePalette.brandBlue,
                        backgroundColor: isSpotify ? NovelScorePalette.greenContainer : NovelScorePalette.blueContainer,
                        foregroundColor: isSpotify ? NovelScorePalette.onGreenContainer : NovelScorePalette.onBlueContainer
                    )
                }
            }

            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    Task { await appState.loadSampleBook() }
                } label: {
                    Label("Sample Book", systemImage: "sparkles")
                }

                Button {
                    isImporterPresented = true
                } label: {
                    Label("Import EPUB", systemImage: "plus")
                }
            }
        }
        .fileImporter(
            isPresented: $isImporterPresented,
            allowedContentTypes: [.epub, .data],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                Task { await appState.importEPUB(url: url) }
            }
        }
        .sheet(isPresented: $isSettingsPresented) {
            SettingsView()
        }
        .navigationDestination(item: Bindable(appState).activeBookID) { _ in
            ReaderView()
        }
    }

    private var loadingState: some View {
        VStack(spacing: 14) {
            BookmarkWaveformMark(size: 48)
            ProgressView()
                .controlSize(.regular)
            Text("Loading your library…")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(NovelScorePalette.inkSecondary)
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 28)
        .background(NovelScorePalette.surfaceCard, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(NovelScorePalette.surfaceBorder, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.06), radius: 14, y: 6)
        .frame(maxWidth: .infinity)
        .padding(.top, 120)
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            ZStack {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(NovelScorePalette.surfaceCard)
                    .frame(width: 112, height: 112)
                    .overlay(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .stroke(NovelScorePalette.surfaceBorder, lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.08), radius: 16, y: 6)

                BookmarkWaveformMark(size: 74)
            }

            VStack(spacing: 8) {
                Text("Your Literary Soundtrack")
                    .font(.title2.bold())
                    .foregroundStyle(NovelScorePalette.inkPrimary)

                Text("Import any DRM-free .epub novel. NovelScore analyzes each chapter's mood on-device and plays matching background music from its \(BuiltInCatalog.entries.count)-track built-in library — or Spotify.")
                    .font(.subheadline)
                    .foregroundStyle(NovelScorePalette.inkSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
            }

            HStack(spacing: 8) {
                MaterialTonalPill(
                    title: "On-Device AI",
                    dotColor: NovelScorePalette.brandBlue,
                    backgroundColor: NovelScorePalette.blueContainer,
                    foregroundColor: NovelScorePalette.onBlueContainer
                )
                MaterialTonalPill(
                    title: "\(BuiltInCatalog.entries.count) Built-In Tracks",
                    dotColor: NovelScorePalette.brandAmber,
                    backgroundColor: NovelScorePalette.amberContainer,
                    foregroundColor: NovelScorePalette.onAmberContainer
                )
                MaterialTonalPill(
                    title: "Zero Setup",
                    dotColor: NovelScorePalette.brandGreen,
                    backgroundColor: NovelScorePalette.greenContainer,
                    foregroundColor: NovelScorePalette.onGreenContainer
                )
            }

            HStack(spacing: 12) {
                Button {
                    isImporterPresented = true
                } label: {
                    Label("Import .epub", systemImage: "doc.badge.plus")
                        .frame(minWidth: 132)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .controlSize(.large)

                Button {
                    Task { await appState.loadSampleBook() }
                } label: {
                    Label("Sample Book", systemImage: "sparkles")
                        .frame(minWidth: 132)
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 64)
    }
}

private struct BookCard: View {
    let book: StoredBook

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                if let data = book.metadata.coverImageData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                } else {
                    ZStack(alignment: .leading) {
                        NovelScorePalette.brandBlue
                        NovelScorePalette.brandDeepBlue
                            .frame(width: 18)
                        VStack(spacing: 10) {
                            MaterialWaveformBars(isAnimating: false)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.white.opacity(0.92), in: Capsule())

                            Text(book.metadata.title)
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                                .lineLimit(3)
                                .padding(.horizontal, 14)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.leading, 10)
                    }
                }
            }
            .frame(height: 220)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(NovelScorePalette.surfaceBorder, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.08), radius: 10, y: 4)

            Text(book.metadata.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(NovelScorePalette.inkPrimary)
                .lineLimit(2)

            Text(book.metadata.author)
                .font(.caption)
                .foregroundStyle(NovelScorePalette.inkSecondary)
                .lineLimit(1)

            MaterialTonalPill(
                title: book.musicPreference.vibeMode.displayName,
                systemImage: book.musicPreference.vibeMode.sfSymbol,
                backgroundColor: NovelScorePalette.blueContainer,
                foregroundColor: NovelScorePalette.onBlueContainer
            )
        }
    }
}
