# Changelog

All notable changes, bug fixes, and improvements for **ChessReview iOS** are documented here.

---

## v1.4 — Signulous & AltStore Entitlement Optimization, Animation Fix & Missed Win Coach

### Fixes / Hata Düzeltmeleri
- **EN:** Removed `com.apple.security.application-groups` entitlement requirement so both **Signulous** (including wildcard profiles) and **AltStore/SideStore** sign without entitlement mismatch crashes (`ShareViewController` hands off directly via `chessreview://import` URL scheme + clipboard); also publishes `ChessReview-iOS-NoExtensions.ipa`.
- **TR:** **Signulous** ve **AltStore/SideStore** imzalamalarında profil çakışması olmaması için App Group entitlement gereksinimi kaldırıldı; ayrıca eklentisiz `ChessReview-iOS-NoExtensions.ipa` sürümü eklendi.
- **EN:** Fixed board glide overlay view identity & transaction batching so consecutive alternating moves (`White` -> `Black` -> `White`) animate cleanly one piece at a time without mixing previous piece animations.
- **TR:** Peş peşe oynanan beyaz-siyah hamlelerde eski taşın animasyonunun bir sonraki hamleye karışmasına yol açan arayüz kimliği ve kare senkronizasyon hatası düzeltildi; hamleler artık sırayla, tek tek kayarak ilerliyor.

### Improvements / İyileştirmeler
- **EN:** Added dedicated **Missed Win (`⊘`)** classification and multi-ply variation simulation in Coach explanations: shows specifically *what* you could have achieved and *which piece/mate* you could have won if you had played the engine's move instead.
- **TR:** Ayrı **Kaçırılan Fırsat (`⊘`)** sınıfı ve çok hamleli varyant simülasyonu eklendi; koç kartı "Eğer bunun yerine X oynasaydın şunu yapıp şu taşı/matı kazanabilirdin" şeklinde somut fırsatları ve sıra göstergesini sunar.

---

## v1.3 — Share Extension, Game Link Import, Coach Reasoning & Animated Playback

### Features & Improvements / Yenilikler & İyileştirmeler
- **EN:** Added an iOS **Share Extension** (`ChessReviewShare.appex`) so ChessReview now appears directly inside Chess.com's **Share Game** sheet; automatically resolves shared Chess.com live/daily game URLs, `.pgn` files, or copied PGNs into an instant review (using Chess.com callback + TCN decoding with PubAPI archive fallback).
- **TR:** iOS **Paylaş Uzantısı** (`ChessReviewShare.appex`) eklendi; artık Chess.com üzerinden "Oyunu Paylaş" dediğinde paylaşım menüsünde doğrudan **ChessReview** görünür ve paylaşılan oyun bağlantısını veya PGN'i bekletmeden analiz ekranına aktarır.
- **EN:** Replaced generic move labels with tactical & positional **Coach Explanations** describing *why* a move is strong or weak, *how the opponent can punish* a mistake/blunder, and *why the engine's best move works*.
- **TR:** "Bu hamle güçlü/zayıf" şeklindeki yüzeysel notlar yerine; hamlenin **neden iyi/kötü olduğunu**, kötü hamlelerde **rakibin bunu nasıl cezalandırabileceğini** ve **en iyi hamlenin mantığını** açıklayan taktik/konumsal Koç anlatımı eklendi.
- **EN:** Added smooth piece glide animations and **step-by-step playback** when advancing via **Next Key Moment** (pieces play move by move instead of teleporting), configurable in **Settings -> Move Playback Speed** (`Slow`, `Normal`, `Fast`, `Instant`).
- **TR:** **Sonraki Kritik An** geçişlerinde taşların ışınlanması yerine adım adım akıcı oynayarak ilerlemesi sağlandı; oynama hızı **Ayarlar -> Hamle Oynama Hızı** (`Yavaş`, `Normal`, `Hızlı`, `Anlık`) altından ayarlanabilir hale getirildi.

---

## v1.2 — Board Layout Fix, Modern UI & Key Moments Review

### Fixes / Hata Düzeltmeleri
- **EN:** Fixed critical chessboard layout bug in `ChessBoardView` where ranks stacked instead of forming an 8x8 grid (`VStack` vs `ZStack`).
- **TR:** `ChessBoardView` içindeki 8 sıranın üst üste binmesine neden olan kritik düzen hatası düzeltildi; 64 karenin tamamı net ve tam boyutta görünür hale getirildi.

### Improvements / İyileştirmeler
- **EN:** Enlarged chessboard layout with slim eval bar, added **Next Key Moment** navigation (automatically skips routine book/good moves like Chess.com Coach), added **Retry Move** mode with hints for mistakes/blunders, auto-scrolling horizontal move ribbon, dedicated **Summary & Graph** sheet, and faster opening-book evaluation.
- **TR:** Tahta büyütülüp ince değerlendirme çubuğuyla modernleştirildi; sıradan hamleleri otomatik atlayan **Sonraki Kritik An** geçişi, hatalarda ipuçlu **Tekrar Dene** modu, yatay kayan hamle şeridi, ayrı **Özet & Grafik** penceresi ve daha hızlı açılış analizi eklendi.

---

## v1.1 — Bilingual & Code Cleanup

### Improvements / İyileştirmeler
- **EN:** Added English & Turkish localization inside the app and bilingual documentation (`README`, `HOW_TO_USE`, `CHANGELOG`).
- **TR:** Uygulama içi Türkçe & İngilizce dil desteği, kullanım rehberi ve sürüm günlüğü eklendi.

---

## v1.0 — Initial Public Release

### Features / Özellikler
- **EN:** Initial iOS release with bundled Stockfish 19 (`sf_19` + NNUE), Chess.com PubAPI sync, PGN/clipboard import, move classifications (`!!` to `??`), accuracy scores, clickable eval graph, Follow-Up line viewer, live explore mode, and background notifications.
- **TR:** Gömülü Stockfish 19 (`sf_19` + NNUE), Chess.com PubAPI maç çekme, PGN/pano algılama, hamle sınıflandırma (`!!` – `??`), doğruluk yüzdesi, değerlendirme grafiği, En İyi Devam yolu, serbest keşif ve arka plan bildirimleriyle ilk sürüm.
