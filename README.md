# ChessReview iOS (Stockfish 19)

Cihaz içinde gömülü **Stockfish 19 (NNUE)** motoruyla çalışan, açık kaynaklı iOS **Oyun Sonu Analiz (Game Review)** uygulaması. Chess.com'un ücretsiz herkese açık arşivi (`PubAPI`) veya PGN yapıştırma/içe aktarma yoluyla sınırsız maç incelemesi yapar.

## Özellikler

- **Gömülü Stockfish 19 (`sf_19` + NNUE):** Ekstra PC veya sunucu gerektirmez, tüm analiz doğrudan iPhone işlemcisinde çalışır.
- **Chess.com Tarzı Hamle Sınıflandırma:**
  - `!!` Parlak (Brilliant), `!` Harika (Great), `★` En İyi (Best), `✓` Mükemmel (Excellent), `•` İyi (Good), `📖` Kitap (Book), `?!` Kusur (Inaccuracy), `?` Hata (Mistake), `??` Büyük Hata (Blunder)
  - Beyaz & Siyah için ayrı **Accuracy (%)** doğruluk skoru ve kategori özeti
- **Adım Adım İnceleme & Etkileşimli Keşif:**
  - Tahta üzerinde en iyi hamle oku ve kare rozeti
  - **"En İyi Devamı Gör"** (Stockfish'in önerdiği devam yolunu adım adım oynatma)
  - Tahta üzerinde taş oynatarak **"Alternatif Hamle Dene"** (canlı Stockfish 19 eval)
  - Tıklanabilir değerlendirme grafiği ve canlı Eval Bar
  - Başa / Geri / Otomatik Oynat / İleri / Sona / Tahtayı Çevir kontrolleri
- **Sunucusuz Maç Yakalama & Bildirimler:**
  - Chess.com PubAPI ile kullanıcı adına göre son maçları çekme
  - `BGAppRefreshTask` + yerel bildirim (arka plan kontrolü)
  - Pano PGN otomatik algılama, `.pgn` dosya açma ve `chessreview://latest` iPhone Kestirmeler (Shortcuts) desteği

## Kurulum (IPA)

[Releases](https://github.com/ldmraerher/chess-review-ios/releases) sayfasından son `ChessReview-iOS.ipa` dosyasını indirip **AltStore**, **SideStore**, **Sideloadly** veya **TrollStore** ile iPhone'unuza kurabilirsiniz.

## Lisans

Stockfish 19 bağlantısı nedeniyle **GPL v3** lisansı ile sunulmaktadır.
