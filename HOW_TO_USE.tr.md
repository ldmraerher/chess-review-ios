# Nasıl Kullanılır — ChessReview iOS

[English Guide](HOW_TO_USE.md) | [Ana Sayfaya Dön](README.tr.md)

## 1. IPA Kurulumu

1. [Son sürümden](https://github.com/ldmraerher/chess-review-ios/releases/latest) `ChessReview-iOS.ipa` (Paylaş uzantılı, **Signulous** & **AltStore** uyumlu, App Group gerektirmeyen paket) veya tek App ID kullanan `ChessReview-iOS-NoExtensions.ipa` dosyasını indirin.
2. Aşağıdaki yöntemlerden biriyle iPhone'unuza kurun:
   - **Signulous:** Signulous **Upload App -> Sign App** üzerinden `ChessReview-iOS.ipa` dosyasını yükleyip imzalayın. App Group entitlement bağımlılığı olmadığı için standart/wildcard sertifikalarla sorunsuz çalışır. (İsterseniz eklentisiz `ChessReview-iOS-NoExtensions.ipa` sürümünü de yükleyip Bağlantı/PGN kopyalama ile kullanabilirsiniz.)
   - **AltStore / SideStore:** `ChessReview-iOS.ipa` dosyasını AltStore/SideStore ile açın; Chess.com Paylaş menüsünde çıkması için **Keep Extensions** seçin (haftalık 10 App ID limitinin 2'sini kullanır), ya da sadece 1 App ID harcamak için **Remove Extensions** diyebilirsiniz.
   - **Sideloadly (PC/Mac):** Telefonu bağlayın, `.ipa` dosyasını sürükleyip Start'a basın.
   - **TrollStore:** `ChessReview-iOS.ipa` dosyasını TrollStore ile açıp doğrudan kurun (7 gün sınırı olmaz).

## 2. Chess.com Maçlarını İnceleme

1. **ChessReview** uygulamasını açın ve **Maçlar** sekmesindeki alana (veya **Ayarlar**'a) Chess.com kullanıcı adınızı yazın.
2. **Getir** veya **Son Maçı Analiz Et** butonuna dokunun.
3. Listeden herhangi bir maça dokunduğunuzda Stockfish 19 cihaz içinde analize başlar.

> **Önemli Bilgi:** Chess.com'un ücretsiz herkese açık arşivi (`PubAPI`), canlı bir maç bittikten sonra maçı listeye birkaç dakika gecikmeyle ekleyebilir. Maç henüz birkaç saniye önce bittiyse hiç beklemeden aşağıdaki **Pano PGN** yöntemini kullanabilirsiniz.

## 3. Beklemeden Anlık İnceleme (Paylaş Menüsü, Pano & Kestirmeler)

- **iOS Paylaş Menüsü (Önerilen):** Chess.com'da maç bitince **Oyunu Paylaş** -> paylaşım ekranından doğrudan **ChessReview** uygulamasını seçin. Paylaşılan Chess.com maç bağlantıları veya PGN metni arşiv gecikmesi beklenmeden doğrudan analize aktarılır.
- **Panodan Otomatik Algılama:** Chess.com'da **Bağlantıyı Kopyala** veya **PGN Kopyala** dedikten sonra ChessReview'a geçin; üstte çıkan **İncele** butonuna basmanız yeterli.
- **iPhone Kestirmeler (Chess.com'dan çıkınca otomatik açma):**
  1. iPhone'da **Kestirmeler (Shortcuts)** -> **Otomasyon** -> **+** adımlarını açın.
  2. **Uygulama** seçin -> **Chess** uygulamasını ve **Kapandığında** seçeneğini işaretleyip **Hemen Çalıştır** deyin.
  3. İşlem olarak **URL Aç** ekleyin ve adres kısmına `chessreview://latest` yazın.
- **Arka Plan Bildirimleri:** Ayarlar'dan bildirim izni verin. iOS sistem zamanlamasına göre arka planda yeni maçları kontrol edip yerel bildirim gönderir.

## 4. Analiz Ekranını Kullanma

- **Sonraki Kritik An & Adım Adım Oynatma:** Alt kısımdaki yeşil butona bastığınızda taşlar ışınlanmadan hamle hamle oynayarak bir sonraki kritik ana (`!!`, `!`, `?!`, `?`, `??`) ilerler. Oynama hızını **Ayarlar -> Hamle Oynama Hızı** altından (`Yavaş`, `Normal`, `Hızlı`, `Anlık`) değiştirebilirsiniz.
- **Detaylı Koç Anlatımı:** Her hamlede neden iyi veya kötü olduğunu, hatalarda rakibin bu açığı nasıl değerlendirebileceğini ve motorun önerdiği hamlenin neden güçlü olduğunu gösterir.
- **Tekrar Dene & Devamını Gör:** Hatalı hamlelerde **Tekrar Dene** + **İpucu** ile doğru hamleyi kendiniz bulabilir veya **Devamını Gör** ile en iyi devam yolunu tahtada oynatabilirsiniz.
- **Serbest Keşif & Özet:** Tahtada dilediğiniz taşı oynatarak canlı varyasyon test edebilir, sağ üstteki **Özet** butonundan doğruluk yüzdelerini görebilirsiniz.

## 5. Hız ve Derinlik Ayarı

**Ayarlar** içinden **Analiz Derinliği** (`10–20`) ve **İş Parçacığı** (`1–4`) değerlerini değiştirebilirsiniz. Mobilde hızlı sonuç için `12–14`, daha derin analiz için `16–18` önerilir.
