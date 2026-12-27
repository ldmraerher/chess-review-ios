import SwiftUI

@main
struct ChessReviewApp: App {
    @StateObject private var store = AppStore()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        NotificationManager.shared.setup()
    }

    var body: some Scene {
        WindowGroup {
            TabView {
                HomeView()
                    .tabItem {
                        Label(store.l10n.gamesTab, systemImage: "checkerboard.rectangle")
                    }

                SettingsView()
                    .tabItem {
                        Label(store.l10n.settingsTab, systemImage: "gearshape.fill")
                    }
            }
            .tint(Color(red: 0.51, green: 0.71, blue: 0.30))
            .environmentObject(store)
            .fullScreenCover(item: $store.activeGame) { game in
                GameReviewView(initialRecord: game)
                    .environmentObject(store)
            }
            .onOpenURL { url in
                Task {
                    await store.handleIncomingURL(url)
                }
            }
            .onChange(of: scenePhase) { phase in
                if phase == .active {
                    store.checkClipboardForPGN()
                    NotificationManager.shared.refreshAuthorizationStatus()
                } else if phase == .background {
                    NotificationManager.shared.scheduleBackgroundRefresh()
                }
            }
        }
    }
}
