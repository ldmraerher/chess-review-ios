# ChessReview iOS

[English](README.md) | [Nasıl Kullanılır](HOW_TO_USE.tr.md) | [Değişiklik Günlüğü](CHANGELOG.md) | [Android Sürümü](https://github.com/ldmraerher/chess-review-android)

Cihaz içinde gömülü **Stockfish 19 (NNUE)** motoruyla çalışan, **resmi olmayan, tamamen ücretsiz ve açık kaynaklı** iOS oyun sonu satranç analiz uygulaması. Abonelik, reklam veya harici sunucu gerektirmeden iPhone üzerinden sınırsız maç incelemesi yapmanızı sağlar.

> **Bilgilendirme:** Bu proje bağımsız bir açık kaynak çalışmasıdır; **Chess.com ile hiçbir resmi bağlantısı, ortaklığı veya onayı yoktur.** Uygulama yalnızca Chess.com'un herkese açık salt okunur PubAPI arşivini ya da kendi yapıştırdığınız PGN kayıtlarını kullanır.

---

## Özellikler

- **Sınırsız Cihaz İçi Analiz:** Stockfish 19 (`sf_19`) NNUE ağıyla birlikte doğrudan iPhone işlemcisinde (`arm64` NEON) çalışır. Ekstra PC veya sunucu gerekmez.
- **Hamle Sınıflandırma & Doğruluk Yüzdesi:**
  - `!!` Parlak, `!` Harika, `★` En İyi, `✓` Mükemmel, `•` İyi, `📖` Kitap, `?!` Kusur, `?` Hata, `??` Büyük Hata
  - Beyaz ve Siyah için ayrı doğruluk (Accuracy %) skoru ve kategori dökümü
- **Adım Adım İnceleme Tahtası:**
  - En iyi hamle okları ve hedef kare rozetleri
  - Canlı **Eval Bar** ve tıklanabilir **Üstünlük Grafiği**
  - **En İyi Devamı Gör:** Stockfish 19'un önerdiği devam yolunu tahtada adım adım oynatma
  - **Alternatif Hamle Modu:** Tahtada taş oynatarak canlı MultiPV değerlendirmesi ile farklı varyantları deneme
- **Sunucusuz Maç Aktarımı:**
  - Chess.com kullanıcı adına göre son maçları çekme
  - Pano PGN otomatik algılama
  - `.pgn` dosyası açma ve iPhone Kestirmeler (`chessreview://latest`) desteği
  - Arka plan yenileme bildirimleri (`BGAppRefreshTask`)
- **Çift Dil Desteği:** **Türkçe** ve **İngilizce** arayüz (sistem dilini otomatik tanır veya Ayarlar'dan seçilebilir).

## Kurulum

[Releases](https://github.com/ldmraerher/chess-review-ios/releases) sayfasından son `ChessReview-iOS.ipa` dosyasını indirip **AltStore**, **SideStore**, **Sideloadly** veya **TrollStore** ile cihazınıza kurabilirsiniz.

Detaylı kurulum ve kullanım adımları için [HOW_TO_USE.tr.md](HOW_TO_USE.tr.md) dosyasına göz atın.

## Lisans

[Stockfish](https://stockfishchess.org) bağlantısı nedeniyle **GNU General Public License v3.0 (GPL v3)** ile lisanslanmıştır. Daima ücretsiz ve açık kaynaklıdır.
