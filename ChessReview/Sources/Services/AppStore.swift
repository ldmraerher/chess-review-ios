import Foundation
import UIKit

@MainActor
final class AppStore: ObservableObject {
    @Published var username: String {
        didSet { UserDefaults.standard.set(username, forKey: "chessComUsername") }
    }
    @Published var analysisDepth: Int {
        didSet { UserDefaults.standard.set(analysisDepth, forKey: "analysisDepth") }
    }
    @Published var engineThreads: Int {
        didSet {
            UserDefaults.standard.set(engineThreads, forKey: "engineThreads")
            reviewEngine.configure(threads: engineThreads)
        }
    }
    @Published var boardTheme: BoardTheme {
        didSet { UserDefaults.standard.set(boardTheme.rawValue, forKey: "boardTheme") }
    }
    @Published var notificationsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(notificationsEnabled, forKey: "notificationsEnabled")
            if notificationsEnabled { NotificationManager.shared.scheduleBackgroundRefresh() }
        }
    }
    @Published var clipboardAutoDetect: Bool {
        didSet { UserDefaults.standard.set(clipboardAutoDetect, forKey: "clipboardAutoDetect") }
    }
    @Published var appLanguage: AppLanguage {
        didSet { UserDefaults.standard.set(appLanguage.rawValue, forKey: "appLanguage") }
    }
    @Published var playbackSpeed: PlaybackSpeed {
        didSet { UserDefaults.standard.set(playbackSpeed.rawValue, forKey: "playbackSpeed") }
    }

    var l10n: L10n { L10n(appLanguage) }

    @Published var games: [ChessGameRecord] = []
    @Published var isLoadingGames = false
    @Published var errorMessage: String?
    @Published var activeGame: ChessGameRecord?
    @Published var clipboardDetectedPGN: String?

    let reviewEngine = ReviewEngine()

    private var lastIgnoredPasteChangeCount: Int = -1

    private var cacheURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("chessreview_games_v1.json")
    }

    init() {
        self.username = UserDefaults.standard.string(forKey: "chessComUsername") ?? ""
        let d = UserDefaults.standard.integer(forKey: "analysisDepth")
        self.analysisDepth = (d >= 10 && d <= 20) ? d : 14
        let t = UserDefaults.standard.integer(forKey: "engineThreads")
        self.engineThreads = (t >= 1 && t <= 4) ? t : 2
        if let rawTheme = UserDefaults.standard.string(forKey: "boardTheme"),
           let theme = BoardTheme(rawValue: rawTheme) {
            self.boardTheme = theme
        } else {
            self.boardTheme = .classicGreen
        }
        if UserDefaults.standard.object(forKey: "notificationsEnabled") != nil {
            self.notificationsEnabled = UserDefaults.standard.bool(forKey: "notificationsEnabled")
        } else {
            self.notificationsEnabled = true
        }
        if UserDefaults.standard.object(forKey: "clipboardAutoDetect") != nil {
            self.clipboardAutoDetect = UserDefaults.standard.bool(forKey: "clipboardAutoDetect")
        } else {
            self.clipboardAutoDetect = true
        }
        if let rawLang = UserDefaults.standard.string(forKey: "appLanguage"),
           let lang = AppLanguage(rawValue: rawLang) {
            self.appLanguage = lang
        } else {
            self.appLanguage = .auto
        }
        if let rawSpeed = UserDefaults.standard.string(forKey: "playbackSpeed"),
           let speed = PlaybackSpeed(rawValue: rawSpeed) {
            self.playbackSpeed = speed
        } else {
            self.playbackSpeed = .normal
        }

        loadCache()

        NotificationManager.shared.onOpenGameURL = { [weak self] target in
            Task { @MainActor in
                await self?.handleNotificationTarget(target)
            }
        }
    }

    func fetchGames(openLatestImmediately: Bool = false) async {
        let clean = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else {
            errorMessage = "Önce Ayarlar veya üst alandan Chess.com kullanıcı adını gir."
            return
        }
        isLoadingGames = true
        errorMessage = nil
        do {
            let fetched = try await ChessComAPI.shared.fetchRecentGames(username: clean, limit: 30)
            let existingReviews = Dictionary(uniqueKeysWithValues: games.compactMap { g in
                g.review.map { (g.id, $0) }
            })
            let mergedFetched = fetched.map { g -> ChessGameRecord in
                var copy = g
                copy.review = existingReviews[g.id]
                return copy
            }
            let manualGames = games.filter { $0.timeClass == "pgn" }
            var combined = mergedFetched + manualGames
            combined.sort { $0.endTime > $1.endTime }
            games = combined
            if let newest = mergedFetched.first {
                UserDefaults.standard.set(newest.id, forKey: "lastNotifiedGameID")
            }
            saveCache()
            if openLatestImmediately, let latest = mergedFetched.first {
                openAndAnalyze(game: latest)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoadingGames = false
    }

    func importPGN(_ pgn: String, openImmediately: Bool = true) {
        guard let record = PGNParser.makeRecord(fromPGN: pgn, timeClass: "pgn", endTime: Date()) else {
            errorMessage = "PGN formatı çözümlenemedi. Geçerli bir PGN veya hamle dizisi yapıştırın."
            return
        }
        errorMessage = nil
        if let idx = games.firstIndex(where: { $0.id == record.id }) {
            let existing = games[idx]
            if openImmediately { activeGame = existing }
            return
        }
        games.insert(record, at: 0)
        saveCache()
        if openImmediately {
            openAndAnalyze(game: record)
        }
    }

    func openAndAnalyze(game: ChessGameRecord) {
        activeGame = game
        if game.review != nil { return }
        let isTR = l10n.isTR
        Task {
            if let report = await reviewEngine.reviewGame(record: game, depth: analysisDepth, threads: engineThreads, isTR: isTR) {
                var updated = game
                updated.review = report
                if let idx = games.firstIndex(where: { $0.id == game.id }) {
                    games[idx] = updated
                } else {
                    games.insert(updated, at: 0)
                }
                if activeGame?.id == game.id {
                    activeGame = updated
                }
                saveCache()
            }
        }
    }

    func reanalyze(game: ChessGameRecord) {
        var cleared = game
        cleared.review = nil
        if let idx = games.firstIndex(where: { $0.id == game.id }) {
            games[idx] = cleared
        }
        openAndAnalyze(game: cleared)
    }

    func deleteGame(_ game: ChessGameRecord) {
        games.removeAll { $0.id == game.id }
        saveCache()
    }

    func checkClipboardForPGN() {
        Task { await consumePendingSharePayloadIfAny() }
        guard clipboardAutoDetect else { return }
        let pb = UIPasteboard.general
        guard pb.changeCount != lastIgnoredPasteChangeCount else { return }
        guard pb.hasStrings, let text = pb.string?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else {
            return
        }
        if looksLikePGN(text) || ChessComAPI.extractChessComGameURL(from: text) != nil {
            clipboardDetectedPGN = text
        }
    }

    func dismissClipboardBanner() {
        lastIgnoredPasteChangeCount = UIPasteboard.general.changeCount
        clipboardDetectedPGN = nil
    }

    func acceptClipboardPGN() {
        guard let payload = clipboardDetectedPGN else { return }
        dismissClipboardBanner()
        Task {
            await importFromInput(payload, openImmediately: true)
        }
    }

    func importFromInput(_ rawText: String, openImmediately: Bool = true) async {
        let trimmed = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        if PGNParser.parse(pgn: trimmed) != nil || looksLikePGN(trimmed) {
            importPGN(trimmed, openImmediately: openImmediately)
            return
        }

        if ChessComAPI.extractChessComGameURL(from: trimmed) != nil {
            isLoadingGames = true
            errorMessage = nil
            do {
                let fetched = try await ChessComAPI.shared.fetchGame(fromSharedText: trimmed, usernameFallback: username)
                if let idx = games.firstIndex(where: { $0.id == fetched.id }) {
                    let existing = games[idx]
                    isLoadingGames = false
                    if openImmediately { openAndAnalyze(game: existing) }
                    return
                }
                games.insert(fetched, at: 0)
                saveCache()
                isLoadingGames = false
                if openImmediately {
                    openAndAnalyze(game: fetched)
                }
            } catch {
                isLoadingGames = false
                errorMessage = l10n.isTR
                    ? "Chess.com bağlantısı alınamadı. Maç henüz arşivlenmemişse PGN olarak kopyalayıp yapıştırabilirsiniz."
                    : "Could not load Chess.com game link. Try sharing/copying the PGN directly if the match just finished."
            }
            return
        }

        errorMessage = l10n.invalidPGN
    }

    private func sharedAppGroupIDs() -> [String] {
        var ids: [String] = []
        if let bundleId = Bundle.main.bundleIdentifier, !bundleId.isEmpty {
            ids.append("group.\(bundleId)")
        }
        if !ids.contains("group.com.ldmraerher.chessreview") {
            ids.append("group.com.ldmraerher.chessreview")
        }
        return ids
    }

    func consumePendingSharePayloadIfAny() async {
        for gid in sharedAppGroupIDs() {
            if let defaults = UserDefaults(suiteName: gid),
               let payload = defaults.string(forKey: "pendingSharePayload")?.trimmingCharacters(in: .whitespacesAndNewlines),
               !payload.isEmpty {
                defaults.removeObject(forKey: "pendingSharePayload")
                defaults.synchronize()
                await importFromInput(payload, openImmediately: true)
                return
            }
            if let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: gid) {
                let fileURL = container.appendingPathComponent("pending_share.txt")
                if let text = try? String(contentsOf: fileURL, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines),
                   !text.isEmpty {
                    try? FileManager.default.removeItem(at: fileURL)
                    await importFromInput(text, openImmediately: true)
                    return
                }
            }
        }
    }

    func handleIncomingURL(_ url: URL) async {
        if url.isFileURL {
            if let data = try? Data(contentsOf: url),
               let text = String(data: data, encoding: .utf8) {
                await importFromInput(text, openImmediately: true)
            }
            return
        }

        guard url.scheme?.lowercased() == "chessreview" else { return }
        let host = url.host?.lowercased() ?? ""
        let comps = URLComponents(url: url, resolvingAgainstBaseURL: false)

        if host == "latest" {
            await fetchGames(openLatestImmediately: true)
        } else if host == "user" {
            let name = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            if !name.isEmpty {
                username = name
                await fetchGames(openLatestImmediately: true)
            }
        } else if host == "analyze" || host == "import" {
            if let payload = comps?.queryItems?.first(where: { $0.name == "pgn" || $0.name == "text" || $0.name == "url" })?.value {
                for gid in sharedAppGroupIDs() {
                    UserDefaults(suiteName: gid)?.removeObject(forKey: "pendingSharePayload")
                    if let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: gid) {
                        try? FileManager.default.removeItem(at: container.appendingPathComponent("pending_share.txt"))
                    }
                }
                lastIgnoredPasteChangeCount = UIPasteboard.general.changeCount
                clipboardDetectedPGN = nil
                await importFromInput(payload, openImmediately: true)
            } else {
                await consumePendingSharePayloadIfAny()
                if activeGame == nil {
                    checkClipboardForPGN()
                    if let detected = clipboardDetectedPGN {
                        dismissClipboardBanner()
                        await importFromInput(detected, openImmediately: true)
                    }
                }
            }
        }
    }

    private func handleNotificationTarget(_ target: String) async {
        if target == "__LATEST__" {
            await fetchGames(openLatestImmediately: true)
            return
        }
        if let existing = games.first(where: { $0.id == target }) {
            openAndAnalyze(game: existing)
        } else {
            await fetchGames(openLatestImmediately: true)
        }
    }

    private func looksLikePGN(_ text: String) -> Bool {
        if text.contains("[Event ") || text.contains("[White ") || text.contains("[Site \"Chess.com") {
            return true
        }
        let hasMoves = text.contains("1.") && (text.contains("2.") || text.contains("O-O"))
        return hasMoves && text.count >= 12
    }

    private func loadCache() {
        guard let data = try? Data(contentsOf: cacheURL),
              let decoded = try? JSONDecoder().decode([ChessGameRecord].self, from: data) else {
            return
        }
        self.games = decoded
    }

    private func saveCache() {
        let trimmed = Array(games.prefix(60))
        if let data = try? JSONEncoder().encode(trimmed) {
            try? data.write(to: cacheURL, options: .atomic)
        }
    }
}
