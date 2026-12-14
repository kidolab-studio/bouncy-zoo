# Premium sürümüyle değişecek mağaza ve gizlilik metinleri (hazır, henüz yerlerine konmadı)

Bouncy Zoo Plus (tek seferlik satın alma, `premium_unlock`) çıkınca mağaza sayfası, form cevapları ve gizlilik
politikası **aynı gün** değişir (ROADMAP.md "Premium yayını"). Metinler burada hazır; yayın günü:

1. Gizlilik politikası: aşağıdaki "Yeni gizlilik politikası" metnini `kidolab-studio/legal` reposundaki
   `bouncy-zoo/privacy-policy` sayfasına koy ve yayınla; aynı metni bu repodaki `PRIVACY_POLICY.md`'ye de yaz.
2. Mağaza sayfası: aşağıdaki değişiklikleri Play Console'a gir ve `.playstore/listing.md`'yi buna göre güncelle.
3. Formlar: "Form cevaplarındaki değişiklikler" bölümü (IARC, Veri güvenliği, Aileler).
4. `python lisans_denetle.py`: "YAYIN ENGELİ" hataları kalkmalı.
5. Bu dosyayı sil.

Neden: faturalama eklentisi (Play Billing Library 9.1.0) derlemeye `BILLING`, `INTERNET` ve `ACCESS_NETWORK_STATE`
izinlerini ekliyor; kütüphane satın almayı doğrulamak için Google ile iletişim kuruyor ve Google'a teşhis bilgisi
gönderebiliyor (bağımlılığı `com.google.android.datatransport`). Bu yüzden "internete bağlanılmaz" ve "satın alma
yok" ifadeleri artık doğru değil. Oyunların kendisi yine internetsiz oynanır; reklam ve analiz yok.

"Reklamsız" vurgusu bilerek kaldırıldı: reklamlar bir sonraki sürümde gelecek (ROADMAP.md "Sıralama"). Bugün
"reklamsız" diye indiren ebeveyn birkaç ay sonra reklam görünce aldatılmış hisseder. Reklamlar gelince Plus
açıklamasına "Plus sahipleri reklam görmez" maddesi eklenir. Gizlilik politikası ise bugünkü durumu anlatır
(reklam yok); reklamlı sürümde yeniden yazılır.

---

## Mağaza sayfası değişiklikleri

### Türkçe (tr-TR)

**Kısa açıklama** (eski: "4–8 yaş için reklamsız, internetsiz ve neşeli eğitici mini oyunlar.")

    4–8 yaş için internetsiz oynanan neşeli eğitici mini oyunlar.

**Tam açıklama, ilk paragraf** (eskisinin yerine)

    Bouncy Zoo, küçük çocukların güvenle keşfedebileceği renkli ve sade mini oyunlardan oluşur. Oyunlar internet olmadan oynanır; hesap açma ve kişisel veri toplama yoktur. Ücretsiz oyunların hepsi her zaman ücretsiz kalır. İsteğe bağlı Bouncy Zoo Plus paketi, daha uzun ve zengin oyunları tek seferlik bir ödemeyle açar; satın alma ebeveyn onayının arkasındadır ve Google Play üzerinden yapılır.

**Özellikler** (eski "Reklamsız ve satın alımsız" ve "İnternetsiz oynanış" satırlarının yerine)

    - Abonelik yok
    - İnternetsiz oynanış
    - İsteğe bağlı Bouncy Zoo Plus: tek seferlik ödeme, ebeveyn onaylı, Aile Kitaplığı ile paylaşılır

### English (en-US)

**Short description** (old: "Ad-free, offline educational mini-games for children ages 4–8.")

    Cheerful educational mini-games for children ages 4–8. Plays offline.

**Full description, first paragraph** (replace)

    Bouncy Zoo is a collection of colorful, simple mini-games designed for young children. The games play without an internet connection and there are no accounts or collection of personal data. All free games stay free. The optional Bouncy Zoo Plus pack unlocks longer, richer games with a single one-time payment; the purchase sits behind a parental check and is made through Google Play.

**Features** (replace "No ads and no in-app purchases" and "Offline play")

    - No subscriptions
    - Offline play
    - Optional Bouncy Zoo Plus: one-time payment, parent-approved, shared with Family Library

Tam açıklamadaki oyun listesine premium oyunlar da eklenmeli ("Bouncy Zoo Plus ile:" başlığı altında); liste
premium paket kesinleşince yazılır.

---

## Form cevaplarındaki değişiklikler

**Uygulama bilgileri:** Ücretli / ücretsiz → "Ücretsiz" kalır. Play, uygulama içi ürün etkin olunca mağaza sayfasında
"Uygulama içi satın alma içerir" etiketini kendisi gösterir.

**IARC anketi:** "Dijital ürün satın alma" → **Evet**. "Sınırsız internet erişimi" → Hayır kalır (uygulamada tarayıcı
ya da serbest internet erişimi yok). Derecelendirme değişmemeli; "Uygulama içi satın alma" etkileşim öğesi eklenir.

**Hedef kitle ve içerik / Aileler politikası:** satın alma, çocuğun geçemeyeceği bir ebeveyn kapısının
(`ortak/ebeveyn_kapisi/`) arkasında; karakterler ve oyunlar satın almayı istemez, açılır pencere ya da hatırlatma yok.
Kullanılan tek dış SDK Google'ın Play Billing Library'si.

**Veri güvenliği (Data safety):** "Veri toplanmıyor" cevabı artık verilemez, çünkü uygulamadaki Play Billing Library
veriyi Google'a gönderiyor. Formu doldurmadan önce Google Play SDK Dizini'nde (https://play.google.com/sdks) Play
Billing Library sayfasındaki veri açıklamasına bak ve onu esas al. Beklenen (doğrulanmalı):
- Finansal bilgiler → **Satın alma geçmişi**: toplanır, paylaşılmaz; amaç: Uygulama işlevselliği; zorunlu.
- Uygulama bilgileri ve performansı → **Teşhis**: kütüphane gönderiyorsa toplanır; amaç: Analiz / Uygulama işlevselliği.
- Aktarım sırasında şifreleme: Evet.
- Kullanıcı verilerin silinmesini isteyebilir mi: yayıncı hiçbir veri tutmadığı için Google'ın kendi süreçlerine
  yönlendirilir (gizlilik politikasında yazılı).

---

## Yeni gizlilik politikası

Aşağıdaki metin `PRIVACY_POLICY.md`'nin "## Türkçe" ve "## English" bölümlerinin yerine geçer (dosyanın ilk dört
satırı aynı kalır).

```markdown
## Türkçe

**Son güncelleme:** (yayın tarihi)  
**Uygulama:** Bouncy Zoo  
**Yayıncı:** Emir Salih Gümrük (KidoLab)  
**İletişim:** kidolab.support@gmail.com

Bouncy Zoo, 4–8 yaş çocuklara yönelik eğitici bir mini oyunlar uygulamasıdır. Oyunlar internet bağlantısı olmadan oynanır.

### Topladığımız veriler

Yayıncı olarak hiçbir kişisel veri toplamayız. Uygulama ad, e-posta, yaş, konum, cihaz kimliği, fotoğraf, kamera veya mikrofon verisi toplamaz. Uygulamada kullanıcı hesabı, oturum açma, reklam, analitik, çökme (crash) raporlama, sosyal ağ entegrasyonu veya üçüncü taraf reklam/izleme SDK’sı bulunmaz. Uygulama yayıncıya ya da yayıncının sunucularına hiçbir veri göndermez (yayıncının sunucusu yoktur).

### Uygulama içi satın alma (Bouncy Zoo Plus)

Uygulama, ek oyunları açan isteğe bağlı, tek seferlik bir satın alma (Bouncy Zoo Plus) sunar. Ücretsiz oyunlar her zaman ücretsiz kalır. Satın alma ekranı, çocukların geçemeyeceği bir ebeveyn onayının arkasındadır; karakterler ve oyunlar çocuğu satın almaya yönlendirmez.

Satın alma tamamen Google Play üzerinden yapılır. Ödeme bilgileri (kart, fatura adresi vb.) Google tarafından işlenir; uygulama ve yayıncı bu bilgileri hiçbir zaman görmez. Satın almayı doğrulamak ve geri yüklemek için uygulama, Google'ın Play Billing Library (Google Play satın alma kütüphanesi) bileşenini kullanır. Bu bileşen Google Play ile iletişim kurar ve satın alma bilgisini ve teşhis bilgisini Google'a gönderebilir. Bu veriler Google'ın Gizlilik Politikası'na tabidir: https://policies.google.com/privacy. Bu iletişim için uygulama internet erişimi iznine sahiptir; oyunlar bu izni kullanmaz.

Yayıncı, Google Play Console üzerinden yalnızca satışlara ait toplu ve sipariş bazlı bilgileri (sipariş numarası, tarih, ülke, tutar) görebilir; bu bilgileri yalnızca muhasebe, iade ve yasal yükümlülükler için kullanır.

### Cihazda saklanan veriler

Oyun ilerlemesi, rekorlar, ses tercihleri, Boyama Kitabı eserleri ve satın alma durumu yalnızca cihazdaki yerel depolama alanında (`user://`) tutulur. Bu veriler yayıncıya aktarılmaz ve diğer kullanıcılarla paylaşılmaz. Uygulama cihazdan kaldırılırsa veya uygulama verileri temizlenirse bu yerel kayıtlar silinebilir. Satın alma Google hesabına bağlıdır ve "Satın alımları geri yükle" ile geri gelir.

### Çocukların gizliliği (COPPA ve Aile Politikaları)

Uygulama çocuklardan hiçbir kişisel bilgi talep etmez. Satın alma yalnızca ebeveyn onayından sonra ve Google Play hesabı üzerinden yapılabilir. Ebeveynlerin Google Play'deki satın alma onayı (kimlik doğrulama) ayarlarını ve Google Family Link denetimlerini kullanmaları önerilir. Gelecekte herhangi bir veri işleme özelliği eklenmesi durumunda bu politika ve mağaza beyanları derhal güncellenecektir.

### Üçüncü taraflar ve bağlantılar

Uygulamadaki tek üçüncü taraf bileşen, satın alma için kullanılan Google Play Billing Library'dir. Uygulamada harici web sitelerine yönlendirme/bağlantı yoktur. Lisans ekranındaki kaynak adresleri yalnızca metin biçiminde sunulur ve uygulama içerisinden tıklanarak açılamaz.

### Haklar ve iletişim

Gizlilik süreçleriyle ilgili sorularınız için kidolab.support@gmail.com adresi üzerinden iletişime geçebilirsiniz. Yayıncı kişisel veri işlemediği için uzaktan silme veya düzeltme gerektirecek bir sunucu hesabı bulunmamaktadır; yerel verilerinizi cihaz ayarları üzerinden uygulamayı temizleyerek kaldırabilirsiniz. Google'ın işlediği satın alma verileriyle ilgili haklarınızı Google hesabınız üzerinden kullanabilirsiniz. İade talepleri Google Play'in iade süreçleriyle yapılır.

Bu metin Türkiye KVKK, AB GDPR, ABD COPPA, Google Play Families ve Apple Kids gereklilikleri kapsamında bilgilendirme amaçlıdır; hukuki tavsiye niteliği taşımaz.

## English

**Last updated:** (release date)  
**App:** Bouncy Zoo  
**Publisher:** Emir Salih Gümrük (KidoLab)  
**Contact:** kidolab.support@gmail.com

Bouncy Zoo is an educational mini-game application designed for children ages 4–8. The games are played without an internet connection.

### Information we collect

We, the publisher, do not collect any personal information. The app does not collect names, email addresses, age, precise geolocation, device identifiers, photos, camera data, or microphone data. It contains no user accounts, authentication, advertisements, analytics, crash reporting, social media integrations, or third-party advertising/tracking SDKs. The app does not send any data to the publisher or to publisher servers (the publisher operates no servers).

### In-app purchase (Bouncy Zoo Plus)

The app offers an optional one-time purchase (Bouncy Zoo Plus) that unlocks additional games. All free games stay free. The purchase screen sits behind a parental check that children cannot pass; characters and games never encourage children to buy.

Purchases are made entirely through Google Play. Payment details (card, billing address, etc.) are processed by Google; the app and the publisher never see them. To verify and restore purchases, the app uses Google's Play Billing Library. This component communicates with Google Play and may send purchase information and diagnostic information to Google. This data is subject to Google's Privacy Policy: https://policies.google.com/privacy. The app holds the internet permission for this communication only; the games do not use it.

Through the Google Play Console, the publisher can see only aggregated and order-level sales information (order number, date, country, amount), which is used solely for accounting, refunds, and legal obligations.

### Information stored on the device

Game progress, high scores, audio preferences, Coloring Book artwork, and the purchase status are stored strictly within the app's local device storage (`user://`). This data is never sent to the publisher or shared with other parties. Uninstalling the app or clearing its storage will delete these local records. The purchase is tied to the Google account and can be recovered with "Restore purchases".

### Children’s privacy (COPPA and Families Policy)

The app does not solicit or collect personal data from children. Purchases can only be made after a parental check and through a Google Play account. Parents are encouraged to use Google Play's purchase authentication settings and Google Family Link controls. If any future update incorporates data-processing features, this policy and store declarations will be revised accordingly.

### Third parties and external links

The only third-party component in the app is Google's Play Billing Library, used for purchases. The app contains no links to external websites. Open-source licenses and attribution addresses are displayed as plain text only and cannot be opened via external links within the app.

### Your rights and contact

If you have any questions regarding this Privacy Policy, please contact Emir Salih Gümrük at kidolab.support@gmail.com. Because the publisher does not process personal data, there is no server-side account to access, rectify, or delete; local records can be cleared directly through your device settings. Rights regarding purchase data processed by Google can be exercised through your Google account. Refunds are handled through Google Play's refund process.

This document serves as an informational policy compliant with Google Play Families, COPPA, and GDPR requirements.
```
