# Changelog

All notable changes, bug fixes, and improvements for **ChessReview iOS** are documented here.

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
