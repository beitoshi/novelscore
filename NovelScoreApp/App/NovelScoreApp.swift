import SwiftUI

@main
struct NovelScoreApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                LibraryView()
            }
            .environment(appState)
            .onOpenURL { url in
                if url.pathExtension.lowercased() == "epub" {
                    Task { await appState.importEPUB(url: url) }
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    Task { await appState.syncPlaybackStateOnForeground() }
                }
            }
        }
    }
}
