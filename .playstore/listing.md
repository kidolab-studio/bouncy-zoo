# Google Play mağaza sayfası ve formlar — Bouncy Zoo

Play Console'a yapıştırılacak metinler ve formlara verilen cevaplar. Mağaza metinleri kod bloklarında, satır başında boşluk yok; bloğun içini olduğu gibi kopyala. Paket: `com.kidolab.bouncyzoo`.
Varsayılan dil: Türkçe (tr-TR); ek dil: English (en-US).

Bu klasör (`.playstore/`) mağazaya yüklenen her şeyi tutar; `.gdignore` sayesinde oyuna girmez.
Mağaza metni Play Console'da değişince burası da güncellenir.

## Yüklenecek görseller

| Play Console alanı | Dosya | Boyut |
| --- | --- | --- |
| Uygulama simgesi | `.playstore/icon_512.png` | 512×512 |
| Öne çıkan görsel (feature graphic) | `.playstore/feature_graphic_1024x500.png` | 1024×500 |
| Telefon ekran görüntüleri (8) | `.playstore/screenshots/telefon/01_…08_*.png` | 1920×1080 |
| 7" tablet ekran görüntüleri (8) | `.playstore/screenshots/tablet/01_…08_*.png` | 1920×1200 |
| 10" tablet ekran görüntüleri (8) | `.playstore/screenshots/tablet/01_…08_*.png` (aynı set) | 1920×1200 |

- Simgeyi ve öne çıkan görseli `python ortak/simge/simge_uret.py` üretir.
- Görüntülerde dile bağlı yazı yok; aynı set Türkçe ve İngilizce sayfada kullanılır.
- Sekiz görüntünün beşi ücretsiz, üçü Bouncy Zoo Plus oyunu (02 Hayvan Doktoru, 04 Hayvan İtfaiyesi, 06 Tamirhane);
  tam açıklama Plus'ın isteğe bağlı satın alma olduğunu söyler.
- Ekran görüntülerini yeniden üretmek için (proje kökünden, pencereli; monitör o boyutu almalı):

      godot --path . --fixed-fps 60 -s res://ortak/testler/magaza_ekranlari.gd                                                 # telefon
      godot --path . --fixed-fps 60 -s res://ortak/testler/magaza_ekranlari.gd -- res://.playstore/screenshots/tablet 1920x1200   # tablet

---

## Mağaza metni — Türkçe (tr-TR)

**Uygulama adı** (30 / 30 karakter)

```text
Bouncy Zoo: Çocuk Oyunları 4-8
```

**Kısa açıklama** (61 / 80 karakter)

```text
4–8 yaş için internetsiz oynanan neşeli eğitici mini oyunlar.
```

**Tam açıklama** (3024 / 4000 karakter)

```text
Bouncy Zoo, küçük çocukların güvenle keşfedebileceği renkli ve sade mini oyunlardan oluşur. Oyunlar internet olmadan oynanır; hesap açma yoktur. Ücretsiz oyunların hepsi her zaman ücretsiz kalır. Ücretsiz sürümde, yalnızca bir oyundan oyun listesine dönerken ara sıra çocuklara uygun, kişiselleştirilmemiş reklamlar gösterilir; oyun sırasında reklam yoktur. İsteğe bağlı Bouncy Zoo Plus paketi, daha uzun ve zengin oyunları tek seferlik bir ödemeyle açar ve reklamları kaldırır; satın alma ebeveyn onayının arkasındadır ve Google Play üzerinden yapılır.

Çocuklar büyük dokunma alanları, yumuşak sesler ve sevimli şekillerle kendi hızlarında oynar. Yanlış cevaplarda ceza yoktur; denemek, keşfetmek ve tekrar oynamak teşvik edilir. İlerleme ve Boyama Kitabı eserleri yalnızca cihazda saklanır.

Ücretsiz oyunlar ve geliştirilen beceriler

Hayvanları Besle — Eşleştirme, ince motor becerileri
Boyama Kitabı — Yaratıcılık, renk ve el-göz koordinasyonu
Dondurmacı — Sıralama, örüntü ve yönerge takibi
Balık Tutma — Dikkat, zamanlama ve koordinasyon
Sihirli Bahçe — Yaratıcı keşif ve neden-sonuç
Müzik Kutusu — Dinleme, ritim ve hayvan seslerini keşfetme
Meyve Topla — Dikkat, tepki ve koordinasyon
Hafıza — Görsel hafıza ve eşleştirme
Gölge Eşleştirme — Şekil tanıma ve eşleştirme
Yol Yap — Planlama ve mekânsal düşünme
Tren Rayı — Problem çözme ve sıralama
Büyükten Küçüğe — Boyut karşılaştırma ve sıralama
Robot Fabrikası — Parça birleştirme ve örüntü
Köstebek — Tepki ve dikkat
Uçan Kuş — Zamanlama ve el-göz koordinasyonu
Kule Yapma — Denge, sıra ve ince motor becerileri
Toplama — Sayma ve erken matematik
Araba Yarışı — Yön, zamanlama ve koordinasyon
Zıpla Zıpla — Ritim ve tepki
Çıkarma — Erken matematik ve miktar karşılaştırma
Hayvan Banyosu — Sıralı adımlar ve ince motor becerileri
Sıradaki Ne? — Örüntü bulma ve mantık
Yapboz — Parça-bütün ilişkisi ve mekânsal düşünme
Noktaları Birleştir — Sayı sırası ve el-göz koordinasyonu
Labirent — Yol bulma ve planlama

Bouncy Zoo Plus ile (isteğe bağlı, tek seferlik satın alma; Plus sahipleri reklam görmez)

Hayvan Doktoru — Hasta hayvanlara bakım, sıralı adımlar
Hayvan Pastanesi — Tarifi adım adım izleme ve siparişe göre seçim
Tamirhane — Araç onarma ve problem çözme
Hayvan Kuaförü — Yaratıcılık ve siparişe uygun görünüm
Hayvan İnşaatçıları — Ev ve kasaba kurma, planlama
Hayvan Postacısı — Renge, şekle ve sayıya göre ayırma, yol bulma
Hayvan Spor Şenliği — Farklı spor dallarında koordinasyon ve zamanlama
Hayvan İtfaiyesi — Doğru aleti seçme ve yardım etme
Hayvan Denizaltısı — Deniz keşfi ve deniz canlılarına yardım
Hayvan Dedektifi — İpucu arama, dikkat ve mantık yürütme

Özellikler

- Abonelik yok
- İnternetsiz oynanış
- İsteğe bağlı Bouncy Zoo Plus: tek seferlik ödeme, ebeveyn onaylı, reklamsız
- Oyun sırasında reklam yok; reklamlar çocuklara uygun ve kişiselleştirilmemiş
- Büyük dokunma hedefleri
- Türkçe ve İngilizce arayüz
- Yerel ilerleme ve Boyama Kitabı galerisi
- Ebeveynler için korumalı bölüm: Plus, ilerlemeyi sıfırlama, lisanslar ve gizlilik
```

---

## Mağaza metni — English (en-US)

**App name** (26 / 30 characters)

```text
Bouncy Zoo: Kids Games 4-8
```

**Short description** (69 / 80 characters)

```text
Cheerful educational mini-games for children ages 4–8. Plays offline.
```

**Full description** (3006 / 4000 characters)

```text
Bouncy Zoo is a collection of colorful, simple mini-games designed for young children. The games play without an internet connection and there are no accounts. All free games stay free. The free version occasionally shows child-appropriate, non-personalized ads, only when returning from a game to the game list; there are no ads during gameplay. The optional Bouncy Zoo Plus pack unlocks longer, richer games with a single one-time payment and removes ads; the purchase sits behind a parental check and is made through Google Play.

Children can explore at their own pace using large touch targets, gentle sounds, and friendly shapes. There are no harsh penalties for mistakes: the app encourages trying, discovering, and playing again. Progress and Coloring Book artwork stay on the device.

Free games and skills

Feed the Animals — matching and fine motor skills; Coloring Book — creativity, colors, and hand-eye coordination; Ice Cream Maker — ordering, patterns, and following instructions; Fishing — attention, timing, and coordination; Magic Garden — creative exploration and cause and effect; Music Box — listening, rhythm, and animal sounds; Fruit Picking — attention and reaction; Find the Pairs — visual recall and matching; Shadow Match — shape recognition; Build a Road — planning and spatial thinking; Train Tracks — problem solving and sequencing; Big to Small — size comparison; Robot Factory — assembling and patterns; Mole — reaction and attention; Flying Bird — timing and hand-eye coordination; Tower Building — balance and fine motor skills; Addition — counting and early math; Car Race — direction and timing; Jump Jump — rhythm and reaction; Subtraction — early math and comparing quantities; Animal Bath — step-by-step routines and fine motor skills; What Comes Next? — spotting patterns and logic; Jigsaw Puzzle — part-whole thinking and spatial skills; Connect the Dots — number order and hand-eye coordination; Maze — path finding and planning.

With Bouncy Zoo Plus (optional one-time purchase; Plus owners see no ads)

Animal Doctor — caring for sick animals in steps; Animal Bakery — following a recipe and matching orders; Animal Garage — fixing vehicles and problem solving; Animal Salon — creativity and matching a requested look; Animal Builders — building homes and a town, planning; Animal Mail — sorting by color, shape and number, finding the way; Animal Sports Day — coordination and timing across different sports; Animal Fire Station — choosing the right tool and helping others; Animal Submarine — exploring the sea and helping sea creatures; Animal Detective — searching for clues, attention and reasoning.

Features

- No subscriptions
- Offline play
- Optional Bouncy Zoo Plus: one-time payment, parent-approved, ad-free
- No ads during gameplay; ads are child-appropriate and non-personalized
- Large touch targets
- Turkish and English interface
- Local progress and Coloring Book gallery
- Protected parents' area: Plus, progress reset, licenses and privacy
```

---

## Uygulama bilgileri

| Alan | Değer |
| --- | --- |
| Uygulama mı oyun mu | Oyun |
| Kategori | Educational (Eğitici) |
| Ücretli / ücretsiz | Ücretsiz (uygulama içi tek seferlik ürün: Bouncy Zoo Plus, `premium_unlock`; Play, ürün etkin olunca "Uygulama içi satın alma içerir" etiketini kendisi gösterir) |
| İletişim e-postası | (Play Console geliştirici hesabındaki e-posta) |
| Web sitesi | https://kidolab-studio.github.io (AdMob `app-ads.txt` dosyasını bu alan adının kökünde arar: https://kidolab-studio.github.io/app-ads.txt) |
| Gizlilik politikası | https://kidolab-studio.github.io/legal/bouncy-zoo/privacy-policy |

Etiketler (Play'in listesinden en fazla 5): eğitici / educational, çocuklar için, sevimli / cute, çevrimdışı,
basit / casual. Play Console'daki listede birebir karşılıkları seçilir.

---

## Uygulama içeriği formları (Policy → App content)

**Gizlilik politikası:** yukarıdaki adres (metnin kaynağı `PRIVACY_POLICY.md`).

**Uygulama erişimi:** Tüm işlevler özel erişim gerektirmeden kullanılabilir (giriş, hesap yok).

**Reklamlar:** **Evet** (ücretsiz sürümde Google AdMob ara reklamı; mağazada "Reklam içerir" etiketi çıkar).

**Reklam kimliği (Advertising ID):** Uygulama reklam kimliğini **kullanmıyor**. Derlenmiş manifest'te `com.google.android.gms.permission.AD_ID` yok (`addons/android_izinleri/` kaldırır; 26 Aralık 2026, kod 7'de bakıldı). Hedef kitlede çocuklar olduğu için Play zaten reklam kimliğinin kullanılmamasını istiyor.

**İçerik derecelendirmesi (IARC anketi):**
- Kategori: Oyun.
- Şiddet, kan, korku: Hayır.
- Cinsellik, çıplaklık: Hayır.
- Kaba dil: Hayır.
- Uyuşturucu, alkol, tütün: Hayır.
- Kumar ya da kumar benzeri (simüle kumar): Hayır. (Oyundaki yıldızlar oyun içinde kazanılır, gerçek parayla ilgisi yok.)
- Kullanıcılar arası iletişim / içerik paylaşımı: Hayır.
- Konum paylaşımı: Hayır.
- Dijital ürün satın alma: **Evet** (Bouncy Zoo Plus, tek seferlik).
- Sınırsız internet erişimi: Hayır. (Uygulamada tarayıcı ya da serbest internet erişimi yok; internet izni yalnızca Google Play satın alma kütüphanesi ve AdMob reklam kütüphanesi için.)
- Reklamla ilgili bir soru gelirse: uygulamada çocuklara uygun (G), kişiselleştirilmemiş ara reklam var; derecelendirme değişmemeli.
- Beklenen sonuç: PEGI 3, ESRB Everyone, USK 0 ve eşdeğerleri; derecelendirme değişmez, "Uygulama içi satın alma" etkileşim öğesi eklenir.

**Hedef kitle ve içerik:**
- Hedef yaş grupları: **5 yaş ve altı** ile **6-8 yaş**. (Tasarım 4-8 yaş; Play'in grupları bu ikisini kapsıyor.)
- Çocukların ilgisini çekebilir mi: Evet (zaten çocuklara yönelik).
- Mağaza sayfası doğrudan çocuklar ve aileler için.
- Aileler politikası gereklilikleri: yayıncı veri toplamaz, uygulamanın kendi ekranlarında tıklanabilir dış bağlantı yok.
  Dış SDK'lar: Google Play Billing Library ve Google Mobile Ads SDK (`play-services-ads` 24.9.0; Aileler sertifikalı reklam
  SDK'ları listesinde "Google AdMob, 19.0.0 or later").
- Reklam soruları: yalnızca Aileler sertifikalı SDK (AdMob); her istek çocuklara yönelik işlem (TFCD) işaretli; en yüksek
  reklam içerik derecesi G (kodda ve AdMob hesabında); kişiselleştirilmiş reklam ve yeniden pazarlama yok; reklam kimliği
  yok. Yerleşim: yalnızca oyundan menüye dönüşte ara reklam, en fazla 3 dakikada bir, açılıştan sonraki ilk 3 dakikada
  yok; oyun sırasında, açılışta, ebeveyn ekranlarında yok; banner ve ödüllü reklam yok; kapatma düğmesi AdMob'un.
  Plus sahiplerine reklam yok. Satın alma (Bouncy Zoo Plus) ve Lisanslar / gizlilik
  ekranları ebeveyn kapısının arkasında (ana sayfadaki "Ebeveynler" düğmesi → iki basamaklı işlem sorusu; kilitli premium
  karta ya da oyun listesinin üst çubuğundaki Plus düğmesine dokununca da aynı kapı açılır). Karakterler ve oyunlar satın almayı istemez; açılır pencere ya da hatırlatma yok.

**Veri güvenliği (Data safety):**
- "Veri toplanmıyor" cevabı verilemez: uygulamadaki Play Billing Library ve Google Mobile Ads SDK veriyi Google'a gönderiyor.
- **Google Mobile Ads SDK** (Google'ın açıklaması: https://developers.google.com/admob/android/privacy/play-data-disclosure,
  26 Aralık 2026'da okundu; formu doldurmadan önce yeniden bak). Dört tür, hepsi **toplanır ve paylaşılır**, zorunlu
  (isteğe bağlı değil), amaçlar: **Reklam veya pazarlama, Analiz, Dolandırıcılığı önleme / güvenlik ve uyumluluk**:
  - Konum → **Yaklaşık konum** (IP adresinden).
  - Uygulama etkinliği → **Uygulama etkileşimleri** (reklam gösterimi / tıklama).
  - Uygulama bilgileri ve performansı → **Teşhis**.
  - **Cihaz veya diğer kimlikler** (App Set ID; reklam kimliği gönderilmez).
- Play Billing Library (aşağıdaki maddeler aynen kalır): Formu
  doldurmadan önce Google Play SDK Dizini'nde (https://play.google.com/sdks) Play Billing Library sayfasındaki veri
  açıklamasına bak ve onu esas al. Beklenen (doğrulanmalı):
  - Finansal bilgiler → **Satın alma geçmişi**: toplanır, paylaşılmaz; amaç: Uygulama işlevselliği; zorunlu.
  - Uygulama bilgileri ve performansı → **Teşhis**: kütüphane gönderiyorsa toplanır; amaç: Analiz / Uygulama işlevselliği.
  - Aktarım sırasında şifreleme: Evet.
  - Kullanıcı verilerin silinmesini isteyebilir mi: yayıncı hiçbir veri tutmaz; Google'ın kendi süreçlerine
    yönlendirilir (gizlilik politikasında yazılı).
- Dayanak: faturalama eklentisi (Play Billing Library 9.1.0) derlemeye `BILLING`, `INTERNET` ve
  `ACCESS_NETWORK_STATE` izinlerini ekler; kütüphane satın almayı doğrulamak için Google ile iletişim kurar ve
  teşhis bilgisi gönderebilir (`com.google.android.datatransport`). AdMob eklentisi (godot-admob 7.0) derlemeye Google Mobile
  Ads SDK'sını ekler (izinler: `INTERNET`, `ACCESS_NETWORK_STATE`, `WAKE_LOCK`, `FOREGROUND_SERVICE`; AD_ID ve ADSERVICES
  izinleri kaldırılır). Oyunlar ağı kullanmaz, analiz SDK'sı yok, kayıtlar yalnızca cihazda (`user://`) ve buluta yedeklenmiyor (`user_data_backup/allow=false`).

**Haber uygulaması / COVID-19 / Devlet uygulaması / Finans özellikleri / Sağlık:** Hayır / geçerli değil.
