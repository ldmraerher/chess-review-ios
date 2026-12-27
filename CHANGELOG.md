# Changelog

All notable changes, bug fixes, and improvements for **ChessReview iOS** are documented here.

---

## v1.1 (Current) — Bilingual & Code Cleanup

### Improvements / İyileştirmeler
- **EN:** Added full English & Turkish localization inside the app (auto-detects iOS system language or selectable in Settings).
- **TR:** Uygulama içine tam Türkçe ve İngilizce dil desteği eklendi (sistem dilini otomatik algılar veya Ayarlar'dan seçilebilir).
- **EN:** Added `HOW_TO_USE.md`, `HOW_TO_USE.tr.md`, `README.tr.md`, and `CHANGELOG.md` with clear unofficial/free GPL v3 notices.
- **TR:** Türkçe/İngilizce kullanım rehberi (`HOW_TO_USE`), dokümantasyon ve resmi olmadığına/ücretsiz olduğuna dair bilgilendirmeler eklendi.

### Fixes / Hata Düzeltmeleri
- **EN:** Removed unused model properties and redundant comments; localized notification strings and board theme labels cleanly.
- **TR:** Kullanılmayan model alanları ve gereksiz kod açıklamaları temizlendi; bildirim metinleri ve tahta tema adları çift dil uyumlu hale getirildi.

---

## v1.0 — Initial Public Release

### Features / Özellikler
- **EN:** Initial iOS release with embedded Stockfish 19 (`sf_19` + NNUE), Chess.com PubAPI sync, PGN/clipboard import, move classifications (`!!` to `??`), accuracy breakdown, clickable eval graph, Follow-Up PV viewer, live explore board, and background refresh notifications.
- **TR:** Gömülü Stockfish 19 (`sf_19` + NNUE), Chess.com PubAPI maç çekme, PGN/pano algılama, hamle sınıflandırma (`!!` – `??`), doğruluk yüzdesi özeti, tıklanabilir değerlendirme grafiği, En İyi Devam yolu, alternatif hamle deneme tahtası ve arka plan bildirimleriyle ilk sürüm.
