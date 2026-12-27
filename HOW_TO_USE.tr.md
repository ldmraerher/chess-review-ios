# Nasıl Kullanılır — ChessReview iOS

[English Guide](HOW_TO_USE.md) | [Ana Sayfaya Dön](README.tr.md)

## 1. IPA Kurulumu

1. [Son sürümden](https://github.com/ldmraerher/chess-review-ios/releases/latest) `ChessReview-iOS.ipa` dosyasını indirin.
2. Aşağıdaki yöntemlerden biriyle iPhone'unuza kurun:
   - **SideStore / AltStore:** `.ipa` dosyasını SideStore veya AltStore içinde açıp Apple ID'niz ile imzalayarak kurun.
   - **Sideloadly (PC/Mac):** Telefonu bağlayın, `ChessReview-iOS.ipa` dosyasını sürükleyip Start'a basın.
   - **TrollStore:** TrollStore ile açıp doğrudan kurun (7 gün sınırı olmaz).

## 2. Chess.com Maçlarını İnceleme

1. **ChessReview** uygulamasını açın ve **Maçlar** sekmesindeki alana (veya **Ayarlar**'a) Chess.com kullanıcı adınızı yazın.
2. **Getir** veya **Son Maçı Analiz Et** butonuna dokunun.
3. Listeden herhangi bir maça dokunduğunuzda Stockfish 19 cihaz içinde analize başlar.

> **Önemli Bilgi:** Chess.com'un ücretsiz herkese açık arşivi (`PubAPI`), canlı bir maç bittikten sonra maçı listeye birkaç dakika gecikmeyle ekleyebilir. Maç henüz birkaç saniye önce bittiyse hiç beklemeden aşağıdaki **Pano PGN** yöntemini kullanabilirsiniz.

## 3. Beklemeden Anlık İnceleme (Pano & Kestirmeler)

- **Panodan Otomatik Algılama:** Chess.com'da maç bitince **Paylaş -> PGN Kopyala** deyin ve ChessReview'a geçin. Üstte çıkan **Analiz Et** bildirimine basmanız yeterli.
- **iPhone Kestirmeler (Chess.com'dan çıkınca otomatik açma):**
  1. iPhone'da **Kestirmeler (Shortcuts)** -> **Otomasyon** -> **+** adımlarını açın.
  2. **Uygulama** seçin -> **Chess** uygulamasını ve **Kapandığında** seçeneğini işaretleyip **Hemen Çalıştır** deyin.
  3. İşlem olarak **URL Aç** ekleyin ve adres kısmına `chessreview://latest` yazın.
- **Arka Plan Bildirimleri:** Ayarlar'dan bildirim izni verin. iOS sistem zamanlamasına göre arka planda yeni maçları kontrol edip yerel bildirim gönderir.

## 4. Analiz Ekranını Kullanma

- **Alt Kontroller:** Tahtayı çevir, başa sar, geri, otomatik oynat, ileri, sona git.
- **En İyi Devamı Gör:** Stockfish'in önerdiği devam yolunu tahtada hamle hamle ilerleterek inceleyin.
- **Alternatif Hamle Dene:** Tahtada istediğiniz taşı oynatarak "şunu oynasaydım ne olurdu?" sorusunu canlı Stockfish 19 skoruyla test edin; **Ana Maça Dön** ile kaldığınız yere dönün.
- **Özet & Doğruluk Sekmesi:** Beyaz ve Siyah doğruluk yüzdesini ve tüm `!! / ! / ★ / ?! / ? / ??` dağılımını görün.

## 5. Hız ve Derinlik Ayarı

**Ayarlar** içinden **Analiz Derinliği** (`10–20`) ve **İş Parçacığı** (`1–4`) değerlerini değiştirebilirsiniz. Mobilde hızlı sonuç için `12–14`, daha derin analiz için `16–18` önerilir.
