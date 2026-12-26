# Yol Haritası

Bitmiş planlar (premium oyunların tasarımları, satın alma altyapısı) silindi; ayrıntıları git geçmişinde, 14 Aralık 2026 öncesi `ROADMAP.md`'de.

## Sıralama

**Karar (14 Aralık 2026): önce uygulama içi satın alma (Bouncy Zoo Plus), reklamlar bir sonraki sürümde.**

1. **Premium yayını** (aşağıda). Plus satışları birkaç hafta izlenir.
2. **Reklamlar** (en altta), ayrı bir sürümle.

Neden:

- Satın alma neredeyse hazır (kalan iş Play Console'da); reklamda hesap, eklenti, app-ads.txt, metinler ve formların hepsi yapılacak.
- Aynı sürümde tek büyük değişiklik: izinler, gizlilik politikası, Veri güvenliği ve Aileler beyanları iki kez ama ayrı ayrı değişir; inceleme reddederse sebep belli olur, biri diğerini bekletmez.
- Plus'ın satış oranı reklamsız ölçülür; reklamın etkisi sonra karşılaştırılır.
- Çocuklara yalnızca kişiselleştirilmemiş reklam gösterilebildiği için reklam geliri düşüktür; birkaç hafta gecikmek az şey kaybettirir.

Bu sıralamanın sonuçları:

- **Plus sahipleri hiç reklam görmez** (karar). Bugün Plus alan biri, reklamlar gelince de reklam görmez.
- **Premium sürümünün mağaza metinlerinde "reklamsız" vurgusu yok** (`.playstore/listing.md`). Birkaç ay sonra reklam gelecekken "reklamsız" diye indiren ebeveyn aldatılmış hisseder. Reklamlar gelince Plus açıklamasına "Plus sahipleri reklam görmez" maddesi eklenir. Gizlilik politikası bugünkü durumu anlatır (reklam yok), reklamlı sürümde yeniden yazılır.

## Premium yayını (kalan işler)

**Durum:** 10 premium oyun ve satın alma altyapısı kodda hazır: Bouncy Zoo Plus, tek seferlik kalıcı ürün `premium_unlock` (`ortak/premium.gd`, `EbeveynKapisi`, kilitli kart, `ana_menu/plus_ekrani.gd`). Kural: şu an ücretsiz olan hiçbir oyun sonradan kilitlenmez.

**Play Console** (sahibi **emirsalihgmrk**; lisans test kullanıcıları eklendi)

- [x] Fiyat kararı (Türkiye: 179,99 TL). Fiyat koda girmez, Play Console'da verilir.
- [x] Faturalama eklentili sürümü **dahili teste** yükle. FATURALANDIRMA (`com.android.vending.BILLING`) izinli bir sürüm yüklenmeden tek seferlik ürün oluşturulamıyor.
- [x] Para kazanın → Ürünler → **Tek seferlik ürünler**: ürün kimliği tam olarak `premium_unlock` (`ortak/premium.gd`, `URUN`), ad, açıklama, fiyat ve bölgesel fiyatlar; ürünü etkinleştir. (13 Aralık 2026: telefonda dahili test sürümüyle satın alma başarılı, premium oyunlar açıldı. Ödemeden sonra Google Play'in "Something went wrong … Play Points" mesajı Play Points'le ilgilidir, satın almayla değil; test satın almalarında görülebilir.)
- Aile Kitaplığı yok: Google Play tek seferlik ürünleri (uygulama içi satın almaları) Aile Kitaplığı'yla paylaşmıyor (14 Aralık 2026, Play Console). Plus ekranından ve mağaza metinlerinden bu söz kaldırıldı.
- [x] Kapalı test: lisans test kullanıcılarıyla satın alma, iade, geri yükleme, çevrimdışı açılış ve cihaz değiştirme. (14 Aralık 2026: hepsi beklendiği gibi. Uygulama kaldırılıp kurulunca Plus "Geri yükle"ye basmadan açılır, çünkü açılışta satın almalar sorgulanır; düğme yalnızca yedek.)
- [x] Ürünün Türkçe adı ve açıklaması (Play Console → ürün → Çevirileri yönet → tr-TR); diğer ülkeler İngilizce (varsayılan) görür.
- [x] (İsteğe bağlı) Ödeme profiline telefon numarası.
- [ ] İlk ödemeden önce Türkiye vergisi için mali müşavirle görüş (şirketsiz geliştirici: GVK 20/B istisnası, özel banka hesabı ve stopaj; sınır ve oranlar her yıl değişir). Google bakiyeyi her ay kendiliğinden öder; ilk ödeme bir hesaba geçmeden önce Play Console → Ayarlar → Ödeme profili'ndeki banka hesabına bak (normal hesap kayıtlıysa müşavirle konuşana kadar değiştir ya da kaldır).

**Hazır olanlar** (15 Aralık 2026): repodaki metinler (`PRIVACY_POLICY.md`, `.playstore/listing.md`, uygulama içi özet `ana_menu/lisans_metinleri.gd`, `CHANGELOG.md`), gizlilik sayfası PR'ı (`kidolab-studio/legal` #2, açık bekliyor), mağaza ekran görüntüleri (`.playstore/screenshots/`, 5 ücretsiz + 3 Plus oyunu; 15 Aralık'ta kenar yumuşatma ve diş düzeltmesinden sonra yeniden çekildi), satın alma kod 5 derlemesiyle test edildi (faturalama kodu o günden beri değişmedi).

**Yayından önce**

- [x] Sürüm kodu 6 (`export_presets.cfg`). Kod 5'ten sonra bütün görseller kayıplı WebP'ye, kısa sesler QOA'ya geçti ve 2D MSAA 4x açıldı; bunlar telefonda hiç denenmedi.
- [x] AAB'yi (kod 6, `Desktop/Bouncy Zoo.aab`) Play Console → Test et ve yayınla → **Dahili test** → Yeni sürüm oluştur → yükle → Kaydet ve yayınla. Eski sürüm silinmez; yeni sürüm onun yerine geçer.
- [x] (16 Aralık 2026: telefonda denendi, sorun yok.) Telefonda dahili test sürümünü güncelle (Play Store → Bouncy Zoo → Güncelle; birkaç dakika sürebilir). Satın almayı yeniden deneme. Bak: sesler çalıyor mu (müzik, efektler, döngüler: Hayvan Banyosu duşu, Araba Yarışı motoru), görseller net mi, oyunlar akıcı mı (MSAA en çok eski telefonu yavaşlatır: Araba Yarışı, Uçan Kuş, Sihirli Bahçe), bir Plus oyunu açılıyor mu.
- [x] Mağaza görüntüleri yeniden çekildi (telefon ve tablet).
- [x] "Bu sürümdeki yenilikler" metni güncellendi (aşağıda).

**Yayın günü** (uygulama dışındaki yerler premium'un üretime çıktığı **aynı gün**, bu sırayla değişir)

1. [x] **Gizlilik sayfası:** `kidolab-studio/legal` PR #2 16 Aralık 2026'da birleştirildi (sayfada ve `PRIVACY_POLICY.md`'de tarih 16 Aralık 2026). Adres: https://kidolab-studio.github.io/legal/bouncy-zoo/privacy-policy ("Uygulama İçi Satın Alma" bölümü). Play Console'daki gizlilik adresi aynı kalır.
2. [x] **Ürün çevirisi:** Para kazanın → Ürünler → Tek seferlik ürünler → `premium_unlock` → Çevirileri yönet → Türkçe (tr-TR): ad "Bouncy Zoo Plus", açıklama "Hayvan Doktoru, Hayvan Pastanesi ve Hayvan Dedektifi dahil 10 yeni ve daha uzun oyunu açar. Abonelik yok, tek seferlik ödeme. Ücretsiz oyunların hepsi ücretsiz kalır." (yukarıdaki maddeyle aynı iş; yapıldıysa atla).
3. [x] **Mağaza sayfası:** Büyüme → Mağaza varlığı → Ana mağaza girişi:
   - Türkçe (varsayılan): kısa ve tam açıklama `.playstore/listing.md`'den.
   - Çeviriler → English (en-US): aynısı İngilizce metinlerle.
   - Telefon ekran görüntüleri: eski 8'i sil, `.playstore/screenshots/telefon/01…08` sırayla.
   - 7" ve 10" tablet ekran görüntüleri: ikisine de `.playstore/screenshots/tablet/01…08`.
   - Kaydet.
4. [x] **Formlar** (Politika → Uygulama içeriği; cevaplar `.playstore/listing.md` "Uygulama içeriği formları"):
   - İçerik derecelendirmesi: anketi düzenle, "Dijital ürün satın alma" → **Evet**, öteki cevaplar aynı; gönder. Derecelendirme değişmemeli (PEGI 3 vb.).
   - Veri güvenliği: önce Google Play SDK Dizini'nde (https://play.google.com/sdks) Play Billing Library sayfasındaki veri açıklamasına bak. "Veri topluyor mu" → **Evet**; aksi yazmıyorsa Finansal bilgiler → Satın alma geçmişi (toplanır, paylaşılmaz, Uygulama işlevselliği), kütüphane gönderiyorsa Uygulama bilgileri ve performansı → Teşhis; aktarımda şifreleme → Evet.
   - Hedef kitle ve içerik: yaş grupları aynı; satın alma sorulursa: ebeveyn kapısının arkasında, karakterler satın almaya yönlendirmez.
   - Reklamlar: **Hayır** kalır.
5. [x] **Üretim sürümü:** (Aralık 2026 ortası: premium üretimde; 26 Aralık itibarıyla yaklaşık 2 haftadır yayında.) Test et ve yayınla → Dahili test → son sürüm → **Sürümü tanıt → Üretim** (AAB yeniden yüklenmez). "Bu sürümdeki yenilikler" alanına aşağıdaki metinler; **kademeli yayın %20**; incelemeye gönder.
6. [x] **Sonrası:** (Kademeli yayın %100, 15 Aralık 2026 sürümü kod 6; CHANGELOG başlığı 26 Aralık 2026.) inceleme genelde birkaç gün sürer; "Uygulama içi satın alma içerir" etiketini Play kendisi gösterir. Birkaç gün sorun çıkmazsa kademeli yayını %100'e çıkar. `CHANGELOG.md`'de "Yayınlanmamış" başlığını `## 1.2 (kod N) — <tarih>` yap, üstüne boş "Yayınlanmamış" aç; bu bölümün maddelerini işaretle.

"Bu sürümdeki yenilikler" (15 Aralık 2026; yeni değişiklikler eklenirse güncelle, dil başına en fazla 500 karakter):

tr-TR (465 karakter)

	Yeni ana sayfa ve 5 yeni oyun: Hayvan Banyosu, Sıradaki Ne?, Yapboz, Noktaları Birleştir ve Labirent! Toplama, Çıkarma, Büyükten Küçüğe, Hayvanları Besle ve Gölge Eşleştirme'ye sonsuz mod geldi. Yeni: isteğe bağlı Bouncy Zoo Plus, tek seferlik ödemeyle 10 yeni ve daha uzun oyun açar (Hayvan Doktoru, Hayvan İtfaiyesi, Tamirhane ve daha fazlası). Ücretsiz oyunların hepsi ücretsiz kalır; satın alma ebeveyn onayının arkasındadır. İndirme boyutu da üçte bir küçüldü.

en-US (460 karakter)

	A new home screen and 5 new games: Animal Bath, What Comes Next?, Jigsaw Puzzle, Connect the Dots and Maze! Addition, Subtraction, Big to Small, Feed the Animals and Shadow Match now have an endless mode. New: the optional Bouncy Zoo Plus unlocks 10 new, longer games with a one-time payment (Animal Doctor, Animal Fire Station, Animal Garage and more). All free games stay free; the purchase sits behind a parental check. The download is also a third smaller.

**Yayın engeli kalktı:** `python lisans_denetle.py` yalnızca repodaki eski "satın alma yok / internete bağlanılmaz" ifadelerini arar; metinler değiştiği için artık "YAYIN ENGELİ" vermez. Bu yüzden yukarıdaki 1-4. adımlar bitmeden üretime sürüm gönderme (dahili test serbest).

## Diğer oyunlarımız kartı (çapraz tanıtım)

**Durum:** plan (14 Aralık 2026), kod yok. Sahibi: **emirsalihgmrk**. Menü ortak dosya olduğu için mem1nce'ye haber verilir.

**Amaç:** Kidolab'ın diğer oyunlarını (Pizzatopia, Taktuk Köy ve sonra gelecekler) Bouncy Zoo oynayan ailelere tanıtıp indirmeleri artırmak.

**Karar verilenler**

- Her oyun için ayrı kart yapılmaz. Tek bir **"Diğer oyunlarımız"** kartı Kidolab'ın Play Store **geliştirici sayfasını** açar. Yeni bir oyun yayınlanınca koda dokunmak gerekmez.
- Kart çocuğun gördüğü menüde, yalnızca **"Hepsi" sekmesinin en sonunda** (kilitli premium kartlardan sonra) durur. Ebeveyn menüye baktığında görür.
- **Kartta belirgin bir mağaza / dış bağlantı simgesi** olur, oyun kartı olmadığı anlaşılsın. Simge kendi çizimimizdir, Google Play logosu kullanılmaz (marka kuralları, `LISANSLAR.md`).
- **Dokununca önce `EbeveynKapisi` açılır**, geçilince mağaza açılır (kilitli premium kartlardaki akışın aynısı). Kapısız sürüm düşünüldü, yapılmadı:
  - indirme kararını zaten ebeveyn verir; mağazaya düşen 4–8 yaşındaki çocuk çoğu zaman bir şey indirmez;
  - çocuğun kazara uygulamadan çıkması ebeveyn şikayetine ve düşük puanlı yorumlara yol açar;
  - Aileler politikası, çocuk ekranındaki tanıtım ve dış bağlantıların oyun içeriğinden ayrılmasını ve çocuğun kazara yönlenmemesini ister; Play'in "Öğretmen Onaylı" değerlendirmesi de dış bağlantıların ebeveyn kapısının arkasında olmasına bakar.

**Teknik**

- Kart `OYUNLAR`'a eklenmez (menü ve ortak testler `OYUNLAR[i]` ile `_kartlar[i]`'nin aynı sırada olduğunu varsayar ve her kaydı oyun olarak açar). Kart `ana_menu/ana_menu.gd`'de listenin sonuna ayrıca eklenir. Adres `oyun_listesi.gd`'de tek bir sabittir (ör. `DIGER_OYUNLAR_ADRESI`).
- Açma: kapı geçilince `OS.shell_open("https://play.google.com/store/apps/dev?id=<geliştirici kimliği>")`. Android'de Play Store uygulamasında açılır. Testlerde gerçekten açılmaz (sahte mod ya da sinyal).
- Kart görseli: `ana_menu/svg_uret.py`'ye kart fonksiyonu (iki oyunun simgeleri varsa onlar, yoksa yalnızca mağaza simgesi), mağaza simgesi rozet olarak `oyun_karti.gd`'de.
- Çeviri: "Diğer oyunlarımız" / "More of our games" (`ortak/ceviri/ceviriler.csv`).
- `lisans_denetle.py`: `shell_open` için dar istisna, yalnızca bu kartı açan dosya için (faturalama eklentisindeki `ortak/premium.gd` istisnası gibi). Başka yerde yine hata verir.
- Testler: `ana_menu/testler/menu_testi.gd` (kart yalnızca "Hepsi"de, en sonda; dokununca oyun açılmaz, kapı açılır; kapı kapanınca menüye dönülür), `ortak/testler/ekran_uyumu_testi.gd` (7 oran).

**Metin ve mağaza** (kartın yayınlandığı sürümde)

- `.playstore/listing.md`: "oyunda tıklanabilir dış bağlantı yok" maddesi "yalnızca ebeveyn kapısının arkasında, kendi uygulamalarımızın mağaza sayfasına bağlantı" olur.
- Play Console Aileler formu ve "Reklam içeriyor" beyanı: Google kendi uygulamalarının tanıtımını da reklam sayar. Beyan, reklam planıyla birlikte zaten "Evet" olacak.
- Gizlilik politikası ve `ana_menu/lisans_metinleri.gd` özetine bu bağlantı eklenir.
- `CHANGELOG.md`'ye TR + EN madde.

**Bağımlılık:** Reklam planı (bir sonraki bölüm). Kart reklamlardan önce yayınlanırsa yukarıdaki metin güncellemeleri tek başına yapılır.

**Açık sorular**

- Kidolab geliştirici sayfasının adresi (`play.google.com/store/apps/dev?id=...`).
- Kart görselinde Pizzatopia ve Taktuk Köy'ün simgeleri olacak mı (dosyaları gerekir)?
- Kart reklam planından önce mi, onunla birlikte mi yayınlanacak?

## Reklamlar

**Durum:** plan (14 Aralık 2026; kalan adımlar 17 Aralık 2026'da yazıldı, aşağıda "Kalan adımlar"), kod yok. `app-ads.txt` hazır (`kidolab-studio.github.io` deposu). Reklam ekleme kararı verildi; premium yayınından **sonraki** sürümde çıkar ("Sıralama"). Ağ: **AdMob**, **emirsalihgmrk**'in AdMob hesabıyla (onaylı hesap; içinde başka bir oyun da var). Yerleşim ve sıklık kararı verildi (26 Aralık 2026, "Yerleşim"). Play Console: **emirsalihgmrk**. Menü, `SahneGecis` ve gizlilik metinleri ortak olduğu için mem1nce'ye haber verilir.

**Amaç:** Ücretsiz oyunlardan da gelir almak. Bugün Bouncy Zoo reklamsız; mağaza metinleri, gizlilik politikası ve Play Console beyanları buna göre yazıldı. Hepsi bu planla değişir.

**Aileler politikası (en kritik bölüm)** — hedef kitlede çocuklar olduğu için:

- Yalnızca **Families Self-Certified Ads SDK** listesindeki bir reklam SDK'sı kullanılır (öneri: **AdMob**, listede). Bu liste ve kurallar değişebilir; uygulamaya başlamadan önce Google'ın güncel Aileler politikası ve sertifikalı SDK listesi yeniden okunur.
- **Kişiselleştirilmiş reklam ve yeniden pazarlama yok**: AdMob'da çocuklara yönelik işlem (`tagForChildDirectedTreatment`) açık, en yüksek reklam içerik derecesi **G**.
- **Reklam kimliği (AAID) gönderilmez**: SDK'nın manifest'e eklediği `com.google.android.gms.permission.AD_ID` izni derlenmiş manifest'ten kontrol edilir, varsa kaldırılır.
- AB / Birleşik Krallık için **onay ekranı** (Google'ın UMP SDK'sı) gerekip gerekmediği çocuklara yönelik işlemle birlikte kontrol edilir.
- Reklam oyun içeriğinden açıkça ayrılır: oyunun içinde, oyun kartı ya da karakter gibi görünen reklam yok; karakterler reklamı övmez.
- Ödüllü reklam ("reklam izle, ödül al") **yok**: çocuğu reklam izlemeye yönlendirir.

**Yerleşim** (karar: 26 Aralık 2026)

- **Oyun sırasında reklam yok.** Çocuk bir bölümün ortasında kesilmez.
- Tam ekran reklam (interstitial) yalnızca **doğal aralarda**: bir oyundan ana menüye dönerken, `SahneGecis` perdesi kapalıyken. Uygulama açılışında, ana sayfada, ebeveyn panelinde, satın alma akışında ve `OyunBitti` kutlamasının ortasında yok.
- **Sıklık sınırı** (karar): en fazla **3 dakikada bir**; uygulama açıldıktan sonraki **ilk 3 dakikada hiç**. Süre dolsa da reklam yalnızca bir sonraki menüye dönüşte ve önceden yüklenmişse çıkar. Her menüye dönüşte reklam düşünüldü, seçilmedi: oyunlar 1-2 dakika sürdüğü için saatte 20-30 reklam olur (Aileler politikası, kazara tıklama, puan riski; kişiselleştirilmemiş reklamda ek gelir az). Ayarlar tek bir yerde (`ortak/reklam.gd` sabitleri); yayından sonra AdMob raporlarına ve yorumlara göre değişebilir.
- Banner varsayılan olarak yok: menüde sürekli duran banner, çocuğun kazara dokunacağı en olası yer ve geçersiz tıklama (AdMob hesap uyarısı) riski taşır.
- **Bouncy Zoo Plus alınmışsa hiç reklam gösterilmez** (`Premium.acik_mi()`; karar verildi, "Sıralama"). Plus ekranına ve mağazadaki Plus açıklamasına "reklamsız" maddesi eklenir; paketin değerini artırır.

**Teknik**

- Yeni ortak dosya `ortak/reklam.gd` (autoload `Reklam`): `hazirla()`, `ara_reklam_goster(bitince: Callable)`, sıklık sayacı, Plus kontrolü, `deneme_kapali` (testlerde ve bilgisayarda reklam yok; debug derlemede yalnızca AdMob test reklam kimlikleri).
- Reklam gösterilirken `SesYoneticisi` müziği durur, dokunmalar alttaki sahneye gitmez; reklam yüklenemezse ya da internet yoksa geçiş beklemeden devam eder (oyunlar internetsiz oynanmaya devam eder).
- Godot 4 için AdMob eklentisi (Android eklentisi v2 biçiminde, ör. MIT lisanslı topluluk eklentisi `addons/` altına). Lisansı ve sürümü faturalama eklentisi gibi incelenir; `lisans_denetle.py` yalnızca bu klasöre ve sürüme izin verir, `CREDITS.md` / `LISANSLAR.md` / `lisans_metinleri.gd` güncellenir.
- `lisans_denetle.py` (madde 9, `AG_VE_IZIN`): reklam için yalnızca `ortak/reklam.gd`'ye dar istisna; başka yerde reklam ya da ağ kullanımı yine hata verir. Mevcut "YAYIN ENGELİ" kuralı reklam SDK'sı için de genişletilir (metinler güncellenmeden üretime sürüm çıkmaz).
- INTERNET ve ACCESS_NETWORK_STATE izinleri faturalama eklentisiyle zaten geliyor; reklam SDK'sının eklediği diğer izinler derlenmiş manifest'ten kontrol edilir.
- Testler: yeni `ortak/testler/reklam_testi.gd` (sıklık sınırı, Plus'ta reklam yok, açılışta ve oyun ortasında reklam yok, reklam yüklenemeyince geçiş takılmaz), `ana_menu/testler/menu_testi.gd` (her oyundan dönüşte menü yine açılır).

**Metin, gizlilik ve mağaza** (reklamlı sürümün yayınlandığı **aynı gün**)

- Gizlilik politikası (`kidolab-studio/legal` ve `PRIVACY_POLICY.md`): reklam SDK'sı, topladığı veriler (SDK Dizini'ndeki açıklamaya göre), kişiselleştirilmemiş reklam, çocuklara yönelik işlem.
- `ana_menu/lisans_metinleri.gd` uygulama içi gizlilik özeti ("Reklam … yoktur" cümlesi).
- `.playstore/listing.md` ve Play Console: "Reklamlar: Evet", tam açıklamaya ve Plus maddesine "Plus sahipleri reklam görmez", Veri güvenliği formu, Aileler formu, IARC soruları. (Premium sürümünün metinlerinde "reklamsız" vurgusu zaten yok.)
- `CHANGELOG.md`'ye TR + EN madde.

### Kalan adımlar

Sırayla; küçük PR'lar, dallar `emir/reklam-*`. Kod adımları (3-5) ortak dosyalara dokunduğu için başlamadan mem1nce'ye haber ver. Bu aşamada repoda "yeni özellik için önce sor" kuralı geçerli; reklam kodu kullanıcının onayıyla başlar.

**0. Ön koşullar**

- [x] Premium üretime çıkmış (15 Aralık 2026, kod 6) ve kademeli yayın %100 olmuş ("Premium yayını", Yayın günü 3-6). Reklamlı sürüm ondan sonra gelir.
- [ ] Plus satışları birkaç hafta izlendi (reklamsız dönemin satış oranı not edildi; reklamdan sonra karşılaştırmak için). (26 Aralık 2026: yaklaşık 2 haftadır yayında, henüz satış yok.)
- [x] Yerleşim ve sıklık kararı (26 Aralık 2026: yalnızca oyundan menüye dönüşte, en fazla 3 dakikada bir, ilk 3 dakikada hiç; "Yerleşim").

**1. AdMob tarafı** (kod dışı; AdMob ve Play Console hesapları emirsalihgmrk'in)

- [x] AdMob → Uygulamalar → Uygulama ekle → Android → "Google Play'de yayında" → `com.kidolab.bouncyzoo`. (26 Aralık 2026: AdMob uygulamayı onayladı.) **Uygulama kimliği: `ca-app-pub-4548004848176961~7534270736`** (koda girer, gizli değildir; reklam birimi kimliği değildir, birim kimliği `~` yerine `/` içerir).
- [x] Reklam birimi: bir **ara reklam (interstitial)** birimi. (26 Aralık 2026: `menu_donus_ara`, **`ca-app-pub-4548004848176961/2289150086`**, biçim "Geçiş"; reklam türü metin / resim / rich media + video; AdMob tarafında sıklık sınırı yok, sınır kodda.) Ödüllü, uygulama açılışı (app open) ve banner birimi açılmaz (karar: "Aileler politikası", "Yerleşim").
- [ ] Uygulama ayarları: çocuklara yönelik (COPPA / Aileler) işaretleri; Engelleme kontrolleri → **en yüksek içerik derecesi G** (26 Aralık 2026: hesap düzeyinde zaten G; Pizzatopia da aynı hesapta, hesap ayarları ikisini birden etkiler); uygulama ayarlarındaki "Etkileşim oranı yüksek reklamlar" açık, kapatmak düşünülür; hassas kategoriler (kumar, flört, alkol vb.) engelli; gerekirse rakip / uygunsuz reklamveren engelleri.
- [x] **app-ads.txt:** (26 Aralık 2026: uygulama kimliğindeki yayıncı kimliği `pub-4548004848176961` app-ads.txt'deki satırla aynı; dosya https://kidolab-studio.github.io/app-ads.txt adresinde yayında.) `kidolab-studio/kidolab-studio.github.io` deposunda zaten var (`google.com, pub-4548004848176961, DIRECT, f08c47fec0942fa0`). Bu yayıncı kimliğinin emirsalihgmrk'in AdMob hesabındaki kimlik olduğunu doğrula (AdMob → Ayarlar → Hesap bilgileri → Yayıncı kimliği) (değilse satır ekle, silme: başka bir uygulama kullanıyor olabilir).
- [ ] Play Console → Mağaza ayarları → **Web sitesi** `https://kidolab-studio.github.io` olmalı (bugün `listing.md`'de "isteğe bağlı" olarak `/legal/` yazıyor; AdMob app-ads.txt'yi alan adının kökünde arar). Sonra AdMob'da uygulamanın app-ads.txt durumu "Doğrulandı" olana kadar bekle (bir gün sürebilir).
- [ ] AdMob'da ödeme profili ve vergi bilgileri tamam ("Premium yayını"ndaki mali müşavir notu AdMob geliri için de geçerli).

**2. Eklenti seçimi ve inceleme** (kod yok)

- [x] Google'ın güncel **Aileler politikası** ve **Families Self-Certified Ads SDK** listesini yeniden oku; AdMob (Google Mobile Ads SDK) listede mi, en düşük sürüm ne? (26 Aralık 2026: listede "Google AdMob", Maven `com.google.android.gms:play-services-ads`, **19.0.0 veya sonrası**; https://support.google.com/googleplay/android-developer/answer/12955712. Google'ın yeni "Next-Gen" SDK'sı `com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk` listede **yok**; bu yüzden onu kullanan eklenti seçilmez. Yayından önce liste yeniden kontrol edilir.)
- [x] Godot 4.7 için Android eklentisi seç. (26 Aralık 2026) **Seçilen: [godot-mobile-plugins/godot-admob](https://github.com/godot-mobile-plugins/godot-admob) v7.0** (cengiz-pz'nin eklentisi, yeni adresi; MIT; 27 Mayıs 2026; "Godot 4.7 ile test edildi"; Android eklentisi v2):
  - Google Mobile Ads `play-services-ads` **24.9.0** (Aileler listesindeki 19.0.0'dan ve reklam kimliği için gereken 20.6.0'dan yeni); `compileSdk` 35, `minSdk` 24.
  - GDScript'ten: `child_directed`, `max_ad_content_rating` (varsayılan G), `under_age_of_consent`, `personalization_state`, `is_real` (false iken Google'ın test kimlikleri), `android_real_application_id` / `android_debug_application_id`, `load_interstitial_ad` / `is_interstitial_ad_loaded` / `show_interstitial_ad`, sinyaller `interstitial_ad_loaded` / `_failed_to_load` / `_dismissed_full_screen_content` / `_failed_to_show_full_screen_content`; UMP onay sinyalleri de var.
  - v7.1 (23 Aralık 2026) **Godot 4.8 istiyor**; biz 4.7.2'deyiz, v7.0 kalır. v7.0'da ara reklam kapanınca kendiliğinden yeniden yükleniyor (v7.1'de düzeltilen #24); bizim "önceden yüklenmiş reklam" planına uyar, testte bak.
  - Elenen: Poing Studios godot-admob-plugin v5.x (Next-Gen SDK, Aileler listesinde değil); v4.x eski Godot sürümleri için.
- [x] Seçilen eklentinin lisansını ve eklediği izinleri / bağımlılıkları kaydet (26 Aralık 2026: `CREDITS.md`, `LISANSLAR.md`, `LISANS_KANITLARI.md` SHA-256'larla, Lisanslar ekranı). Bilinen: eklentinin kendi manifest'i `android.permission.AD_ID`, `INTERNET`, `ACCESS_NETWORK_STATE` ekliyor; `play-services-ads` de `com.google.android.gms.permission.AD_ID` ekler. **İkisi de kaldırılacak** (adım 4). Faturalama eklentisi `com.android.billingclient:billing-ktx:9.1.0` kullanıyor; `play-services-ads` ile bilinen bir çakışma yok, ilk derlemede doğrulanır.

**3. Ortak kod, sahte modla** (`emir/reklam-kod`; telefonsuz test edilir)

- [x] (26 Aralık 2026; eklenti yokken sahte mod) `ortak/reklam.gd` (autoload `Reklam`): `hazirla()`, `await ara_reklam_goster()` (Callable yerine bekleme; gösterilemezse hemen false), sıklık sabitleri, `Premium.acik_mi()` kontrolü (Plus'ta hiç reklam yok; `Premium.degisti` gelince hemen kapanır), `deneme_kapali` / sahte mod (bilgisayarda ve testlerde gerçek reklam yok, debug derlemede yalnızca AdMob test kimlikleri).
- [x] `SahneGecis.ana_menuye_don()` (yalnızca bir oyundan dönerken; ana sayfadan Oyna ile menüye geçişte değil): perde kapalıyken `Reklam.ara_reklam_goster(...)`, reklam bitince ya da yüklenemezse menü açılır. Reklam açıkken `SesYoneticisi` müziği durur, dokunmalar ve geri tuşu alttaki sahneye gitmez (geçiş sürdüğü için `SahneGecis.geri()` bir şey yapmaz; `SesYoneticisi.duraklat()`).
- [x] Reklam yalnızca bir önceki geçişte önceden yüklenmişse gösterilir; yükleme beklenmez (internetsiz oyun hiç takılmaz).
- [x] `ortak/testler/reklam_testi.gd`: sıklık sınırı, ilk oturumun ilk dakikalarında yok, Plus'ta yok, açılışta / ana sayfada / ebeveyn panelinde / `OyunBitti` kutlamasında yok, yüklenemezse geçiş takılmaz. `menu_testi.gd` ve öteki ortak testler yine geçer.
- [x] `lisans_denetle.py`: `AG_VE_IZIN` için yalnızca `ortak/reklam.gd`'ye dar istisna (`AG_ISTISNALARI`, "admob"). **Adım 4'te:** eklenti `INCELENMIS_EKLENTILER`'e sürümüyle; "YAYIN ENGELİ" kuralı reklam eklentisi için de: eklenti açıkken `lisans_metinleri.gd`, `PRIVACY_POLICY.md`, `listing.md`'de "reklam yok" ifadeleri kalırsa hata.

**4. Eklenti ve Android derlemesi** (`emir/reklam-eklenti`)

- [x] Eklenti `addons/` altına; `project.godot`'ta açılır; AdMob uygulama kimliği eklentinin istediği yere. (26 Aralık 2026: `addons/AdmobPlugin/` + `addons/GMPShared/`; uygulama kimliği `addons/AdmobPlugin/android_export.cfg` ile manifest'e (`is_real=true`: her zaman gerçek uygulama kimliği). `ortak/reklam.gd` eklenti varsa `Admob` düğümünü kendisi kurar.)
- [x] (`ortak/reklam.gd` `_admob_kur`: `set_request_configuration()` başlatmadan önce ve sonra; kişiselleştirme DISABLED, `first_party_id_enabled` false, önbellek 1, gösterilen reklam önbellekten silinir) İstek ayarları her istekte: **çocuklara yönelik işlem açık** (eklentide `child_directed`), **en yüksek içerik derecesi G**, kişiselleştirilmemiş reklam. `under_age_of_consent` belirtilmez: Google ikisinin birlikte açılmamasını söylüyor, ikisi açıksa çocuklara yönelik ayar geçerli olur (https://developers.google.com/admob/android/targeting). Bu yöntemler yeni SDK'larda `setAgeRestrictedTreatment` lehine eskimiş sayılıyor ama 24.9.0'da çalışıyor; eklenti güncellenince bakılır.
- [ ] **AD_ID izni kaldırılır:** hedef kitle yalnızca çocuk olduğu için reklam kimliği gönderilmez. `android/` git'e girmediği için kural kendi dışa aktarma eklentimizde (`addons/android_izinleri/`): manifest'e `com.google.android.gms.permission.AD_ID` (SDK), `android.permission.AD_ID` (eklenti) ve SDK'nın Privacy Sandbox izinleri `ACCESS_ADSERVICES_AD_ID` / `_TOPICS` / `_ATTRIBUTION` için `tools:node="remove"`. Derlenmiş APK'da kontrol: `aapt dump permissions` (ya da `apkanalyzer manifest permissions`); AD_ID ve beklenmeyen başka izin olmamalı (INTERNET ve ACCESS_NETWORK_STATE faturalamayla zaten var).
- [x] UMP (AB / Birleşik Krallık onay formu): (26 Aralık 2026) **onay formu gösterilmez.** Google'ın GDPR belgesine göre kullanıcı yaş sınırının altında etiketlenince UMP onay istemez; çocuk kullanıcıların isteklerinde TC dizesi olmaz ve "Sınırlı reklamlar" (Limited Ads) uygulanır (https://developers.google.com/admob/android/privacy/gdpr). Kitlemizin tamamı çocuk olduğu için çocuk ekranında hiç onay formu açılmaz. AB'de gelir daha düşük olur; kabul.
- [ ] Sürüm kodu artırılır (`export_presets.cfg`; 26 Aralık 2026: kod 7, ad 1.3), AAB derlenir; faturalama eklentisi hâlâ çalışıyor mu (satın alma, geri yükleme) denenir.

**5. Telefonda deneme** (dahili test)

26 Aralık 2026: kod 7 (test reklamları) dahili teste yüklendi; telefonda oyundan menüye dönüşte reklam çıktı. Aşağıdaki öteki maddeler kod 8'in dahili testinde bakılır.

- [ ] Telefon AdMob'a **test cihazı** olarak eklenir (AdMob → Ayarlar → Test cihazları → Test cihazı ekle; telefonun reklam kimliği: telefonda Ayarlar → Google → Reklamlar). Gerçek reklama kendin hiç dokunma; geçersiz tıklama hesabı kapattırabilir. Debug'da test birimi kimlikleri. "Test uygulamaları" (uygulamanın tamamını test moduna alma) gerekmez; kullanılırsa yayından önce kapatılır, yoksa gelir gelmez.
- [ ] Bak: reklam yalnızca menüye dönüşte ve sıklık sınırına göre çıkıyor mu; kapatma düğmesi var mı; kapanınca müzik ve menü düzgün geri geliyor mu; geri tuşu reklamdayken ne yapıyor; uçak modunda oyundan dönüş takılmıyor mu; Plus satın alınca (lisans test kullanıcısı) reklam kesiliyor mu; uygulama arka plana atılıp dönünce sorun var mı; eski telefonda gecikme.
- [ ] Gösterilen test reklamlarının içeriği çocuğa uygun görünüyor mu (G derecesi gerçekten uygulanıyor mu: AdMob → Reklam inceleme merkezi).

**6. Metinler** (`emir/reklam-metinler`; yayın gününe kadar birleştirilmez ya da birleştirilir ama üretime çıkmaz)

- [x] (26 Aralık 2026; canlı sayfa: `kidolab-studio/legal` **taslak PR #3**) `PRIVACY_POLICY.md` ve `kidolab-studio/legal` (ayrı PR, yayın günü birleşir): AdMob, topladığı veriler (Play SDK Dizini'ndeki Google Mobile Ads açıklamasına göre: ör. IP adresi / yaklaşık konum, uygulama etkileşimi, teşhis), çocuklara yönelik işlem, kişiselleştirilmemiş reklam, reklam kimliği gönderilmez, Plus sahiplerine reklam yok, Google'ın gizlilik politikasına bağlantı, tarih.
- [x] `ana_menu/lisans_metinleri.gd` gizlilik özeti (TR + EN; "Reklam … yoktur" cümlesi) ve eklentinin lisansı; `CREDITS.md`, `LISANSLAR.md`, `LISANS_KANITLARI.md`.
- [x] `ana_menu/plus_ekrani.gd`: "Reklam yok" maddesi ("Reklam yok; tek seferlik ödeme, abonelik yok") (çeviri `ortak/ceviri/ceviriler.csv`).
- [x] `.playstore/listing.md` (web sitesi alanı da `https://kidolab-studio.github.io`): tam açıklamaya ve Plus maddesine "Plus sahipleri reklam görmez"; form cevapları (aşağıda 7); "reklam yok" ifadelerinin hepsi.
- [x] `CHANGELOG.md` "Yayınlanmamış": TR + EN madde (ör. "Ücretsiz oyunlarda, oyundan menüye dönerken ara sıra reklam; Plus sahipleri reklam görmez").
- [x] `python lisans_denetle.py` hatasız (26 Aralık 2026; "YAYIN ENGELİ" kalktı).
- [x] Plus sahiplerinde AdMob SDK'sı hiç başlatılmaz (`ortak/reklam.gd`; gizlilik metni "reklam istenmez" der).

**7. Play Console** (yayın günü, şu sırayla)

0. [x] (26 Aralık 2026: kod 8 derlendi; dahili teste yükleyip bir kez dene, kendi reklamına dokunma) **`ortak/reklam.gd` `GERCEK_REKLAM = true`** (dahili testte false: Google'ın test reklamları, cihaz test cihazı sayılır). Değiştirip yeni sürüm kodu ile AAB derle, dahili teste yükle, bir kez dene; sonra üretime.

1. [x] (26 Aralık 2026: birleşti, sayfa yayında, tarih 26.12.2026) Gizlilik sayfası PR'ı (`kidolab-studio/legal` #3) hazır işaretlenip birleştirilir; o gün tarih sayfada ve `PRIVACY_POLICY.md`'de yayın gününe çekilir (Play Console'daki adres aynı kalır).
2. [ ] Uygulama içeriği → **Reklamlar: Evet** (mağazada "Reklam içerir" etiketi çıkar).
3. [ ] Uygulama içeriği → **Reklam kimliği**: uygulama reklam kimliğini kullanmıyor (AD_ID izni yok); cevap derlenmiş manifest'le uyumlu olmalı.
4. [ ] **Veri güvenliği**: Google Mobile Ads'in SDK Dizini açıklamasına göre veri türleri (toplanır / paylaşılır, amaç: Reklam veya pazarlama, Analiz, Dolandırıcılık önleme); satın alma maddeleri aynen kalır.
5. [ ] **Hedef kitle ve içerik / Aileler**: yaş grupları aynı; reklam soruları: yalnızca Aileler sertifikalı SDK, çocuklara yönelik işlem, kişiselleştirilmemiş reklam. İçerik derecelendirmesi (IARC) anketinde reklamla ilgili soru varsa güncelle; derece değişmemeli.
6. [ ] Mağaza sayfası: TR + EN tam açıklama `listing.md`'den.
7. [ ] Dahili test sürümü → **Üretim**'e tanıt, "Bu sürümdeki yenilikler" (dil başına ≤500 karakter, aşağıda), **kademeli yayın %20**.

"Bu sürümdeki yenilikler" (26 Aralık 2026; yeni değişiklik eklenirse güncelle):

tr-TR

	Yenilenen Bouncy Zoo Plus ekranında Plus oyunları artık resimleriyle görünüyor; oyun listesinin üst çubuğunda bir Plus düğmesi, ana sayfada daha kolay bulunan bir ebeveyn düğmesi var. Ücretsiz sürümde reklamlar geldi: yalnızca bir oyundan oyun listesine dönerken ve en fazla 3 dakikada bir; oyun sırasında reklam yok, reklamlar çocuklara uygun ve kişiselleştirilmemiş. Bouncy Zoo Plus sahipleri reklam görmez.

en-US

	The refreshed Bouncy Zoo Plus screen now shows pictures of the Plus games; the game list has a Plus button in its top bar, and the parents' button on the home screen is easier to find. The free version now has ads: only when returning from a game to the game list, and at most once every 3 minutes; no ads during gameplay, and ads are child-appropriate and non-personalized. Bouncy Zoo Plus owners see no ads.

**8. Yayından sonra**

- [ ] İlk günlerde AdMob'da politika uyarısı, geçersiz trafik ya da "Uygulama hazır değil" durumu var mı; app-ads.txt doğrulandı mı.
- [ ] Mağaza puanlarında / yorumlarda reklam şikayeti var mı; Plus satış oranı reklamdan önceki dönemle karşılaştırılır.
- [ ] Sorun yoksa kademeli yayın %100; `CHANGELOG.md`'de sürüm başlığı; bu bölümün işaretleri; "Diğer oyunlarımız kartı" bölümündeki "Reklam içeriyor" beyanı artık "Evet".

**Açık sorular**

- "Diğer oyunlarımız" kartı reklamlarla aynı sürümde mi çıkacak (Aileler formu ve gizlilik metni bir kez değişsin diye öneri: evet)?
