import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case auto = "auto"
    case turkish = "tr"
    case english = "en"

    var id: String { rawValue }

    var resolvedCode: String {
        switch self {
        case .turkish: return "tr"
        case .english: return "en"
        case .auto:
            let code = Locale.current.language.languageCode?.identifier ?? "en"
            return code == "tr" ? "tr" : "en"
        }
    }

    func displayName(lang: String) -> String {
        switch self {
        case .auto: return lang == "tr" ? "Sistem Dili" : "System Default"
        case .turkish: return "Türkçe"
        case .english: return "English"
        }
    }
}

struct L10n {
    let isTR: Bool

    init(_ lang: AppLanguage) {
        self.isTR = (lang.resolvedCode == "tr")
    }

    var gamesTab: String { isTR ? "Maçlar" : "Games" }
    var settingsTab: String { isTR ? "Ayarlar" : "Settings" }
    var analyzeLatest: String { isTR ? "Son Maçı Analiz Et" : "Review Latest Game" }
    var pastePGN: String { isTR ? "PGN Yapıştır" : "Paste PGN" }
    var gamesHeader: String { isTR ? "Maçlar" : "Games" }
    var chessComUser: String { isTR ? "Chess.com Kullanıcı Adı" : "Chess.com Username" }
    var fetchBtn: String { isTR ? "Getir" : "Fetch" }
    var emptyTitle: String { isTR ? "Sınırsız Oyun İncelemesi" : "Unlimited Game Review" }
    var emptyDesc: String {
        isTR
            ? "Chess.com kullanıcı adını girip maçlarını çekebilir ya da PGN yapıştırarak Stockfish 19 ile sınırsız analiz yapabilirsin."
            : "Enter your Chess.com username to fetch recent games, or paste a PGN to run unlimited on-device Stockfish 19 reviews."
    }
    var tapToReview: String { isTR ? "Stockfish 19 ile incelemek için dokun →" : "Tap to review with Stockfish 19 →" }
    var deleteGame: String { isTR ? "Maçı Sil" : "Delete Game" }
    var clipboardDetected: String { isTR ? "Panoda PGN algılandı" : "PGN detected on clipboard" }
    var clipboardSub: String { isTR ? "Maçı Stockfish 19 ile anında incele." : "Analyze immediately with Stockfish 19." }
    var analyzeNow: String { isTR ? "Analiz Et" : "Analyze" }

    var gameReviewTitle: String { isTR ? "Oyun İncelemesi" : "Game Review" }
    var copyPGN: String { isTR ? "PGN Kopyala" : "Copy PGN" }
    var copyFEN: String { isTR ? "Konum FEN Kopyala" : "Copy Position FEN" }
    var pgnCopied: String { isTR ? "PGN panoya kopyalandı" : "PGN copied to clipboard" }
    var fenCopied: String { isTR ? "FEN panoya kopyalandı" : "FEN copied to clipboard" }
    var hideBestArrow: String { isTR ? "En İyi Okunu Gizle" : "Hide Best Arrow" }
    var showBestArrow: String { isTR ? "En İyi Okunu Göster" : "Show Best Arrow" }
    var reanalyze: String { isTR ? "Yeniden Analiz Et" : "Re-analyze" }
    var stop: String { isTR ? "Durdur" : "Stop" }
    var viewReview: String { isTR ? "İnceleme" : "Review" }
    var viewSummary: String { isTR ? "Özet & Doğruluk" : "Summary" }
    var whiteAccuracy: String { isTR ? "Beyaz Doğruluk" : "White Accuracy" }
    var blackAccuracy: String { isTR ? "Siyah Doğruluk" : "Black Accuracy" }
    var waitingSummary: String {
        isTR
            ? "Analiz tamamlandığında doğruluk oranları ve hamle dökümü burada görünecek."
            : "Accuracy scores and move counts will appear here once analysis finishes."
    }
    var startPosHint: String {
        isTR
            ? "Başlangıç konumu. İleri butonuna bas veya tahtada taş oynatarak alternatif hamle dene."
            : "Starting position. Step forward or move pieces on the board to try lines."
    }
    var showFollowUp: String { isTR ? "En İyi Devamı Gör" : "Show Follow-Up" }
    var bestLineLabel: String { isTR ? "Önerilen hat" : "Best line" }
    var followUpMode: String { isTR ? "En İyi Devam Yolu" : "Follow-Up Line" }
    var backToGame: String { isTR ? "Ana Maça Dön" : "Back to Game" }
    var exploreMode: String { isTR ? "Alternatif Hamle Modu" : "Explore Mode" }
    var undo: String { isTR ? "Geri Al" : "Undo" }
    var calculating: String { isTR ? "Stockfish 19 konumu hesaplıyor..." : "Stockfish 19 evaluating..." }

    var importTitle: String { isTR ? "PGN İçe Aktar" : "Import PGN" }
    var importDesc: String {
        isTR
            ? "Chess.com veya Lichess'ten kopyaladığın PGN metnini yapıştır. Analiz cihaz içinde ücretsiz çalışır."
            : "Paste a PGN copied from Chess.com or Lichess. All analysis runs locally on your device."
    }
    var pasteFromClip: String { isTR ? "Panodan Yapıştır" : "Paste Clipboard" }
    var close: String { isTR ? "Kapat" : "Close" }
    var invalidPGN: String { isTR ? "Geçerli hamle veya PGN algılanamadı." : "No valid chess moves or PGN found." }

    var accountSection: String { isTR ? "Chess.com Hesabı" : "Chess.com Account" }
    var usernamePlaceholder: String { isTR ? "Kullanıcı Adı" : "Username" }
    var engineSection: String { isTR ? "Stockfish 19 (Cihaz İçi)" : "Stockfish 19 (On-Device)" }
    var depthLabel: String { isTR ? "Analiz Derinliği" : "Analysis Depth" }
    var threadsLabel: String { isTR ? "İş Parçacığı (Threads)" : "Engine Threads" }
    var boardThemeLabel: String { isTR ? "Tahta Teması" : "Board Theme" }
    var languageLabel: String { isTR ? "Dil / Language" : "Language" }
    var engineFooter: String {
        isTR
            ? "Derinlik 12–14 mobilde hızlı (~10-20 sn), 16–18 daha yüksek doğruluk sağlar."
            : "Depth 12–14 is fast on mobile (~10-20s); 16–18 provides deeper accuracy."
    }
    var notifSection: String { isTR ? "Bildirimler & Otomasyon" : "Notifications & Automation" }
    var bgNotifToggle: String { isTR ? "Arka Plan Maç Bildirimleri" : "Background Match Alerts" }
    var clipToggle: String { isTR ? "Pano PGN Otomatik Algılama" : "Clipboard PGN Auto-Detect" }
    var reqNotifPerm: String { isTR ? "Bildirim İzni İste" : "Request Notification Permission" }
    var sendTestNotif: String { isTR ? "Test Bildirimi Gönder (3 sn)" : "Send Test Notification (3s)" }
    var aboutSection: String { isTR ? "Hakkında" : "About" }
    var unofficialNote: String {
        isTR
            ? "Resmi olmayan, ücretsiz ve açık kaynaklı (GPL v3) bir projedir. Chess.com ile bağlantısı yoktur."
            : "Unofficial, free, open-source (GPL v3) project. Not affiliated with or endorsed by Chess.com."
    }
}
