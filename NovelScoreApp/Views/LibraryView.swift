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
        .navigationTitle("NovelScore")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    isSettingsPresented = true
                } label: {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(appState.isSpotifyConnected && !appState.useDemoMusicMode ? Color.green : Color.orange)
                            .frame(width: 8, height: 8)
                        Text(appState.isSpotifyConnected && !appState.useDemoMusicMode ? "Spotify" : "Demo Audio")
                            .font(.caption.weight(.medium))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.ultraThinMaterial, in: Capsule())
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
            ProgressView()
                .controlSize(.large)
            Text("Loading your library…")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 24)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .frame(maxWidth: .infinity)
        .padding(.top, 140)
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "books.vertical.fill")
                .font(.system(size: 56))
                .foregroundStyle(.tint)

            Text("Your Literary Soundtrack")
                .font(.title2.bold())

            Text("Import any DRM-free .epub novel. NovelScore analyzes each chapter's mood on-device and plays matching background music via Spotify.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)

            HStack(spacing: 12) {
                Button {
                    isImporterPresented = true
                } label: {
                    Label("Import .epub", systemImage: "doc.badge.plus")
                        .frame(minWidth: 130)
                }
                .buttonStyle(.borderedProminent)

                Button {
                    Task { await appState.loadSampleBook() }
                } label: {
                    Label("Try Sample Book", systemImage: "sparkles")
                        .frame(minWidth: 130)
                }
                .buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 80)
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
                    LinearGradient(
                        colors: [Color.accentColor.opacity(0.85), Color.indigo.opacity(0.75)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .overlay(
                        VStack(spacing: 8) {
                            Image(systemName: "book.closed.fill")
                                .font(.title)
                                .foregroundStyle(.white.opacity(0.85))
                            Text(book.metadata.title)
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                                .lineLimit(3)
                                .padding(.horizontal, 10)
                        }
                    )
                }
            }
            .frame(height: 220)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .shadow(color: .black.opacity(0.14), radius: 8, y: 4)

            Text(book.metadata.title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(2)

            Text(book.metadata.author)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}
