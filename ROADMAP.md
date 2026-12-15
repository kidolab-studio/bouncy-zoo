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
- [ ] AAB'yi (kod 6, `Desktop/Bouncy Zoo.aab`) Play Console → Test et ve yayınla → **Dahili test** → Yeni sürüm oluştur → yükle → Kaydet ve yayınla. Eski sürüm silinmez; yeni sürüm onun yerine geçer.
- [ ] Telefonda dahili test sürümünü güncelle (Play Store → Bouncy Zoo → Güncelle; birkaç dakika sürebilir). Satın almayı yeniden deneme. Bak: sesler çalıyor mu (müzik, efektler, döngüler: Hayvan Banyosu duşu, Araba Yarışı motoru), görseller net mi, oyunlar akıcı mı (MSAA en çok eski telefonu yavaşlatır: Araba Yarışı, Uçan Kuş, Sihirli Bahçe), bir Plus oyunu açılıyor mu.
- [x] Mağaza görüntüleri yeniden çekildi (telefon ve tablet).
- [x] "Bu sürümdeki yenilikler" metni güncellendi (aşağıda).

**Yayın günü** (uygulama dışındaki yerler premium'un üretime çıktığı **aynı gün**, bu sırayla değişir)

1. [ ] **Gizlilik sayfası:** GitHub'da `kidolab-studio/legal` PR #2'yi birleştir (yayın tarihi 14 Aralık 2026 değilse önce sayfadaki iki tarihi düzelt; aynı tarihi `PRIVACY_POLICY.md`'ye de yaz). Birkaç dakika sonra https://kidolab-studio.github.io/legal/bouncy-zoo/privacy-policy adresinde "Uygulama İçi Satın Alma" bölümünü gör. Play Console'daki gizlilik adresi aynı kalır.
2. [ ] **Ürün çevirisi:** Para kazanın → Ürünler → Tek seferlik ürünler → `premium_unlock` → Çevirileri yönet → Türkçe (tr-TR): ad "Bouncy Zoo Plus", açıklama "Hayvan Doktoru, Hayvan Pastanesi ve Hayvan Dedektifi dahil 10 yeni ve daha uzun oyunu açar. Abonelik yok, tek seferlik ödeme. Ücretsiz oyunların hepsi ücretsiz kalır." (yukarıdaki maddeyle aynı iş; yapıldıysa atla).
3. [ ] **Mağaza sayfası:** Büyüme → Mağaza varlığı → Ana mağaza girişi:
   - Türkçe (varsayılan): kısa ve tam açıklama `.playstore/listing.md`'den.
   - Çeviriler → English (en-US): aynısı İngilizce metinlerle.
   - Telefon ekran görüntüleri: eski 8'i sil, `.playstore/screenshots/telefon/01…08` sırayla.
   - 7" ve 10" tablet ekran görüntüleri: ikisine de `.playstore/screenshots/tablet/01…08`.
   - Kaydet.
4. [ ] **Formlar** (Politika → Uygulama içeriği; cevaplar `.playstore/listing.md` "Uygulama içeriği formları"):
   - İçerik derecelendirmesi: anketi düzenle, "Dijital ürün satın alma" → **Evet**, öteki cevaplar aynı; gönder. Derecelendirme değişmemeli (PEGI 3 vb.).
   - Veri güvenliği: önce Google Play SDK Dizini'nde (https://play.google.com/sdks) Play Billing Library sayfasındaki veri açıklamasına bak. "Veri topluyor mu" → **Evet**; aksi yazmıyorsa Finansal bilgiler → Satın alma geçmişi (toplanır, paylaşılmaz, Uygulama işlevselliği), kütüphane gönderiyorsa Uygulama bilgileri ve performansı → Teşhis; aktarımda şifreleme → Evet.
   - Hedef kitle ve içerik: yaş grupları aynı; satın alma sorulursa: ebeveyn kapısının arkasında, karakterler satın almaya yönlendirmez.
   - Reklamlar: **Hayır** kalır.
5. [ ] **Üretim sürümü:** Test et ve yayınla → Dahili test → son sürüm → **Sürümü tanıt → Üretim** (AAB yeniden yüklenmez). "Bu sürümdeki yenilikler" alanına aşağıdaki metinler; **kademeli yayın %20**; incelemeye gönder.
6. [ ] **Sonrası:** inceleme genelde birkaç gün sürer; "Uygulama içi satın alma içerir" etiketini Play kendisi gösterir. Birkaç gün sorun çıkmazsa kademeli yayını %100'e çıkar. `CHANGELOG.md`'de "Yayınlanmamış" başlığını `## 1.2 (kod N) — <tarih>` yap, üstüne boş "Yayınlanmamış" aç; bu bölümün maddelerini işaretle.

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

**Durum:** plan (14 Aralık 2026), kod yok. Reklam ekleme kararı verildi; premium yayınından **sonraki** sürümde çıkar ("Sıralama"). Ağ: **AdMob**, ekip arkadaşının AdMob hesabıyla (reklam geliri onun hesabına, Play satış geliri emirsalihgmrk'in hesabına). Yerleşim ve sıklık kararları aşağıdaki açık sorularda. Play Console: **emirsalihgmrk**. Menü, `SahneGecis` ve gizlilik metinleri ortak olduğu için mem1nce'ye haber verilir.

**Amaç:** Ücretsiz oyunlardan da gelir almak. Bugün Bouncy Zoo reklamsız; mağaza metinleri, gizlilik politikası ve Play Console beyanları buna göre yazıldı. Hepsi bu planla değişir.

**Aileler politikası (en kritik bölüm)** — hedef kitlede çocuklar olduğu için:

- Yalnızca **Families Self-Certified Ads SDK** listesindeki bir reklam SDK'sı kullanılır (öneri: **AdMob**, listede). Bu liste ve kurallar değişebilir; uygulamaya başlamadan önce Google'ın güncel Aileler politikası ve sertifikalı SDK listesi yeniden okunur.
- **Kişiselleştirilmiş reklam ve yeniden pazarlama yok**: AdMob'da çocuklara yönelik işlem (`tagForChildDirectedTreatment`) açık, en yüksek reklam içerik derecesi **G**.
- **Reklam kimliği (AAID) gönderilmez**: SDK'nın manifest'e eklediği `com.google.android.gms.permission.AD_ID` izni derlenmiş manifest'ten kontrol edilir, varsa kaldırılır.
- AB / Birleşik Krallık için **onay ekranı** (Google'ın UMP SDK'sı) gerekip gerekmediği çocuklara yönelik işlemle birlikte kontrol edilir.
- Reklam oyun içeriğinden açıkça ayrılır: oyunun içinde, oyun kartı ya da karakter gibi görünen reklam yok; karakterler reklamı övmez.
- Ödüllü reklam ("reklam izle, ödül al") **yok**: çocuğu reklam izlemeye yönlendirir.

**Yerleşim önerisi** (karar bekliyor)

- **Oyun sırasında reklam yok.** Çocuk bir bölümün ortasında kesilmez.
- Tam ekran reklam (interstitial) yalnızca **doğal aralarda**: bir oyundan ana menüye dönerken, `SahneGecis` perdesi kapalıyken. Uygulama açılışında, ana sayfada, ebeveyn panelinde, satın alma akışında ve `OyunBitti` kutlamasının ortasında yok.
- **Sıklık sınırı**: ör. en fazla 4 dakikada bir, ilk oturumun ilk birkaç dakikasında hiç. Ayarlar tek bir yerde (`ortak/reklam.gd` sabitleri).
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

**Uygulama sırası** (küçük PR'lar, dallar `emir/reklam-*`)

1. AdMob hesabı, uygulama kaydı ve reklam birimleri (kod dışı); eklentinin seçimi ve lisans incelemesi.
2. `ortak/reklam.gd` + sahte mod + `reklam_testi.gd`; menüye dönüşte ara reklam.
3. Eklenti, Android derlemesi, manifest kontrolü (AD_ID), çocuklara yönelik ayarlar; telefonda test reklamlarıyla deneme.
4. `lisans_denetle.py` kuralları, metinler ve Play Console formları; dahili test, sonra kademeli yayın.

**Açık sorular**

- Yerleşim: yalnızca menüye dönüşte ara reklam mı, yoksa başka yerler de mi? Sıklık ne olacak?
