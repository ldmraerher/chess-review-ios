import Foundation
import BackgroundTasks
import UserNotifications

final class NotificationManager: NSObject, UNUserNotificationCenterDelegate, ObservableObject {
    static let shared = NotificationManager()
    static let refreshTaskID = "com.ldmraerher.chessreview.refresh"

    @Published var authorizationGranted = false

    var onOpenGameURL: ((String) -> Void)?

    private override init() {
        super.init()
    }

    func setup() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        refreshAuthorizationStatus()
        registerBackgroundTask()
    }

    func requestPermission() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] granted, _ in
            DispatchQueue.main.async {
                self?.authorizationGranted = granted
                if granted {
                    self?.scheduleBackgroundRefresh()
                }
            }
        }
    }

    func refreshAuthorizationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                self?.authorizationGranted = (settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional)
            }
        }
    }

    func registerBackgroundTask() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: Self.refreshTaskID, using: nil) { task in
            guard let refreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            self.handleBackgroundRefresh(task: refreshTask)
        }
    }

    func scheduleBackgroundRefresh() {
        let enabled = UserDefaults.standard.bool(forKey: "notificationsEnabled")
        let username = UserDefaults.standard.string(forKey: "chessComUsername") ?? ""
        guard enabled, !username.trimmingCharacters(in: .whitespaces).isEmpty else { return }

        let request = BGAppRefreshTaskRequest(identifier: Self.refreshTaskID)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 5 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }

    private func handleBackgroundRefresh(task: BGAppRefreshTask) {
        scheduleBackgroundRefresh()

        let username = UserDefaults.standard.string(forKey: "chessComUsername") ?? ""
        guard !username.trimmingCharacters(in: .whitespaces).isEmpty else {
            task.setTaskCompleted(success: true)
            return
        }

        let workTask = Task {
            defer { task.setTaskCompleted(success: true) }
            do {
                let games = try await ChessComAPI.shared.fetchRecentGames(username: username, limit: 3)
                guard let latest = games.first else { return }
                let lastNotifiedID = UserDefaults.standard.string(forKey: "lastNotifiedGameID")
                if lastNotifiedID != latest.id {
                    UserDefaults.standard.set(latest.id, forKey: "lastNotifiedGameID")
                    await self.postNewGameNotification(game: latest, username: username)
                }
            } catch {
            }
        }

        task.expirationHandler = {
            workTask.cancel()
        }
    }

    func postNewGameNotification(game: ChessGameRecord, username: String) async {
        let isTR = (UserDefaults.standard.string(forKey: "appLanguage") == "tr") ||
            (UserDefaults.standard.string(forKey: "appLanguage") != "en" && Locale.current.language.languageCode?.identifier == "tr")
        let content = UNMutableNotificationContent()
        content.title = isTR ? "Maç Analize Hazır" : "Game Ready to Review"
        let outcome = game.perspectiveResult(for: username, isTR: isTR)
        let opp = game.whiteName.lowercased() == username.lowercased() ? game.blackName : game.whiteName
        content.body = isTR
            ? "\(opp) karşısındaki \(game.timeClass.capitalized) maçın (\(outcome)) — incelemek için dokun."
            : "\(game.timeClass.capitalized) vs \(opp) (\(outcome)) — tap to review with Stockfish 19."
        content.sound = .default
        content.userInfo = ["gameURL": game.id]

        let req = UNNotificationRequest(
            identifier: "game-\(game.id.hashValue)",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )
        try? await UNUserNotificationCenter.current().add(req)
    }

    func sendTestNotification() {
        let content = UNMutableNotificationContent()
        content.title = "ChessReview Hazır"
        content.body = "Bildirimler çalışıyor! Dokunduğunda son maçın analiz ekranı açılır."
        content.sound = .default
        content.userInfo = ["openLatest": true]

        let req = UNNotificationRequest(
            identifier: "test-\(UUID().uuidString)",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        )
        UNUserNotificationCenter.current().add(req)
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let info = response.notification.request.content.userInfo
        DispatchQueue.main.async {
            if let url = info["gameURL"] as? String {
                self.onOpenGameURL?(url)
            } else if info["openLatest"] as? Bool == true {
                self.onOpenGameURL?("__LATEST__")
            }
            completionHandler()
        }
    }
}
