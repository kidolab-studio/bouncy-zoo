# Google Play mağaza sayfası ve formlar — Bouncy Zoo

Play Console'a yapıştırılacak metinler ve formlara verilen cevaplar. Paket: `com.kidolab.bouncyzoo`.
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

    Bouncy Zoo: Çocuk Oyunları 4-8

**Kısa açıklama** (61 / 80 karakter)

    4–8 yaş için internetsiz oynanan neşeli eğitici mini oyunlar.

**Tam açıklama** (2743 / 4000 karakter)

    Bouncy Zoo, küçük çocukların güvenle keşfedebileceği renkli ve sade mini oyunlardan oluşur. Oyunlar internet olmadan oynanır; hesap açma ve kişisel veri toplama yoktur. Ücretsiz oyunların hepsi her zaman ücretsiz kalır. İsteğe bağlı Bouncy Zoo Plus paketi, daha uzun ve zengin oyunları tek seferlik bir ödemeyle açar; satın alma ebeveyn onayının arkasındadır ve Google Play üzerinden yapılır.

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

    Bouncy Zoo Plus ile (isteğe bağlı, tek seferlik satın alma)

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
    - İsteğe bağlı Bouncy Zoo Plus: tek seferlik ödeme, ebeveyn onaylı
    - Büyük dokunma hedefleri
    - Türkçe ve İngilizce arayüz
    - Yerel ilerleme ve Boyama Kitabı galerisi
    - Ebeveynler için korumalı bölüm: Plus, ilerlemeyi sıfırlama, lisanslar ve gizlilik

---

## Mağaza metni — English (en-US)

**App name** (26 / 30 characters)

    Bouncy Zoo: Kids Games 4-8

**Short description** (69 / 80 characters)

    Cheerful educational mini-games for children ages 4–8. Plays offline.

**Full description** (2754 / 4000 characters)

    Bouncy Zoo is a collection of colorful, simple mini-games designed for young children. The games play without an internet connection and there are no accounts or collection of personal data. All free games stay free. The optional Bouncy Zoo Plus pack unlocks longer, richer games with a single one-time payment; the purchase sits behind a parental check and is made through Google Play.

    Children can explore at their own pace using large touch targets, gentle sounds, and friendly shapes. There are no harsh penalties for mistakes: the app encourages trying, discovering, and playing again. Progress and Coloring Book artwork stay on the device.

    Free games and skills

    Feed the Animals — matching and fine motor skills; Coloring Book — creativity, colors, and hand-eye coordination; Ice Cream Maker — ordering, patterns, and following instructions; Fishing — attention, timing, and coordination; Magic Garden — creative exploration and cause and effect; Music Box — listening, rhythm, and animal sounds; Fruit Picking — attention and reaction; Find the Pairs — visual recall and matching; Shadow Match — shape recognition; Build a Road — planning and spatial thinking; Train Tracks — problem solving and sequencing; Big to Small — size comparison; Robot Factory — assembling and patterns; Mole — reaction and attention; Flying Bird — timing and hand-eye coordination; Tower Building — balance and fine motor skills; Addition — counting and early math; Car Race — direction and timing; Jump Jump — rhythm and reaction; Subtraction — early math and comparing quantities; Animal Bath — step-by-step routines and fine motor skills; What Comes Next? — spotting patterns and logic; Jigsaw Puzzle — part-whole thinking and spatial skills; Connect the Dots — number order and hand-eye coordination; Maze — path finding and planning.

    With Bouncy Zoo Plus (optional one-time purchase)

    Animal Doctor — caring for sick animals in steps; Animal Bakery — following a recipe and matching orders; Animal Garage — fixing vehicles and problem solving; Animal Salon — creativity and matching a requested look; Animal Builders — building homes and a town, planning; Animal Mail — sorting by color, shape and number, finding the way; Animal Sports Day — coordination and timing across different sports; Animal Fire Station — choosing the right tool and helping others; Animal Submarine — exploring the sea and helping sea creatures; Animal Detective — searching for clues, attention and reasoning.

    Features

    - No subscriptions
    - Offline play
    - Optional Bouncy Zoo Plus: one-time payment, parent-approved
    - Large touch targets
    - Turkish and English interface
    - Local progress and Coloring Book gallery
    - Protected parents' area: Plus, progress reset, licenses and privacy

---

## Uygulama bilgileri

| Alan | Değer |
| --- | --- |
| Uygulama mı oyun mu | Oyun |
| Kategori | Educational (Eğitici) |
| Ücretli / ücretsiz | Ücretsiz (uygulama içi tek seferlik ürün: Bouncy Zoo Plus, `premium_unlock`; Play, ürün etkin olunca "Uygulama içi satın alma içerir" etiketini kendisi gösterir) |
| İletişim e-postası | (Play Console geliştirici hesabındaki e-posta) |
| Web sitesi | (isteğe bağlı) https://kidolab-studio.github.io/legal/ |
| Gizlilik politikası | https://kidolab-studio.github.io/legal/bouncy-zoo/privacy-policy |

Etiketler (Play'in listesinden en fazla 5): eğitici / educational, çocuklar için, sevimli / cute, çevrimdışı,
basit / casual. Play Console'daki listede birebir karşılıkları seçilir.

---

## Uygulama içeriği formları (Policy → App content)

**Gizlilik politikası:** yukarıdaki adres (metnin kaynağı `PRIVACY_POLICY.md`).

**Uygulama erişimi:** Tüm işlevler özel erişim gerektirmeden kullanılabilir (giriş, hesap yok).

**Reklamlar:** Hayır, uygulamada reklam yok.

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
- Sınırsız internet erişimi: Hayır. (Uygulamada tarayıcı ya da serbest internet erişimi yok; internet izni yalnızca Google Play satın alma kütüphanesi için.)
- Beklenen sonuç: PEGI 3, ESRB Everyone, USK 0 ve eşdeğerleri; derecelendirme değişmez, "Uygulama içi satın alma" etkileşim öğesi eklenir.

**Hedef kitle ve içerik:**
- Hedef yaş grupları: **5 yaş ve altı** ile **6-8 yaş**. (Tasarım 4-8 yaş; Play'in grupları bu ikisini kapsıyor.)
- Çocukların ilgisini çekebilir mi: Evet (zaten çocuklara yönelik).
- Mağaza sayfası doğrudan çocuklar ve aileler için.
- Aileler politikası gereklilikleri: reklam yok, yayıncı veri toplamaz, oyunda tıklanabilir dış bağlantı yok.
  Kullanılan tek dış SDK Google'ın Play Billing Library'si. Satın alma (Bouncy Zoo Plus) ve Lisanslar / gizlilik
  ekranları ebeveyn kapısının arkasında (ana sayfadaki dişli düğme → iki basamaklı işlem sorusu; kilitli premium
  karta dokununca da aynı kapı açılır). Karakterler ve oyunlar satın almayı istemez; açılır pencere ya da hatırlatma yok.

**Veri güvenliği (Data safety):**
- "Veri toplanmıyor" cevabı verilemez: uygulamadaki Play Billing Library veriyi Google'a gönderiyor. Formu
  doldurmadan önce Google Play SDK Dizini'nde (https://play.google.com/sdks) Play Billing Library sayfasındaki veri
  açıklamasına bak ve onu esas al. Beklenen (doğrulanmalı):
  - Finansal bilgiler → **Satın alma geçmişi**: toplanır, paylaşılmaz; amaç: Uygulama işlevselliği; zorunlu.
  - Uygulama bilgileri ve performansı → **Teşhis**: kütüphane gönderiyorsa toplanır; amaç: Analiz / Uygulama işlevselliği.
  - Aktarım sırasında şifreleme: Evet.
  - Kullanıcı verilerin silinmesini isteyebilir mi: yayıncı hiçbir veri tutmaz; Google'ın kendi süreçlerine
    yönlendirilir (gizlilik politikasında yazılı).
- Dayanak: faturalama eklentisi (Play Billing Library 9.1.0) derlemeye `BILLING`, `INTERNET` ve
  `ACCESS_NETWORK_STATE` izinlerini ekler; kütüphane satın almayı doğrulamak için Google ile iletişim kurar ve
  teşhis bilgisi gönderebilir (`com.google.android.datatransport`). Oyunlar ağı kullanmaz, reklam / analiz SDK'sı
  yok, kayıtlar yalnızca cihazda (`user://`) ve buluta yedeklenmiyor (`user_data_backup/allow=false`).

**Haber uygulaması / COVID-19 / Devlet uygulaması / Finans özellikleri / Sağlık:** Hayır / geçerli değil.
