# Yol Haritası

## Premium oyunlar (tek seferlik ödeme)

**Durum:** Premium oyunlar hazır; satın alma altyapısı kodda hazır (12 Aralık 2026: faturalama eklentisi, `ortak/premium.gd`, ebeveyn kapısı, kilitli kart ve Plus ekranı). Sırada: dahili test sürümü, Play Console'da ürün ve lisans testi (bölüm 5), sonra yayın günü metinleri (bölüm 4). Bouncy Zoo şu an Google Play'de ücretsiz; reklam, internet ve uygulama içi satın alma yok.

**Amaç:** Gelir için mevcut oyunlardan daha detaylı premium oyunlar eklemek. Ebeveyn bir kez ödeme yapınca bütün premium oyunlar açılır.

---

### 1. Model

- Play Console'da tek bir **kalıcı (non-consumable) ürün** olur, ör. `premium_unlock` (çalışma adı "Bouncy Zoo Plus"). Bir kez satın alınır; bütün premium oyunları ve sonradan eklenecek premium oyunları açar.
- Abonelik yok, reklam yok.
- **Şu an ücretsiz olan oyunların hepsi ücretsiz kalır.** Hiçbir ücretsiz oyun sonradan kilitlenmez, yoksa kötü yorum gelir. Premium paket yalnızca yeni, daha uzun ve daha zengin oyunlardan oluşur.
- Play Console'da **Aile Kitaplığı** açılır: bir ebeveyn satın alınca ailedeki diğer hesaplarda da açılır. Ebeveynler için güçlü bir artı.
- Fiyat önerisi: Play'in bölgesel fiyatlandırmasıyla **2,99–4,99 $** aralığı. Türkiye fiyatı ayrıca belirlenir.
- Gerçekçi beklenti: çocuk uygulamalarında ücretsiz kullanıcıların ödemeye geçme oranı genelde **%1–3**. Premium paket mağazada açıkça "daha fazlası" gibi görünmeli.

### 2. Aile politikası ve ebeveyn kapısı (en kritik bölüm)

Uygulama Google Play Aileler politikasına tabidir. Satın almalar ebeveyne yönelik olmalı, çocuk yönlendirilmemeli.

- **Sağlam bir ebeveyn kapısı** (**eklendi:** `ortak/ebeveyn_kapisi/ebeveyn_kapisi.gd`, `EbeveynKapisi.ac(self)`; yazıyla verilen iki basamaklı toplama / çıkarma, sayı tuşları; test `ortak/testler/ebeveyn_kapisi_testi.gd`). Satın alma ekranı bunun arkasında olur. Bugünkü 3 sn basılı tutma kapısı (`ana_menu/ana_menu.gd`, `EBEVEYN_BEKLEME`) satın alma için yetmez, çünkü çocuklar bunu kolayca yapar. Önerilen kapı yazıyla verilen bir işlem ("yetmiş iki eksi on beş kaç?") ya da rastgele sırayla basılan düğmeler. Soru her açılışta değişir.
- **Çocuğa satın almaya yönlendirme yok:**
  - açılır pencere, "Şimdi al!" düğmesi, geri sayım ya da indirim baskısı yok;
  - karakterler satın almayı istemez ya da teşvik etmez;
  - oyun ortasında hatırlatma yok.
- **Kilitli kart sakin görünür.** Menüde bir kilit rozeti olur (`ana_menu/oyun_karti.gd`'deki rozet düzeniyle), görseli hafifçe soluklaşır; kilitli kartların üstünde "Bouncy Zoo Plus ile açılır" yazan sakin bir ayırıcı durur (bilgi verir, satın almaya çağırmaz; 13 Aralık 2026). Karta dokununca doğrudan ebeveyn kapısı açılır. Kapının arkasında ebeveyne yönelik kısa bilgi, "Satın al" ve "Satın alımları geri yükle" düğmeleri olur.

### 3. Teknik altyapı (Godot 4.7, Android)

**Faturalama eklentisi**
- Resmi Godot Google Play Billing eklentisi kullanılır (Godot 4 Android eklentisi v2 biçimi). `export_presets.cfg`'de `gradle_build/use_gradle_build=true` zaten açık. **Eklendi:** `addons/GodotGooglePlayBilling/` (3.3.0, Play Billing Library 9.1.0), `project.godot`'ta etkin.

**Yeni ortak dosya: `ortak/premium.gd`** (autoload `Premium`) **— eklendi**, test: `ortak/testler/premium_testi.gd`
- API: `acik_mi() -> bool`, `satin_al()`, `geri_yukle()`, `fiyat() -> String` (Play'in yerel fiyatı), `degisti(acik)` ve `sonuc(tur)` sinyalleri (`satin_alindi`, `bekliyor`, `iptal`, `hata`, `baglanti_yok`, `geri_yuklendi`, `bulunamadi`).
- Her açılışta Play'den mevcut satın almaları sorgular. Böylece cihaz değişikliği, yeniden kurulum ve Aile Kitaplığı çalışır.
- Satın alma **3 gün içinde onaylanmalı (acknowledge)**, yoksa Google parayı otomatik iade eder.
- Sonuç `user://premium.cfg`'ye yazılır; çevrimdışıyken bu önbellekten okunur. Play "satın alma yok / iade edildi" derse premium kapanır.
- Bilgisayarda ve testlerde eklenti yoktur. Debug derlemede `satin_al()` sahte satın alma yapar (`sahte_sifirla()` geri alır); `Premium.deneme_acik = true` premium oyunları satın almadan açar.

**Menü ve oyunlar** (**eklendi**, 12 Aralık 2026: kilit rozeti `ana_menu/oyun_karti.gd`, akış `ana_menu/ana_menu.gd` `_kilitli_karta_dokunuldu`, Plus ekranı `ana_menu/plus_ekrani.gd`; test `ortak/testler/premium_testi.gd`)
- `ana_menu/oyun_listesi.gd` `OYUNLAR` kaydına isteğe bağlı `"premium": true` alanı eklenir.
- Kilitli karta dokununca oyun açılmaz, ebeveyn kapısı açılır.
- Premium oyun sahnesi başka bir yoldan açılırsa da sürüm derlemesinde `Premium.acik_mi()` ile kontrol edilir.

**Denetim ve kayıtlar**
- `lisans_denetle.py` (madde 9, `AG_VE_IZIN`) faturalama eklentisi için bilinçli ve dar bir istisna alır, yalnızca `ortak/premium.gd` için. Başka ağ kullanımı yine hata verir.
- Eklentinin eklediği Android izinleri (`com.android.vending.BILLING`) kontrol edilir. INTERNET izni gerekip gerekmediği derlenmiş manifest'ten doğrulanır.
- Lisanslar ekranındaki "İlerlemeyi sıfırla" premium kaydını **silmez**.

**Takım**
- `ortak/premium.gd`, menü değişiklikleri ve ebeveyn kapısı ortak dosyalardır. İki geliştirici de haberdar olmalı; değişiklikler küçük PR'lara bölünür.
- Her premium oyunun sahibi `CLAUDE.md`'deki sahiplik listesine yazılır.

### 4. Metin, gizlilik ve mağaza güncellemeleri

Bugün birçok yerde "uygulama içi satın alma yok" yazıyor. Uygulama dışındaki metinler premium'un çıktığı **aynı gün** değişir. **Karar (12 Aralık 2026): izinler kabul edildi (seçenek a).** Faturalama eklentisi derlemeye `BILLING`, `INTERNET` ve `ACCESS_NETWORK_STATE` izinlerini ekliyor (Play Billing Library 9.1.0'ın bağımlılığı `com.google.android.datatransport:transport-backend-cct`, Google'a teşhis kaydı gönderir); metinler buna göre yazıldı. "Reklamsız" ve "internetsiz oynanır" vurgusu korunur, "internete bağlanılmaz" ve "satın alma yok" kalkar.

- [x] `ana_menu/lisans_metinleri.gd`: uygulama içindeki gizlilik özeti güncellendi (yeni derlemelerde satın alma zaten var).
- [ ] **Yayın günü** — hazır metinler `.playstore/premium_surumu.md`'de (adım adım):
  - [ ] Gizlilik politikası: `kidolab-studio/legal` sayfası ve bu repodaki `PRIVACY_POLICY.md`.
  - [ ] `.playstore/listing.md` ve Play Console mağaza sayfası: kısa / tam açıklama, özellikler, premium oyunların listesi.
  - [ ] Play Console formları: IARC ("Dijital ürün satın alma: Evet"), Veri güvenliği (Play Billing Library'nin SDK Dizini'ndeki veri açıklamasına göre), Aileler.
- **Yayın engeli:** eklenti `project.godot`'ta açık olduğu için `python lisans_denetle.py`, `PRIVACY_POLICY.md` ve `listing.md` yeni metinlerle değişene kadar "YAYIN ENGELİ" hatası verir. Dahili test sürümü yüklenebilir; üretime sürüm çıkmaz.

### 5. Play Console hazırlığı (kod dışı; Play Console sahibi **emirsalihgmrk** yapar)

**Durum (12 Aralık 2026):** geliştirici hesabı "Kişisel hesap"; satıcı ödeme profili "EMİR SALİH GÜMRÜK" (8152-6005-2295, bireysel, ad ve adres doğrulandı), banka hesabı ekli. Aynı Google hesabındaki "Seyfullah GÜMRÜK" profili (7216-3249-8643) alıcı profilidir, Play'e bağlı değil.

**Bitti**
- [x] Ödeme profili (merchant hesabı) ve banka hesabı.
- [x] ABD vergi bilgisi (W-8BEN, bireysel; yabancı vergi no: TC Kimlik No). Vergi anlaşması: Diğer Telif İmtiyaz Hakları → Madde 12 paragraf 2(b) %10; Hizmetler → Madde 7 %0; ABD'de faaliyet yok. "Türkiye vergi bilgileri" alanı Google'dan hizmet satın almak içindir, satış için gerekmez; boş kalabilir.

**Şimdi yapılabilecekler**
- [x] Hesabı yönetme → **Lisans testi**: test kullanıcıları eklendi (13 Aralık 2026; satın alma testinde gerçek para çekilmez).
- [ ] Fiyat kararı (1. bölümdeki öneri: 2,99–4,99 $, Türkiye fiyatı ayrıca). Fiyat koda girmez, Play Console'da verilir ve sonradan değişebilir.
- [ ] (İsteğe bağlı) Ödeme profiline telefon numarası.

**Faturalama eklentili sürüm hazır olunca**
- [ ] Yeni sürümü **dahili teste** yükle. Play Console, içinde FATURALANDIRMA (`com.android.vending.BILLING`) izni olan bir sürüm yüklenmeden tek seferlik ürün oluşturmaya izin vermiyor.
- [ ] Para kazanın → Ürünler → **Tek seferlik ürünler**: ürün kimliği tam olarak `premium_unlock` (`ortak/premium.gd`, `URUN`), ad ("Bouncy Zoo Plus" gibi), açıklama, fiyat ve bölgesel fiyatlar; ürünü etkinleştir.
- [ ] Aynı üründe **Aile Kitaplığı**'nı aç.

**Lisans testinden sonra, üretime çıkmadan önce**
- [ ] 4. bölümdeki metin, gizlilik ve mağaza güncellemeleri (Veri güvenliği formu ve "Uygulama içi satın alma içerir" beyanı dahil).
- [ ] İlk ödemeden önce Türkiye vergisi için mali müşavirle görüş (şirketsiz geliştirici: GVK 20/B istisnası, özel banka hesabı ve stopaj; sınır ve oranlar her yıl değişir).

### 6. Aşamalar

1. **Hazırlık:** merchant hesabı, ürün tanımı, fiyat kararı, ilk premium oyunların tasarımı.
2. **Altyapı:** `ortak/premium.gd`, ebeveyn kapısı, kilitli kart, geri yükleme, sahte mod. Testler:
   - `ana_menu/testler/menu_testi.gd` kilitli kartın oyunu açmadığını kontrol eder;
   - yeni `ortak/testler/premium_testi.gd`: kapı, kilit, sahte satın alma, geri yükleme.
3. **İlk premium oyunlar:** paket satın almaya değsin diye en az 2–3 detaylı oyunla çıkılır.
4. **Metin, gizlilik, mağaza:** 4. bölümdeki her madde.
5. **Kapalı test:** lisans test kullanıcılarıyla satın alma, iade, geri yükleme, çevrimdışı açılış ve cihaz değiştirme senaryoları.
6. **Yayın:** CHANGELOG'a TR + EN madde, yeni mağaza ekran görüntüleri (`ortak/testler/magaza_ekranlari.gd`), kademeli yayın (ör. önce %20).

### 7. Açık sorular

- Paketin fiyatı ne olacak? (Ad kararı verildi: **Bouncy Zoo Plus**.)
- İlk premium oyunlar hangileri, sahipleri kim? (Üçü karar verildi: Hayvan Doktoru, bkz. 8. bölüm; Hayvan Pastanesi, bkz. 9. bölüm; Tamirhane, bkz. 10. bölüm. Dördüncüsü planlandı: Hayvan İnşaatçıları, bkz. 11. bölüm; paketle mi yoksa sonraki güncellemede mi çıkacağı açık. Beşincisi Hayvan Kuaförü, bkz. 12. bölüm. Altıncısı planlandı: Hayvan Postacısı, bkz. 13. bölüm; ilk Öğren kategorisi premium oyunu. Yedincisi planlandı: Hayvan Spor Şenliği, bkz. 14. bölüm; ilk Hareket kategorisi premium oyunu. Onuncusu hazır: Hayvan Dedektifi, bkz. 17. bölüm; İnşaatçılar'dan sonra ikinci Bulmaca premium oyunu.)

**Karar verilenler**
- Paketin adı **Bouncy Zoo Plus**.
- Premium oyunlar ayrı sekmede değil, **kendi kategorilerinde kilitli kart** olarak görünür. "Hepsi" sekmesinde listenin **en altında** kilitli olarak durur (12 Aralık 2026). Ayrı bir Plus sekmesi düşünüldü, yapılmadı: üst barda sürekli duran sekme çocuğa reklam gibi görünür (Aileler politikası) ve sekme satırı dar ekranda sıkışır. Satın alındıktan sonra görünen bir "Plus oyunlarım" sekmesi ileride yapılabilir (13 Aralık 2026).
- Ücretsiz deneme **yok**: premium kart tamamen kilitli. Ebeveyn oyunu mağaza görsellerinden ve kapının arkasındaki bilgiden tanır.

### 8. İlk premium oyun: Hayvan Doktoru (`oyunlar/hayvan_doktoru/`)

**Durum:** Oyun hazır (6 adımın hepsi). Menüde satırın tamamını kaplayan geniş kartla duruyor, ama `"premium": true` olduğu için satın alma altyapısı gelene kadar yalnızca debug derlemede görünüyor. Sahibi: **emirsalihgmrk**. Menü adı "Hayvan Doktoru" / "Animal Doctor". Bu plan yalnızca oyunun kendisini kapsar; faturalama ve ebeveyn kapısı (3. bölüm) ayrı iştir.

**Neden premium:** Mevcut oyunlarda tek etkileşim ve 10–12 bölüm var. Bu oyunda **5 etkileşim türü**, **9 rahatsızlık**, bekleme odasından **hasta seçme**, **günlük akış** (10 gün × 3 hasta), **çıkartma albümü** ve bitince **sonsuz klinik** modu var. Skor, süre, can ve ceza yok. Yazı da yok. İğne ve aşı yok, çocuk korkmasın.

**Akış (bir gün = 3 hasta)**
1. **Bekleme odası:** 3 hasta hayvan oturur, belirtileri görünür (kırmızı burun, hapşırık, dizde yara, patide diken, şiş yanak, kaşınan benekler, topallama...). Çocuk birine dokunur, hayvan muayene masasına zıplar. Köşede albüm düğmesi olur.
2. **Muayene:** Her ziyaret stetoskopla başlar (göğse basılı tut, kalp atışı duyulur). Sonra başın üstünde rahatsızlığın simgesiyle bir düşünce balonu çıkar.
3. **Tedavi:** Sağdaki rafta yalnızca bu rahatsızlığın 2–3 aleti durur. Sırası gelen alet parlar (Hayvan Banyosu'ndaki gibi), sırası gelmeyen yalnızca kıpırdar.
4. **İyileşme:** Yüz hastadan mutluya döner. Hayvan zıplar, sesini çıkarır, kalpler uçar. Albüme bir çıkartma gider. Hasta el sallayarak kapıdan çıkar.
5. 3 hasta bitince **gün sonu** kutlaması olur (10 yıldızdan biri dolar). 10. günden sonra `OyunBitti` gelir, "sonsuz" düğmesiyle rastgele hastalar başlar.

**Etkileşim türleri**

| Tür | Nasıl | Aletler |
|---|---|---|
| Sürt | aleti noktanın üstünde gezdir | pamuk, merhem, krem, pudra, diş fırçası, mendil, kulak çubuğu |
| Basılı tut | aleti noktada tut; dolum aletin kendisinde görünür (cıva yükselir, buz erir) | stetoskop, termometre, buz kesesi, damla |
| Yerleştir | aleti hedefe bırak, yerine oturur | yara bandı, sargı |
| Çek | noktaya dokun, dışarı doğru çek | cımbız (diken) |
| Ağıza ver | kaşığı ağza götür; hayvan ağzını açar, yutar, yüzünü buruşturur, sonra güler | şurup |

**Rahatsızlıklar** (stetoskoptan sonraki adımlar)
1. Sıyrık: pamuk → merhem → yara bandı
2. Diken: cımbız (1–3 diken) → merhem → yara bandı
3. Ateş: termometre → şurup → alına buz
4. Nezle: mendil (burun; arada hapşırır) → şurup
5. Diş ağrısı (şiş yanak): diş fırçası → yanağa buz
6. Kaşıntı (kırmızı benekler): krem → pudra
7. Kulak ağrısı: kulak çubuğu → damla
8. Burkulma (topallama): buz → sargı
9. Gözde toz: göz damlası → mendil

İlk günlerde 1–3. rahatsızlıklar ve az nokta olur. Sonra yenileri açılır. Son günlerde 3 adım ve çok nokta olur (3 diken, 6 benek). Hayvanlar Hayvanları Besle ve Hayvan Banyosu'ndaki 10 hayvandır. Bir günde aynı hayvan iki kez gelmez.

**Çıkartma albümü:** Her hayvan × rahatsızlık çifti için bir çıkartma olur (hayvanın yüzü + rozet, kodla birleştirilir). Dolu çıkartmaya dokununca hayvan sesini çıkarır. Bu, oyunu uzun süre oynatan bir toplama hedefidir.

**Teknik:** Hayvan Banyosu'nun yapısından kopyalanıp uyarlanır, Banyo'ya dokunulmaz. Uyarlanacaklar: alet ve raf (`alet.gd`, `alet_rafi.gd`), hayvan ve yüz (`hayvan.gd`, `hayvan_yuzu.gd`; yüze hasta ve buruşuk ifadeler eklenir), leke yerine genelleşmiş tedavi noktası (`tedavi_noktasi.gd`: sürt / tut / yerleştir / çek). Bütün ayarlar `ayarlar.gd`'de olur (`ANIMALS`, `TOOLS`, `AILMENTS`, `DAYS`, `problems()`). Hayvan çizimleri Besle'nin `svg_uret.py`'sinden gelir. Kayıt dosyası `user://hayvan_doktoru.cfg` (`[ilerleme] gun`, `hasta`; `[album]`).

**Uygulama sırası** (küçük PR'lar, dallar `emir/hayvan-doktoru-*`)
1. İskelet + tek hasta: klinik, hasta, stetoskop ve Sıyrık uçtan uca. F6 ile açılır, menüde yok. Kök `CLAUDE.md` sahiplik listesine eklenir.
2. Basılı tut, çek ve ağıza ver türleri + 9 rahatsızlık.
3. Bekleme odası, günler, kayıt, `OyunBitti`, sonsuz mod.
4. Çıkartma albümü.
5. Cila ve testler: `IpucuEli`, sesler, `tablo_testi.gd` (headless), `oynanis_testi.gd` (pencereli).
6. **Menü kartı** (ortak dosya, ayrı küçük PR, mem1nce'ye haber verilir) ve ortak testlere kayıt (`oyun_bitti_testi.gd`, `ekran_uyumu_testi.gd`, `ipucu_eli_testi.gd`; bu testler oyunları menüden açtığı için kartla birlikte): `oyun_listesi.gd` kaydına `"premium": true` eklenir. Premium altyapısı gelene kadar menü bu kartı **yalnızca debug derlemede** gösterir (`OS.is_debug_build()`). Böylece oyun sürüm derlemesine yanlışlıkla ücretsiz girmez, ama menü ve ekran testleri çalışır. CHANGELOG maddesi premium'un yayınlandığı sürümde yazılır.

### 9. İkinci premium oyun: Hayvan Pastanesi (`oyunlar/hayvan_pastanesi/`)

**Durum:** Oyun hazır (7 adımın hepsi): altı ürün (kurabiye, cupcake, pasta, meyveli tart, halka tatlı, pankek), 12 gün, kayıt, final, sonsuz pastane, çıkartma albümü, vitrin, ipucu eli, testler; müzik yok. Menüde Hayvan Doktoru'nun altında geniş kartla duruyor, ama `"premium": true` olduğu için satın alma altyapısı gelene kadar yalnızca debug derlemede görünüyor. Paket böylece iki premium oyunla hazır; sıradaki iş 3. bölümdeki altyapı. Sahibi: **emirsalihgmrk**. Menü adı "Hayvan Pastanesi" / "Animal Bakery". Bu plan yalnızca oyunun kendisini kapsar; faturalama ve ebeveyn kapısı (3. bölüm) ayrı iştir. Kart, Hayvan Doktoru'ndaki gibi `"premium": true` ile yalnızca debug derlemede görünür.

**Neden premium:** Çekirdek **karma** bir yapıdır. Müşteri ürünü, şekli, rengi ve sayıyı ister (öğretici eşleştirme). Hazırlık adımları sıralıdır, en sondaki süsleme serbesttir. **6 ürün**, **12 etkileşim türü**, **12 gün × 3 müşteri**, **çıkartma albümü**, **vitrin** ve **sonsuz pastane** modu var. Dondurmacı'dan (top dizme ve eşleştirme) farkı şudur: asıl oyun ürünü yapma sürecidir. Skor, süre, can ve para yok. Yazı da yok. Bıçak ve kızgın yağ yok.

**Akış (bir gün = 3 müşteri)**
1. **Müşteri gelir:** kapı zili çalar, hayvan soldan tezgaha zıplar. Başının üstündeki balonda sipariş görünür: ürün + şekil / renk / adet (rakam yok; noktalar ya da nesneler). Müşteri hazırlık boyunca solda durur, balon da açık kalır, böylece çocuğun siparişi aklında tutması gerekmez. Müşteri tepki verir: doğru seçimde sevinir, fırın sırasında dudaklarını yalar. Pencereden sıradaki müşteriler küçük görünür.
2. **Hazırlık:** iş ortadaki tezgahta yapılır. Sağdaki rafta yalnızca o adımın aletleri ya da malzemeleri durur (Hayvan Doktoru'nun raf düzeni). Sırası gelen parlar. **Seçim adımlarında** (şekil kalıbı, krema rengi, kat sayısı) rafta doğru seçenekle birlikte 1–3 çeldirici olur. Yanlış seçenek tezgaha gelince müşteri nazikçe başını sallar, balon parlar, seçenek rafa döner. Ceza yok.
3. **Serbest süsleme** (her ürünün son adımı): rafta süsler durur (serpme şeker, çilek, yıldız şeker, çikolata, kalp). Çocuk istediği yere koyar ya da serper, müşteri her süse sevinir. En az bir süsten sonra yazısız büyük **servis tepsisi** düğmesi parlar. En fazla ~12 süs konabilir.
4. **Teslim:** müşteri ürünü alır, ısırır, çiğner, mutlu dans eder, sesini çıkarır, kalpler uçar. Albüme bir çıkartma gider, ürün vitrine konur, müşteri el sallayıp çıkar.
5. 3 müşteri bitince **gün sonu** olur (12 yıldızdan biri dolar). 12. günden sonra `OyunBitti` gelir (karakter: aşçı şapkalı ayı), "sonsuz" düğmesiyle rastgele siparişler başlar.

**Etkileşim türleri** (`ayarlar.gd` `Kind`)

| Tür | Nasıl | Nerede |
|---|---|---|
| POUR dök | kabı kasenin ya da kalıbın üstünde tut; kap eğilir, dolum görünür | un, süt, hamur, krema, bal |
| STIR karıştır | kaşıkla kasede daire çiz; hamurun rengi karışır | hamur |
| ROLL aç | oklavayı hamurun üstünde ileri geri sür; hamur yayılır | kurabiye, tart |
| STAMP kalıp bas | istenen şekildeki kalıbı seç, hamura bas (seçim: şekil) | kurabiye, halka tatlı |
| OVEN fırın | tepsiyi fırına sürükle; kapak kapanır, ürün camdan kabarır (~2 sn), "ding" sesi gelir, ürün geri çıkar | kurabiye, cupcake, halka tatlı |
| SPREAD sür | krema ya da sırı ürünün üstünde gezdir; yüzey kaplanır (seçim: renk) | kurabiye, pasta, tart |
| PIPE krema sık | torbayı cupcake'in üstünde gezdir; krema izi kalır (seçim: renk) | cupcake |
| PLACE yerleştir | yuvaya bırak, yerine oturur (seçim: adet / desen) | pasta katları, mumlar, tart meyveleri |
| DIP batır | ürünü sır kasesine indir ve çıkar (seçim: renk) | halka tatlı |
| SPRINKLE serp | serpme kabını ürünün üstünde salla | halka tatlı, süsleme |
| FLIP çevir | tavayı hızla yukarı kaydır; pankek döner | pankek |
| DECORATE süsle | süsü ürünün herhangi bir yerine bırak | her ürünün sonu |

**Ürünler** (günler ilerledikçe açılır; her biri 3–5 adım + serbest süsleme)
1. **Kurabiye:** dök + karıştır → aç → kalıp bas [şekil: daire, kalp, yıldız, kare, çiçek, ayı başı] → fırın → sır sür [renk] → süsle
2. **Cupcake:** karıştır → 3 kalıba dök → fırın → krema sık [renk] → süsle
3. **Pasta:** kat koy [1–3 kat] → krema sür [renk] → mum dik [1–5 mum] → süsle (katlar pişmiş gelir, fırın adımı yok)
4. **Meyveli tart:** krema dök → meyve diz [desen: halkadaki yuvalara çilek–muz–çilek–? sırası] → reçel sür → süsle
5. **Halka tatlı:** halka kalıbı bas → fırın → sıra batır [renk] → serp → süsle
6. **Pankek:** karıştır → tavaya dök → çevir; bu, istenen yığın kadar tekrarlanır [2–4 pankek] → bal dök → süsle
- İleride, isteğe bağlı 7. ürün: simit / çörek.

Oyun renk, şekil, 1–5 sayma, desen (Sıradaki Ne?'ye köprü) ve sıralı iş yapmayı öğretir.

**Zorluk:** 1. gün yalnızca kurabiye gelir, seçimlerde iki seçenek olur, bazı adımlar hazır gelir (`easy`: ör. hamur karışık gelir). Yeni bir ürün ilk geldiği gün tek başına ya da kolay ürünlerle gelir. Gün ilerledikçe seçenekler 2'den 4'e, adetler 5'e çıkar, desen uzar. Son günlerde altı ürün karışık gelir. Bir günde aynı hayvan iki kez gelmez. Hayvanlar Hayvanları Besle'deki 10 hayvandır.

**Koleksiyon**
- **Çıkartma albümü:** her hayvan × ürün çifti için bir çıkartma olur (10 × 6 = 60). Albümde her ürün bir sayfadır.
- **Vitrin:** dükkânın arka duvarındaki camlı dolapta çocuğun yaptığı son 8 ürün süsleriyle birlikte durur. Kaydedilir ve oyun her açıldığında görünür.

**Teknik:** Hayvan Doktoru'ndan kopyalanıp uyarlanır, Doktor'a dokunulmaz. Uyarlanacaklar: alet ve raf (`alet.gd`, `alet_rafi.gd`), hayvan (`hasta.gd` → `musteri.gd`; yeni olarak `shake_head`, `lick`, `bite`), yüz ve hayvan verisi, `album.gd`, `cikartma.gd`, `dusunce_balonu.gd` (sipariş balonu), `yildizlar.gd`, `efektler.gd`, `sesler.gd`, oyunun durum makinesi ve `run_id` / geri / F9 / `_ipucu` örüntüsü. Yeni dosyalar şunlardır:
- `ayarlar.gd` (tek yer): `Kind`, `ANIMALS`, `TOOLS`, `SHAPES`, `COLORS`, `DECORATIONS`, `PRODUCTS` (adımlar, `choice`: shape / color / count / pattern, `easy`), `DAYS`, `ENDLESS`, eşikler, süreler, `layout()`, `problems()`.
- `siparis.gd`: sahneden bağımsız sipariş üreticisi (`problems(order)`).
- `urun.gd`: ürünü katmanlarla kodla çizer (hamur, şekil maskesi, pişme tonu, krema kaplaması, krema izleri, süsler; `to_dict` / `from_dict` vitrin ve çıkartma için).
- `vitrin.gd`, `firin.gd`, `arka_plan.gd`.

Görseller `gorseller/svg_uret.py` ile üretilir (Besle'ninkini içe aktarır), sesler `sesler/ses_uret.py` ile (ortak `sentez.py`). Kayıt dosyası `user://hayvan_pastanesi.cfg` (`[ilerleme] gun`; `[album] <hayvan>_<urun>`; `[vitrin] urunler`). Oyunda yazı yoktur; yalnızca menü adı çevrilir.

**Uygulama sırası** (küçük PR'lar, dallar `emir/hayvan-pastanesi-*`)
1. İskelet + kurabiye uçtan uca: pastane, tek müşteri, sipariş balonu, POUR / STIR / ROLL / STAMP / OVEN / SPREAD, serbest süsleme, teslim. F6 ile açılır, menüde yok. Kök `CLAUDE.md` sahiplik listesine eklenir, oyun klasörüne `CLAUDE.md` konur.
2. Cupcake + pasta: PIPE, PLACE (kat, mum), adet seçimi, `siparis.gd`, yanlış seçenek geri bildirimi.
3. Günler (önce 3 ürünlük geçici tablo), kayıt, `OyunBitti`, sonsuz pastane.
4. Çıkartma albümü ve vitrin.
5. Tart, halka tatlı, pankek: DIP, SPRINKLE, FLIP, desen seçimi. `DAYS` 12 güne tamamlanır.
6. Cila ve testler: `IpucuEli`, sesler ve müzik, `tablo_testi.gd` (headless), `oynanis_testi.gd` (pencereli).
7. **Menü kartı** (ortak dosya, ayrı küçük PR, mem1nce'ye haber verilir): `oyun_listesi.gd` kaydı (`"kategori": "yaratici"`, `"genis": true`, `"premium": true`, `"yeni": true`, ilerleme gün / 12), kapak `svg_uret.py` `GENIS_KARTLAR`, ortak testlere kayıt (`oyun_bitti_testi.gd`, `ekran_uyumu_testi.gd`, `ipucu_eli_testi.gd`), `python lisans_denetle.py`. CHANGELOG maddesi premium'un yayınlandığı sürümde yazılır.

### 10. Üçüncü premium oyun: Tamirhane (`oyunlar/tamirhane/`)

**Durum:** Oyun hazır (7 adımın hepsi). Menüde Hayvan Pastanesi'nin altında geniş kartla duruyor, ama `"premium": true` olduğu için satın alma altyapısı gelene kadar yalnızca debug derlemede görünüyor. Adımlar: 1. adım bitti (iskelet: araba, çamurlu ve inik lastik, süsleme, korna, test sürüşü). 2. adım üç PR: 2a beş araç (bitti), 2b seçimli arızalar: kırık far, göçük, çizik (bitti), 2c patlak lastik (bitti). 3. adım bitti (boş depo, dumanlı motor, kopuk egzoz). 4. adım bitti (12 gün × 3 müşteri, kayıt, final ekranı, sonsuz tamirhane). 5. adım bitti (çıkartma albümü, fotoğraf panosu). 6. adım bitti (`tablo_testi.gd`: tablolar, 9600 iş emri, 7 ekran oranında yerleşim; arıza balonu camlardan yukarı alındı). 7. adım bitti (menü kartı: ortada usta maymun, iki yanda sürücüleri camdan bakan arabalar; ortak testlere kayıt). Sahibi: **mem1nce**. Menü adı "Tamirhane" / "Animal Garage" (öneri; tescilli sözcük yok, `lisans_denetle.py` ile denetlenir). Bu plan yalnızca oyunun kendisini kapsar; faturalama ve ebeveyn kapısı (3. bölüm) ayrı iştir. Kart, Doktor ve Pastane'deki gibi `"premium": true` ile yalnızca debug derlemede görünür.

**Neden premium:** Paketin üçüncü oyunu, Doktor ve Pastane'den farklı bir tema (araçlar) ve farklı etkileşimler getirir: kriko pompalama, anahtar çevirme, vantuzla çekme, çekiçle vurma, sprey boya, test sürüşü. **5 araç**, **9 arıza**, **11 etkileşim türü**, **12 gün × 3 müşteri**, **çıkartma albümü**, **fotoğraf panosu** ve **sonsuz tamirhane** modu var. Skor, süre, can ve para yok. Yazı da yok. Kaza, ateş, kıvılcım ve elektrik tehlikesi yok.

**Öğrettikleri:** boyut eşleştirme (lastik), şekil eşleştirme (far), renk eşleştirme (boya), 1–5 sayma (bijon, cıvata), sıralı iş yapma. **Seçimin ipucu aracın kendisinde görünür**, çocuk yalnızca balona bakmak zorunda kalmaz:
- doğru lastik, aracın sağlam tekeriyle aynı boydadır;
- doğru far, boş far yuvasının şeklindedir (gölge eşleştirme);
- doğru boya, aracın geri kalanının rengidir.

**Akış (bir gün = 3 müşteri)**
1. **Araç gelir:** garaj kapısı açılır, hayvan aracını soldan sürüp ortadaki kaldırma platformuna park eder, iner ve aracın solunda durur. Başının üstündeki balonda arızanın simgesi görünür (patlak lastik, duman, çamur...). Balon tamir boyunca açık kalır. Belirti araçta da görünür: inik lastik basık, motordan duman çıkar, far kırık, gövdede göçük.
2. **Tamir:** sağdaki rafta yalnızca o adımın aletleri ya da parçaları durur (Pastane'nin raf düzeni). Sırası gelen parlar. **Seçim adımlarında** (lastik boyu, far şekli, boya rengi) rafta doğru seçenekle birlikte 1–3 çeldirici olur. Yanlış seçenek araca gelince müşteri nazikçe başını sallar, aracın ipucu yeri (sağlam teker, far yuvası, boyalı gövde) parlar, seçenek rafa döner. Ceza yok. İlk günlerde bir ziyarette 1 arıza olur, sonraki günlerde 2 arıza art arda gelir.
3. **Serbest süsleme:** rafta çıkartmalar durur (yıldız, şimşek, kalp, şerit, puantiye, numara rozeti). Çocuk istediği yere yapıştırır. En az bir çıkartmadan sonra yazısız büyük **korna** düğmesi parlar. En fazla ~10 çıkartma konabilir.
4. **Test sürüşü ve teslim:** korna öter, müşteri aracına biner, araç platformdan iner. Sağa doğru garaj kapısından çıkarken kısa bir zıplama yapar ve egzozundan kalp biçiminde duman çıkar. Albüme bir çıkartma gider, aracın fotoğrafı panoya asılır.
5. 3 müşteri bitince **gün sonu** olur (12 yıldızdan biri dolar). 12. günden sonra `OyunBitti` gelir (karakter: tulumlu, anahtarlı usta maymun `kart_usta.svg`), "sonsuz" düğmesiyle rastgele araçlar ve arızalar başlar.

**Araçlar** (yandan görünür, kodla katmanlı çizilir: gövde, camlar, iki görünen teker, far, kaput, egzoz; renk müşteriye göre)
1. **Küçük araba:** iki küçük teker.
2. **Kamyonet:** iki orta teker, arkada kasa.
3. **Otobüs:** uzun, iki orta teker, çok pencere (pencerelerden yolcular görünür).
4. **Traktör:** önde küçük, arkada büyük teker. Lastik adımında hangi teker patlaksa onun boyu istenir, boyut eşleştirmesi burada en çok işe yarar.
5. **Kurtarma aracı:** iki büyük teker, arkada vinç kancası.

**Etkileşim türleri** (`ayarlar.gd` `Kind`)

| Tür | Nasıl | Nerede |
|---|---|---|
| SCRUB sürt | aleti bölgenin üstünde gezdir; leke, pas ya da çizik silinir | sünger, bez, zımpara, cila, egzoz fırçası |
| SPRAY püskürt | aleti bölgenin üstünde gezdir; su ya da boya izi kalır (seçim: renk) | su hortumu, boya spreyi |
| PUMP pompala | kolu yukarı aşağı sür; her inişte araç biraz kalkar ya da lastik biraz şişer | kriko, lastik pompası |
| TURN çevir | anahtarı bijonun ya da cıvatanın üstünde daire çizerek döndür; bijon fırlar ya da yerine oturur | bijon sök / tak, motor cıvataları |
| PULL çek | noktaya dokun, dışarı doğru çek | eski lastik, kırık far camı, göçük (vantuz) |
| TAP vur | aleti noktaya birkaç kez dokundur (her vuruşta göçük düzelir) | lastik çekiç |
| PLACE yerleştir | parçayı yuvaya bırak, yerine oturur (seçim: boyut / şekil) | lastik, far, egzoz |
| POUR dök | kabı ağzın üstünde tut, gösterge dolar | motor yağı, yakıt |
| OPEN aç / kapa | kapağı yukarı kaydır, kapat | kaput |
| STICK yapıştır | çıkartmayı aracın herhangi bir yerine bırak | süsleme |
| HONK korna | büyük düğmeye dokun, test sürüşü başlar | her ziyaretin sonu |

**Arızalar** (günler ilerledikçe açılır; her biri 2–5 adım)
1. **Çamurlu:** sünger (köpük) → hortum (durula) → bez (parlat). Hayvan Banyosu'nun yıkama akışına benzer, ama yalnızca tek bir arızadır.
2. **İnik lastik:** pompa hortumunu sübaba tak → pompala (lastik şişer, ezik yuvarlağa döner).
3. **Patlak lastik:** kriko (pompala, araç kalkar) → bijonları sök (TURN; tekerdeki bijon sayısı kadar, 3–5) → eski lastiği çek → doğru boyda lastik [boyut] → bijonları tak → kriko kendiliğinden iner.
4. **Göçük:** vantuzla çek → çekiçle düzle (3 vuruş) → boya [renk].
5. **Kırık far:** kırık camı çek → doğru şekilde far [şekil: daire, kare, kalp, yıldız, damla, altıgen] → bezle sil (far yanar).
6. **Çizik:** zımpara → boya [renk] → cila (parıltı).
7. **Boş depo:** depo kapağına dokun → yakıt tabancasını tut (POUR; gösterge yeşile dolar).
8. **Dumanlı motor:** kaputu aç → cıvataları sık (TURN; 2–4 cıvata, gevşekleri motorda sallanır ve parlar) → yağ dök → kaputu kapa (duman kesilir).
9. **Kopuk egzoz:** eski egzozu çek → yeni egzozu yerleştir → fırçayla parlat.

**Zorluk:** 1. gün yalnızca küçük araba gelir, arızalar 1, 2 ve 7 olur (tek adımlı ya da kısa). Seçimlerde iki seçenek olur. Yeni bir arıza ilk geldiği gün tek başına gelir. Araçlar sırayla açılır (kamyonet 2., otobüs 4., traktör 5., kurtarma aracı 7. gün). Gün ilerledikçe seçenekler 2'den 4'e, bijonlar 3'ten 5'e çıkar. 8. günden sonra bir ziyarette 2 arıza gelir. Son günlerde her şey karışık gelir. Bir günde aynı hayvan iki kez gelmez. Hayvanlar Hayvanları Besle'deki 10 hayvandır (çizimler Pastane'deki gibi Besle'nin `svg_uret.py`'sinden).

**Koleksiyon**
- **Çıkartma albümü:** her hayvan × araç çifti için bir çıkartma olur (10 × 5 = 50; rozette hayvan aracının içinde). Albümde her araç bir sayfadır. Dolu çıkartmaya dokununca hayvan zıplar, korna öter.
- **Fotoğraf panosu:** garajın arka duvarındaki mantar panoda, çocuğun tamir ettiği son 8 aracın fotoğrafı renkleri ve çıkartmalarıyla durur (polaroid gibi, raptiyeli). Kaydedilir ve oyun her açıldığında görünür.

**Teknik:** Hayvan Pastanesi'nden kopyalanıp uyarlanır, Pastane'ye ve Doktor'a dokunulmaz. Uyarlanacaklar: alet ve raf (`alet.gd`, `raf.gd`), müşteri ve yüz (`musteri.gd`, `musteri_yuzu.gd`, `musteri_verisi.gd` + `hayvanlar/*.tres`), `album.gd`, `cikartma.gd`, `siparis_balonu.gd` (arıza balonu), `yildizlar.gd`, `efektler.gd` (+ köpük, su damlası, duman, kalp dumanı), `sesler.gd`, `zil.gd` → `korna.gd`, `vitrin.gd` → `pano.gd`, oyunun durum makinesi ve `run_id` / geri / F9 / `_ipucu` örüntüsü. Yeni dosyalar şunlardır:
- `ayarlar.gd` (tek yer): `Kind`, `ANIMALS`, `VEHICLES` (gövde, teker boyları, kaput ve depo yeri), `TOOLS`, `SIZES`, `SHAPES`, `COLORS`, `STICKERS`, `FAULTS` (adımlar, `choice`: size / shape / color / count, `easy`), `DAYS`, `ENDLESS`, eşikler, süreler, `layout()`, `problems()`.
- `is_emri.gd`: sahneden bağımsız iş emri üreticisi (`make(araç, hayvan, gün)`, `steps(iş)`, `choice_tool`, `choice_tools`, `problems(iş)`).
- `arac.gd`: aracı kodla katmanlarla çizer (gövde, renk, tekerler ve basıklık, bijonlar, far ve yuvası, kaput ve motor, egzoz, depo göstergesi, kir / göçük / çizik / pas maskeleri, astarlı bölge, çıkartmalar, kriko yüksekliği; `to_dict` / `from_dict` pano ve çıkartma için).
- `platform.gd` (kaldırma platformu ve kriko), `arka_plan.gd` (garaj duvarı, alet panosu, garaj kapıları, yağ lekesi olmayan temiz zemin).

Görseller `gorseller/svg_uret.py` ile üretilir (Besle'ninkini içe aktarır; aletler: sünger, hortum, bez, zımpara, cila, pompa, kriko kolu, anahtar, vantuz, çekiç, lastik_<boy>, far_<şekil>, sprey_<renk>, yağ kabı, yakıt tabancası, egzoz, çıkartmalar; `kart_usta.svg`), sesler `sesler/ses_uret.py` ile (ortak `sentez.py`: korna, motor çalışması, pompa, cırcır anahtar, çekiç "tık", vantuz "plop", sprey fısı, su, köpük). Hiçbir araçta gerçek marka, logo ya da tanınan bir karakter araba yüzü olmaz (`LISANSLAR.md` incelemesi). Kayıt dosyası `user://tamirhane.cfg` (`[ilerleme] gun`; `[album] <hayvan>_<arac>`; `[pano] araclar`). Oyunda yazı yoktur; yalnızca menü adı çevrilir.

**Uygulama sırası** (küçük PR'lar, dallar `mehmet/tamirhane-*`; her adımda oyun F6 ile açılıp denenir, ekran görüntüsüne bakılır)
1. İskelet + tek ziyaret uçtan uca: garaj, platform, küçük araba, tek müşteri, arıza balonu, **İnik lastik** ve **Çamurlu** (PUMP, SCRUB, SPRAY), serbest süsleme, korna ve test sürüşü. F6 ile açılır, menüde yok. Kök `CLAUDE.md` sahiplik listesine eklenir, oyun klasörüne `CLAUDE.md` konur.
2. Seçimli arızalar: **Patlak lastik** (TURN, PULL, PLACE [boyut]), **Kırık far** (PLACE [şekil]), **Göçük** ve **Çizik** (TAP, boya [renk]), `is_emri.gd`, yanlış seçenek geri bildirimi; araçların hepsi.
3. **Boş depo**, **Dumanlı motor**, **Kopuk egzoz** (POUR, OPEN); bir ziyarette 2 arıza.
4. Günler (12), kayıt, `OyunBitti`, sonsuz tamirhane.
5. Çıkartma albümü ve fotoğraf panosu.
6. Cila ve testler: `IpucuEli`, sesler, `tablo_testi.gd` (headless: tablolar, iş emirleri, 7 ekran oranında yerleşim), `oynanis_testi.gd` (pencereli: her arıza, her yanlış seçim, gün sonu, final, sonsuz mod, geri).
7. **Menü kartı** (ortak dosya, ayrı küçük PR, emirsalihgmrk'ye haber verilir): `oyun_listesi.gd` kaydı (`"kategori": "yaratici"`, `"genis": true`, `"premium": true`, `"yeni": true`, ilerleme gün / 12), kapak `svg_uret.py` `GENIS_KARTLAR` (ortada usta maymun, iki yanında araçlarıyla mutlu müşteriler), ortak testlere kayıt (`oyun_bitti_testi.gd`, `ekran_uyumu_testi.gd`, `ipucu_eli_testi.gd`), `python lisans_denetle.py`. CHANGELOG maddesi premium'un yayınlandığı sürümde yazılır.

### 11. Dördüncü premium oyun: Hayvan İnşaatçıları (`oyunlar/hayvan_insaatcilari/`)

**Durum:** 1-8. adım tamam, oyun hazır (şantiye; yedi yapı tipi: tuğla ev, kütük ev, ahır, ağaç ev, kuş evi, okul, saat kulesi; seçimler ve çeldiriciler, çekiç; kasaba haritası, 12 gün, kayıt, final, sonsuz kasaba; sekiz kasaba işi, kunduz usta; iç döşeme, 12 mobilya). Başlangıç ipucu eli, tablo testi; menüde geniş premium kart (Bulmaca). Sahibi: **emirsalihgmrk**. Menü adı "Hayvan İnşaatçıları" / "Animal Builders" (öneri; tescilli sözcük ya da tanınan bir inşaatçı karakter çağrışımı yok, `lisans_denetle.py` ile denetlenir). Bu plan yalnızca oyunun kendisini kapsar; faturalama ve ebeveyn kapısı (3. bölüm) ayrı iştir. Paketle mi yoksa sonraki bir güncellemede mi çıkacağı açık (7. bölüm). Kart, öteki premium oyunlardaki gibi `"premium": true` ile yalnızca debug derlemede görünür.

**Neden premium:** Doktor, Pastane ve Tamirhane'den farklı olarak çekirdek müşteri döngüsü değil, **büyüyen bir kasabadır**. 3 sahne (kasaba haritası, şantiye, iç mekân), **9 etkileşim türü**, hayvana göre **6 yapı tipi**, **12 gün × 2 iş** (bir büyük yapı + bir kasaba işi), her an dönülebilen kasaba, **serbest iç döşeme** ve **sonsuz kasaba** modu var. Koleksiyon kasabanın kendisidir (albüm yok). Skor, süre, can, para ve yazı yok.

**Öğrettikleri:** şekil, renk, 1–5 sayma, desen (Sıradaki Ne?'ye köprü), **büyüklük eşleştirme** (kapı boyu hayvana uymalı: fareye küçük, ineğe geniş kapı) ve sıralı iş yapma.

**Akış (bir gün = bir yapı + bir kasaba işi)**
1. **Kasaba haritası (merkez):** sabit, kaydırmasız harita (tasarım alanı 1280x720; arka plan ekranı kaplar). 12 arsa (10 hayvan evi + okul + saat kulesi) ve aralarda kasaba işi yerleri (yol, nehir, park alanı). Boş arsada yazısız tabela (hayvanın silueti) durur. Günün iki işi parlar: arsada evsiz hayvan (balonunda istediği evin bitmiş hali) ve yanında kasaba işi. Sıra serbesttir. Biten eve dokununca iç mekân açılır.
2. **Şantiye:** solda baretli hayvan ve sipariş balonu (iş boyunca açık kalır), ortada yapı alanı, sağda raf (Pastane'nin raf düzeni: yalnızca o adımın aletleri, sırası gelen parlar). **Seçim adımlarında** (desen, şekil, adet, boy, renk) rafta doğru seçenekle 1–3 çeldirici olur; yanlış seçenek yapıya değince hayvan nazikçe başını sallar, balon parlar, seçenek rafa döner. Ceza yok.
3. **Bitiş:** hayvan baretini çıkarır, evine koşar, pencereden el sallar; ön duvar açılır ve **iç döşeme** başlar.
4. **Kasaba işi:** aynı şantiye düzeninde, farklı zeminle (yol, nehir, çimen); 2–3 kısa adım. Bitince haritada yerinde belirir.
5. İki iş bitince **gün sonu** olur (12 yıldızdan biri dolar). 12. gün saat kulesi bitince büyük kutlama ve `OyunBitti` gelir (karakter: baretli kunduz usta `kart_usta.svg`), "sonsuz" düğmesiyle sonsuz kasaba başlar.

**Etkileşim türleri** (`ayarlar.gd` `Kind`; çoğu Pastane'den uyarlanır)

| Tür | Nasıl | Nerede |
|---|---|---|
| DIG kaz | kepçe kovasını toprağın üstünde gezdir; çukur derinleşir, toprak yığılır | temel çukuru, direk, ağaç |
| POUR dök | mikser oluğunu ya da kovayı kalıbın üstünde tut; dolum görünür | temel betonu, direk dibi, çeşme suyu, sulama |
| SMOOTH düzle | mala ya da silindiri ileri geri sür | temel, yol |
| PLACE yerleştir | parçayı yuvaya bırak, yerine oturur (seçim: desen / şekil / adet / boy) | tuğla, pencere, kapı, kütük, basamak, panel, ampul |
| CRANE vinç | kancadaki parçayı sürükle; ip sallanır, hedefe yakınsa oturur | çatı, kat, platform, köprü parçası |
| HAMMER çak | çiviye 3 kez dokun, her dokunuşta biraz girer | kütük ev, ahır, ağaç ev, çit, köprü |
| PAINT boya | ruloyu yüzeyde gezdir, yüzey kaplanır (seçim: renk) | duvar, kapı, çit, yol çizgisi |
| PLANT dik | fidanı ya da çiçeği çukura bırak | ağaç, çiçek bahçesi |
| DECORATE süsle | bahçe süsünü ya da mobilyayı istediği yere bırak; sürükleyip taşı, rafa geri at | iç döşeme, park, çiçek bahçesi |

**Yapı tipleri** (her biri 4–6 adım; hayvana göre)
1. **Tuğla ev** (kedi, köpek, tavşan, panda, fare): kaz → temel dök → tuğla diz [renk deseni] → pencere tak [şekil + adet] → kapı [boy] → çatıyı vinçle [şekil: üçgen / kubbe / düz] → boya [renk].
2. **Kütük ev** (ayı): kaz → kütükleri vinçle üst üste diz [kat adedi] → çivi çak → büyük kapı [boy] → çatı.
3. **Ahır** (inek): temel dök → tahta panelleri yerleştir → çak → geniş kapı [boy] → boya [renk] → çatı.
4. **Ağaç ev** (maymun, sincap): platformu vinçle ağaca → çak → duvar paneli → çatı [şekil] → merdiven basamakları [adet].
5. **Kuş evi** (kuş): direk için kaz → direği dik ve dök → kutuyu vinçle → delik [şekil] → çatı → boya [renk].
6. **Okul** (11. gün; iki katlı tuğla, zil kulesi) ve **saat kulesi** (12. gün; kat kat yükselir, en sonda saat yerleşir — final yapısı).

**Kasaba işleri** (`TOWN_JOBS`; 2–3 adım): yol (düzle → çizgi boya), çit (direk dik → çak → boya), köprü (parçaları vinçle → çak), ağaç (kaz → fidan dik → sula), sokak lambası (dik → ampul tak), oyun parkı (kaydırak / salıncak / kum havuzu yerleştir, serbest), çeşme (taş diz [desen] → su dök), çiçek bahçesi (ek → sula, serbest). 12 güne dağıtılır; bazıları haritanın farklı yerinde tekrar eder.

**Zorluk:** 1. gün kolay tuğla ev (temel hazır, seçimlerde 2 seçenek) ve yol. Yeni yapı tipi ilk geldiği gün kolay bir kasaba işiyle gelir. Gün ilerledikçe seçenekler 2'den 4'e, adetler 5'e çıkar, desenler AB'den ABC / AAB'ye uzar. Hayvanlar Hayvanları Besle'deki 10 hayvandır, her biri bir kez ev sahibi olur (10 ev + okul + saat kulesi = 12 gün).

**İç döşeme:** ön duvarı açık oda; rafta ~16 mobilya (yatak, masa, sandalye, lamba, halı, resim, bitki, kitaplık, oyuncak, perde, akvaryum...), sayfa sayfa. Serbest yerleştirilir, taşınır, rafa geri atılır; en fazla ~15 eşya. Hayvan her eşyaya sevinir ve odada gezinir. Haritadan her an dönülür; eşyalar kaydedilir.

**Sonsuz kasaba:** her gün rastgele bir hayvan evini yeniletir (yeni ev eskisinin yerine geçer, mobilyalar kalır) ve rastgele bir kasaba işi yeniden yapılır (çit yeniden boyanır, yeni çiçekler); 3–4 seçenek, bütün desenler.

**Teknik:** Hayvan Pastanesi'nden kopyalanıp uyarlanır, Pastane'ye dokunulmaz. Uyarlanacaklar: alet ve raf (`alet.gd`, `raf.gd`), hayvan ve yüz (`musteri.gd` → `hayvan.gd`; yeni olarak baret, `run_to`, `wave`; `musteri_yuzu.gd`, `musteri_verisi.gd` + `hayvanlar/*.tres`), `siparis_balonu.gd`, `yildizlar.gd`, `efektler.gd` (+ toz bulutu), `sesler.gd`, oyunun durum makinesi ve `run_id` / geri / F9 / `_ipucu` örüntüsü. Yeni dosyalar şunlardır:
- `ayarlar.gd` (tek yer): `Kind`, `ANIMALS`, `BUILDINGS` (adımlar, `choice`: pattern / shape / count / size / color, `easy`), `TOWN_JOBS`, `SHAPES`, `COLORS`, `FURNITURE`, `GARDEN`, `DAYS`, `ENDLESS`, eşikler, süreler, `layout()` (şantiye), `map_layout()` (arsalar ve iş yerleri), `room_layout()` (oda), `problems()`.
- `siparis.gd`: sahneden bağımsız sipariş üreticisi (`make(yapı, hayvan, gün)`, `steps`, `choice_tool`, `choice_tools`, `problems`).
- `yapi.gd`: yapıyı kodla katmanlarla çizer (çukur, temel, tuğla / kütük / panel, pencere, kapı, çatı, boya, bahçe; `to_dict` / `from_dict` harita için; `show_finished` balon için; yüksek yapılar tasarım alanına sığacak biçimde ölçeklenir).
- `kasaba.gd` (harita: arsalar, iş yerleri, dokunma), `ic_mekan.gd` (oda ve mobilya rafı), `vinc.gd` (ip ve kanca), `arka_plan.gd` (şantiye zeminleri).
- `hayvan_insaatcilari.gd/.tscn` (kök; durumlar MAP / BUILD / ROOM / TRANSITION / CELEBRATING; arayüz `ortak/arayuz_koku.tscn` altında). Geri: oda ya da şantiye → harita → ana menü.

Görseller `gorseller/svg_uret.py` ile üretilir (Besle'ninkini içe aktarır; aletler: kepçe, mikser, mala, silindir, rulo_<renk>, çekiç, tuğla_<renk>, pencere_<şekil>, kapı_<boy>, çatı_<şekil>, kütük, panel, basamak, fidan, kova, ampul, mobilyalar; `kart_usta.svg`), sesler `sesler/ses_uret.py` ile (ortak `sentez.py`: kepçe, beton, vinç, çekiç "tık", rulo, toz, kapı). Kayıt dosyası `user://hayvan_insaatcilari.cfg` (`[ilerleme] gun`; `[evler] <yapı>` = `to_dict`; `[ic] <yapı>` = eşya listesi; `[kasaba] isler`; ev ve iç döşeme sonsuz kasabada da yazılır). Oyunda yazı yoktur; yalnızca menü adı çevrilir.

**Uygulama sırası** (küçük PR'lar, dallar `emir/hayvan-insaatcilari-*`; her adımda oyun F6 ile açılıp denenir, ekran görüntüsüne bakılır)
1. İskelet + tuğla ev uçtan uca: şantiye, tek hayvan, sipariş balonu, raf; DIG / POUR / PLACE / CRANE / PAINT; bitişte hayvan eve girer. F6 ile açılır, menüde yok. Kök `CLAUDE.md` sahiplik listesine eklenir, oyun klasörüne `CLAUDE.md` konur.
2. Seçimler ve siparişler: `siparis.gd`, desen / şekil / adet / boy seçimleri, yanlış seçenek geri bildirimi; HAMMER; kütük ev ve ahır.
3. Kasaba haritası ve günler (önce 4 günlük geçici tablo), kayıt, gün sonu, `OyunBitti`, sonsuz kasaba.
4. Kasaba işleri: SMOOTH, PLANT; yol, çit, ağaç, köprü, lamba, park, çeşme, çiçek bahçesi.
5. İç döşeme: `ic_mekan.gd`, mobilya rafı, kayıt; haritadan eve dokununca açılır.
6. Ağaç ev, kuş evi, okul, saat kulesi; `DAYS` 12 güne tamamlanır.
7. Cila ve testler: `IpucuEli`, sesler, `tablo_testi.gd` (headless: tablolar, siparişler, 7 ekran oranında şantiye / harita / oda yerleşimi), `oynanis_testi.gd` (pencereli: her yapı ve iş, yanlış seçimler, iç döşeme, gün sonu, final, sonsuz kasaba, geri).
8. **Menü kartı** (ortak dosya, ayrı küçük PR, mem1nce'ye haber verilir): `oyun_listesi.gd` kaydı (`"kategori": "bulmaca"`, `"genis": true`, `"premium": true`, `"yeni": true`, ilerleme gün / 12), kapak `svg_uret.py` `GENIS_KARTLAR` (ortada kunduz usta, iki yanında evlerinin önünde mutlu hayvanlar), ortak testlere kayıt (`oyun_bitti_testi.gd`, `ekran_uyumu_testi.gd` `ADIMLAR`: harita, şantiye, oda; `ipucu_eli_testi.gd`), `python lisans_denetle.py`. CHANGELOG maddesi premium'un yayınlandığı sürümde yazılır.

### 12. Beşinci premium oyun: Hayvan Kuaförü (`oyunlar/hayvan_kuaforu/`)

**Durum:** 1. adım bitti (iskelet: salon, pedallı koltuk, saç, istek balonu, yıkama, düğüm, kesim, süsleme, ayna; her müşteriye rastgele 1-2 hizmet). 2. adım bitti (seçimli hizmetler: boya, toka, tırnak; yanlış seçimde nazik geri bildirim; 10 hayvanın saçı ve topuzu). 3. adım bitti (fön: ıslat ve kurut; bukle: desenli işaretler ve maşa göstergesi; bir ziyarette 2-3 hizmet). 4. adım bitti (12 gün × 3 müşteri, kayıt, gün yıldızları, final ekranı, sonsuz kuaför). 5. adım bitti (çıkartma albümü: saç rengi × hayvan; fotoğraf duvarı: son 3 müşterinin portresi). 6. adım bitti (`tablo_testi.gd`: tablolar, 9600 randevu, saç kaydı, 7 ekran oranında yerleşim; istek balonu yıldız şeridinden aşağı alındı, duvar çerçeveleri büyüdü). 7. adım bitti (menü kartı: ortada kuaför tavşan, iki yanda kıvırcık saçlı müşteriler; ortak testlere kayıt). Oyun hazır; kart `"premium": true` ile yalnızca debug derlemede görünür. Sahibi: **mem1nce**. Menü adı "Hayvan Kuaförü" / "Animal Salon" (öneri; tescilli sözcük yok, `lisans_denetle.py` ile denetlenir). Bu plan yalnızca oyunun kendisini kapsar; faturalama ve ebeveyn kapısı (3. bölüm) ayrı iştir. Kart, öteki premium oyunlardaki gibi `"premium": true` ile yalnızca debug derlemede görünür.

**Neden premium ve Banyo'dan farkı:** Hayvan Banyosu (ücretsiz) yıkamayı anlatır; Kuaför'de yıkama yalnızca kısa bir hizmettir, oyunun özü **saçın kendisidir**: tara, kes, kurut, bukle yap, boya, toka tak, tırnak cilala, aksesuarla süsle. Her müşteri **istediği görünümün resmini** balonda getirir; çocuk saçı o resme benzetir. **10 hayvan**, **8 hizmet**, **12 gün × 3 müşteri**, **çıkartma albümü**, **fotoğraf duvarı** ve **sonsuz kuaför** modu var. Skor, süre, can, para ve yazı yok. Makas yalnızca saça değer (kılavuz çizginin altını kesmez); jilet, sıcak ütü yanığı gibi tehlike çağrışımı yok.

**Öğrettikleri:** uzunluk (kesik çizgiye kadar kes), renk eşleştirme (boya, oje), şekil eşleştirme (toka), 1–5 sayma (düğüm, tırnak), desen (bukle sırası: AB, AAB), sıralı iş yapma. **İpucu hep görünür:** balondaki küçük portre hedef görünümü gösterir; kesimde saçta kesik çizgi, bukle sırasında tutamların dibinde küçük işaretler durur.

**Akış (bir gün = 3 müşteri)**
1. **Müşteri gelir:** soldaki kapıdan girer, ortadaki kuaför koltuğuna oturur (önden görünür, büyük baş). Çocuk koltuğun pedalına basarak koltuğu kaldırır (PUMP, kısa). Başının yanındaki balonda hedef görünümün portresi ve hizmetlerin simgeleri görünür; balon iş boyunca açık kalır.
2. **Hizmetler:** sağdaki rafta yalnızca o adımın aleti durur ve parlar (Tamirhane'nin raf düzeni). **Seçim adımlarında** (boya rengi, oje rengi, toka şekli) rafta doğru seçenekle 1–3 çeldirici olur. Yanlış seçenek müşteriye gelince müşteri nazikçe başını sallar, balondaki portre parlar, seçenek rafa döner. Ceza yok. İlk günlerde bir ziyarette 1–2 hizmet, sonraki günlerde 3 hizmet gelir.
3. **Serbest süsleme:** rafta aksesuarlar durur (fiyonk, şapka, gözlük, taç, çiçek, kalpli toka, inci kolye). Çocuk istediğini başa ya da boyna bırakır, sürükleyip taşır. En az bir aksesuardan sonra yazısız büyük **el aynası** düğmesi parlar. En fazla ~8 aksesuar.
4. **Ayna ve teslim:** müşteri aynaya bakar, sevinir, döner; fotoğraf çekilir (deklanşör), kopyası duvardaki fotoğraf duvarına uçar, albüme çıkartma gider. Müşteri koltuktan iner, sağdaki kapıdan zıplayarak çıkar.
5. 3 müşteri bitince **gün sonu** olur (12 yıldızdan biri dolar). 12. günden sonra `OyunBitti` gelir (karakter: önlüklü, taraklı kuaför tavşan `kart_kuafor.svg`), "sonsuz" düğmesiyle rastgele hayvanlar ve hizmetler başlar.

**Saç modeli** (`sac.gd`, kodla çizilir): başın tepesinde yelpaze gibi açılan 5–9 **tutam**. Her tutamın uzunluğu, rengi, bukle miktarı, düğümü, ıslaklığı, köpüğü, boya ilerlemesi ve tokası vardır. Tutamlar hafifçe sallanır (müşteri başını oynatınca, fön üfleyince). Hayvana göre saç biçimi değişir (kedide perçem, aslan yerine ayıda kabarık tepe, kuşta tepelik tüyleri, tavşanda kulak arası perçem). `to_dict` / `from_dict`: balon portresi, fotoğraf ve çıkartma için.

**Hizmetler** (günler ilerledikçe açılır; her biri 1–3 adım)
1. **Yıkama:** şampuanla sürt (köpük) → duşla durula → havluyla kurula. (Banyo'nun tam yıkaması değil; yalnızca baş, üç kısa adım.)
2. **Düğümlü saç:** tarağı düğümlü tutamın dibinden ucuna doğru çek; her düğüm bir çekişte çözülür (2–5 düğüm, sayma).
3. **Kesim:** saçta kesik çizgi (balondaki uzunluk); makası tutamların üstünden geçir, her tutam çizgiden kesilir, uç parçası yere düşer. Makas çizginin altını kesmez.
4. **Fön:** ıslak, yatık saçın üstünde fön makinesini gezdir; tutamlar kurur ve kabarır.
5. **Bukle:** maşayı tutama götürüp bir süre tut (POUR gibi gösterge dolar), tutam kıvrılır. Hangi tutamın bukleli olacağını balondaki portre ve tutamların dibindeki işaretler gösterir (desen: AB, AAB, ABB). Yanlış tutama tutulunca müşteri başını sallar, işaretler parlar.
6. **Boya:** rafta 2–4 boya kasesi [renk: balondaki portrenin saç rengi]; fırçayı tutamlarda gezdir → duşla durula. Saç yeni renge döner.
7. **Toka:** rafta 2–4 toka [şekil: yıldız, kalp, çiçek, kelebek; balonda görünen] → tutamların üstüne bırak, saç toplanır (at kuyruğu).
8. **Tırnak:** müşteri patisini koltuğun koluna koyar; rafta 2–4 oje [renk] → her tırnağa dokundur (3–5 tırnak, sayma) → kurusun diye fönle üfle (kısa).

**Zorluk:** 1. gün yalnızca yıkama, düğüm ve kesim gelir (tek hizmet; seçimlerde iki seçenek). Yeni bir hizmet ilk geldiği gün tek başına gelir. Gün ilerledikçe seçenekler 2'den 4'e, düğüm ve tırnaklar 2'den 5'e çıkar, bukle desenleri uzar. 6. günden sonra bir ziyarette 2, 9. günden sonra 3 hizmet gelir. Bir günde aynı hayvan iki kez gelmez. Hayvanlar Hayvanları Besle'deki 10 hayvandır (çizimler Pastane ve Tamirhane'deki gibi Besle'nin `svg_uret.py`'sinden; saç üstüne kodla çizilir).

**Koleksiyon**
- **Çıkartma albümü:** her hayvan × son saç rengi için bir çıkartma olur (10 × 5 renk = 50; rozette hayvan o saçla). Albümde her renk bir sayfadır. Dolu çıkartmaya dokununca hayvan saçını savurur.
- **Fotoğraf duvarı:** salonun arka duvarında son 8 müşterinin portresi, saçı ve aksesuarlarıyla durur (Tamirhane'nin panosu gibi). Kaydedilir.

**Teknik:** Tamirhane'den kopyalanıp uyarlanır, Tamirhane'ye ve öteki oyunlara dokunulmaz. Uyarlanacaklar: alet ve raf (`alet.gd`, `raf.gd`), müşteri ve yüz (`musteri.gd`: oturma, `sit` / `stand_up`, baş sallama saçı da sallar; `musteri_yuzu.gd`, `musteri_verisi.gd` + `hayvanlar/*.tres`), `album.gd`, `cikartma.gd`, `pano.gd` (fotoğraf duvarı), `ariza_balonu.gd` → `istek_balonu.gd` (portre + hizmet simgeleri), `yildizlar.gd`, `efektler.gd` (+ köpük, su, kesilen saç parçası, fön havası), `sesler.gd`, `korna.gd` → `ayna_dugmesi.gd`, oyunun durum makinesi ve `run_id` / geri / F9 / `_ipucu` örüntüsü. Yeni dosyalar şunlardır:
- `ayarlar.gd` (tek yer): `Kind` (SCRUB, SPRAY, PUMP, COMB, CUT, BLOW, HOLD, PLACE, TAP, STICK), `ANIMALS` (saç biçimi, tutam sayısı), `HAIR_COLORS`, `TOOLS`, `SHAPES`, `ACCESSORIES`, `SERVICES` (adımlar, `choice`), `CLASHES`, `DAYS`, `ENDLESS_*`, eşikler, süreler, `layout()`, `problems()`.
- `randevu.gd`: sahneden bağımsız istek üreticisi (`make(hayvan, hizmetler, gün)` → başlangıç saçı ve hedef saç, `steps`, `choice_tool(s)`, `problems`).
- `sac.gd` (tutamlar), `koltuk.gd` (pedallı koltuk), `arka_plan.gd` (salon duvarı, ayna, lambalar, iki kapı, fotoğraf duvarı yeri, zemin).

Görseller `gorseller/svg_uret.py` ile üretilir (Besle'ninkini içe aktarır; aletler: şampuan, duş, havlu, tarak, makas, fön, maşa, fırça, boya_<renk>, toka_<şekil>, oje_<renk>; aksesuarlar; `kart_kuafor.svg`), sesler `sesler/ses_uret.py` ile (ortak `sentez.py`: makas "çıt", fön uğultusu, köpük, su, maşa "fıs", tarak, deklanşör, kapı zili). Kayıt dosyası `user://hayvan_kuaforu.cfg` (`[ilerleme] gun`; `[album] <hayvan>_<renk>`; `[duvar] portreler`). Oyunda yazı yoktur; yalnızca menü adı çevrilir.

**Uygulama sırası** (küçük PR'lar, dallar `mehmet/kuafor-*`; her adımda oyun F6 ile açılıp denenir, ekran görüntüsüne bakılır)
1. İskelet + tek ziyaret uçtan uca: salon, koltuk (pedal), tek müşteri, `sac.gd`, istek balonu (portre), **Yıkama**, **Düğümlü saç**, **Kesim**; serbest süsleme, el aynası ve çıkış. F6 ile açılır, menüde yok. Kök `CLAUDE.md` sahiplik listesine eklenir, oyun klasörüne `CLAUDE.md` konur.
2. Seçimli hizmetler: **Boya** [renk], **Toka** [şekil], **Tırnak** [renk + sayma]; `randevu.gd`, yanlış seçenek geri bildirimi; 10 hayvanın saç biçimleri.
3. **Fön** ve **Bukle** [desen]; bir ziyarette 2–3 hizmet.
4. Günler (12), kayıt, `OyunBitti`, sonsuz kuaför.
5. Çıkartma albümü ve fotoğraf duvarı.
6. Cila ve testler: `IpucuEli`, sesler, `tablo_testi.gd` (headless: tablolar, randevular, 7 ekran oranında yerleşim), `oynanis_testi.gd` (pencereli: her hizmet, yanlış seçimler, gün sonu, final, sonsuz mod, geri).
7. **Menü kartı** (ortak dosya, ayrı küçük PR, emirsalihgmrk'ye haber verilir): `oyun_listesi.gd` kaydı (`"kategori": "yaratici"`, `"genis": true`, `"premium": true`, `"yeni": true`, ilerleme gün / 12), kapak `svg_uret.py` `GENIS_KARTLAR` (ortada kuaför tavşan, iki yanında yeni saçlarıyla mutlu müşteriler), ortak testlere kayıt, `python lisans_denetle.py`. CHANGELOG maddesi premium'un yayınlandığı sürümde yazılır.

### 13. Altıncı premium oyun: Hayvan Postacısı (`oyunlar/hayvan_postacisi/`)

**Durum:** 1. adım bitti (iskelet: postane ve renk anahtarı, yol ağı ve sürüş, teslim, postaneye dönüş, gün sonu). 2. adım bitti (şekil, hayvan, numara anahtarları; `posta.gd`; 12 günlük anahtar tablosu; yanlış gözde doğru anahtarın yeri parlar; siluetleri benzeyen hayvanlar aynı gün gelmez). 3. adım bitti (gişe: kutu boyu, eşya, kapaklar, bant, terazi ve pullar, mühür; paket kapıya teslim edilir). 4. adım bitti (günlerle açılan yollar ve köprü, açılış kutlaması; araba yaklaşınca kızaran trafik ışığı; ördekli yaya geçidi). 5. adım bitti (12 gün, kayıt, final ekranı: postacı pelikan, sonsuz posta). 6. adım bitti (pul albümü: 5 tür × 10 hayvan). 7. adım bitti (ipucu eli, postanede pelikan, yerleşim testi 7 oran × çentik). 8. adım bitti (menü kartı: ortada postacı pelikan, iki yanda mektuplu hayvanlar; ortak testlere kayıt). Oyun hazır; kart `"premium": true` ile yalnızca debug derlemede görünür. Sahibi: **emirsalihgmrk**. Menü adı "Hayvan Postacısı" / "Animal Mail" (öneri; İngilizcede tanınan bir karakter adını çağrıştıran "Postman" geçmez, `lisans_denetle.py` ile denetlenir). Kategori **Öğren**: paketin ilk Öğren oyunu. Bu plan yalnızca oyunun kendisini kapsar; faturalama ve ebeveyn kapısı (3. bölüm) ayrı iştir. Kart, öteki premium oyunlardaki gibi `"premium": true` ile yalnızca debug derlemede görünür.

**Neden premium ve öteki premium oyunlardan farkı:** Doktor, Pastane, Tamirhane, İnşaatçılar ve Kuaför'ün hepsi "müşteri gelir, raftan alet alınır" döngüsündedir. Bu oyunun çekirdeği **ayırma + sürüş**: postanede mektupları anahtarına göre ayır, posta arabasını kasabada yollar boyunca sürerek teslim et. 3 ekran (postane, gişe, kasaba haritası), **5 eşleştirme anahtarı** (renk, şekil, hayvan silueti, sayı, boyut), serbest sürüş, **12 gün**, günler ilerledikçe açılan yollar, trafik (ışık, yaya geçidi), **pul albümü** ve **sonsuz posta** modu var. Skor, süre, can, para ve yazı yok. Kaza da yok: araba yoldan çıkamaz, hiçbir şeye çarpmaz.

**Öğrettikleri:** renk, şekil ve gölge eşleştirme, 1–5 sayma, büyüklük (paket kutusu), harita ve yön, trafik ışığını bekleme, sıralı iş yapma.

**Akış (bir gün)**
1. **Postane (ayırma):** posta torbası boşalır, mektuplar banttan tek tek gelir. Sağdaki dolapta her evin bir gözü var. Gözün üstünde evin anahtarı görünür: evin rengi, kapısındaki şekil, ev numarası (nokta) ve sahibinin silueti. Mektubun üstünde o günün anahtarı olur: renkli zarf, şekilli pul, hayvanın yüzü ya da 1–5 nokta. Gözdeki noktalar mektuptakinden farklı düzende dizilir, böylece çocuk yalnızca deseni eşlemez, sayar. Çocuk mektubu doğru göze sürükler. Yanlış gözde göz nazikçe sallanır, doğru gözün anahtarı parlar, mektup banda döner. Ceza yok. Bir günde 4–8 mektup gelir.
2. **Gişe (paketleme, 3. günden sonra):** bir hayvan gişeye bir eşya getirir (top, çiçek, kek, oyuncak ayı...). Balonunda eşya görünür. Adımlar: doğru boyda kutu [boyut: küçük / orta / büyük; çeldiricilerle] → eşyayı kutuya koy → kapakları kapat → bantla (sürt) → teraziye koy (gösterge 1–3 ağırlık noktası gösterir) → o kadar pul yapıştır [adet] → mühür bas (dokun). Raf düzeni İnşaatçılar'daki gibidir: yalnızca o adımın aletleri durur, sırası gelen parlar. Hazırlanan paket günün dağıtımına katılır.
3. **Dağıtım (kasaba haritası):** sabit, kaydırmasız harita (tasarım alanı 1280x720, arka plan ekranı kaplar). Haritada yol ağı ve 10 ev olur (her hayvana bir ev; ev rengi, kapı şekli ve numarası postanedeki gözle aynı). Bugün posta gidecek evlerin posta kutusu bayrağı kalkar. **Sürüş:** parmak ekrandayken araba, yol ağı üstünden parmağa en yakın yol noktasına gider (sürükleme de basılı tutma da çalışır). Kavşaklarda yolu kendisi bulur, yoldan çıkmaz, hız sınırı vardır. Bir eve yaklaşınca araba durur, arabanın çantasındaki ilgili göz parlar. Çocuk mektubu posta kutusuna, paketi kapıya sürükler. Hayvan çıkar, gönderiyi açar (paketten eşya fırlar), sevinir, sesini çıkarır, kalpler uçar, albüme bir pul gider. Teslim sırası serbesttir.
4. **Gün sonu:** bütün gönderiler teslim edilince araba postaneye döner, gün yıldızı dolar (12 yıldızdan biri). 12. günden sonra `OyunBitti` gelir (karakter: şapkalı, çantalı **postacı pelikan**, yeni çizim `kart_postaci.svg`), "sonsuz" düğmesiyle rastgele gönderiler başlar.

**Büyüyen harita ve trafik**
- 1. gün haritanın yalnızca bir bölümü açıktır (3 ev). Öteki yollarda duba / bariyer, nehirde yıkık köprü durur. Bunlar günler ilerledikçe açılır: 4. gün köprü kurulur, 7. gün tepe yolu, 9. gün sahil yolu açılır. Yeni açılan yol açılışta kısa bir kutlamayla gösterilir.
- **Trafik ışığı** (5. günden sonra): kırmızıda araba ışığın önünde kendiliğinden durur, sarı yanar, yeşilde yine sürülebilir (~2 sn).
- **Yaya geçidi** (8. günden sonra): ördek ailesi geçerken araba bekler, ördekler el sallar.
- İkisi de ceza değildir, araba yalnızca bekler.

**Zorluk**
- 1–2. gün yalnızca renk anahtarı, 3 ev, 4 mektup.
- 3. gün şekil anahtarı ve gişe gelir; 5. gün hayvan silueti, 6. gün nokta (1–3).
- Gün ilerledikçe noktalar 5'e, mektuplar 8'e çıkar. Gişede kutu seçenekleri 2'den 3'e, pullar 1'den 3'e çıkar.
- Son günlerde anahtarlar karışık gelir, aynı günde birden fazla anahtar türü olur. Yeni bir anahtar ilk geldiği gün tek başına gelir.
- Hayvanlar Hayvanları Besle'deki 10 hayvandır.

**Koleksiyon:** **pul albümü**. Her hayvan × gönderi türü (renk, şekil, yüz ya da nokta mektubu, paket) için bir pul olur: 10 × 5 = 50. Albümde her tür bir sayfadır (sayfada 10 hayvanın pulu). Dolu pula dokununca hayvan sesini çıkarır.

**Teknik:** Hayvan İnşaatçıları'ndan kopyalanıp uyarlanır, İnşaatçılar'a ve öteki oyunlara dokunulmaz. Uyarlanacaklar: hayvan ve yüz (`hayvan.gd`, `hayvan_yuzu.gd`, `hayvan_verisi.gd` + `hayvanlar/*.tres`; baret yok; ev sahibi tepkileri `cheer`, `hop`, `shake_head`, `walk_to`), alet ve raf (`alet.gd`, `raf.gd`; gişe), `siparis_balonu.gd` (gişe müşterisinin balonu), `yildizlar.gd`, `efektler.gd`, `sesler.gd`, kökteki durum makinesi ve `run_id` / geri / F9 (`OyunBitti.kisayol`) / `_ipucu` örüntüsü. Albüm ve çıkartma Hayvan Pastanesi'nden (`album.gd`, `cikartma.gd`). Ortaklar: `IpucuEli`, `OyunBitti`, `EkranYardimcisi` + `ortak/arayuz_koku.tscn`, ortak geri düğmesi, `SahneGecis.geri_yakalayici`, `SesYoneticisi`. Yeni dosyalar şunlardır:
- `ayarlar.gd` (tek yer): `Kind` (SORT, BOX, PACK, FOLD, TAPE, WEIGH, STICK, STAMP, DRIVE, DELIVER), `ANIMALS`, `HOUSES` (hayvan → renk, şekil, numara, haritadaki nokta), `KEYS`, `ITEMS`, `BOXES`, `ROAD_NODES` / `ROAD_EDGES` (yol ağı, tasarım alanında), `GATES` (yol → açıldığı gün), `LIGHTS`, `CROSSINGS`, `DAYS`, `ENDLESS`, eşikler, süreler, `office_layout()`, `counter_layout()`, `map_layout()`, `problems()`.
- `yol_agi.gd`: sahneden bağımsız saf hesap: `nearest(nokta, açık yollar)`, `path(nereden, nereye)` (küçük grafta Dijkstra), `advance(yol, mesafe)`, `reachable(gün)`. Headless test edilir.
- `posta.gd`: sahneden bağımsız gönderi üreticisi: `make_day(gün, sonsuz)` → mektuplar (alıcı, anahtar, tür) + gişe siparişi, `steps(paket)`, `choice_tools`, `problems`.
- `zarf.gd` (zarfı kodla çizer: renk, pul şekli, hayvan yüzü, noktalar), `paket.gd` (kutu, kapaklar, bant, pullar, mühür; `to_dict` / `from_dict`), `postane.gd` (bant ve dolap gözleri), `harita.gd` (yollar, evler, posta kutusu bayrakları, bariyerler, köprü, ışık, ördekler), `posta_arabasi.gd` (yöne göre döner, çanta gözleri), `arka_plan.gd`.
- `hayvan_postacisi.gd/.tscn` (kök; durumlar OFFICE / COUNTER / MAP / TRANSITION / CELEBRATING; arayüz `ortak/arayuz_koku.tscn` altında). Geri: gişe ya da harita → postane → ana menü.

Görseller `gorseller/svg_uret.py` ile üretilir (Besle'ninkini içe aktarır; kutu_<boy>, bant, terazi, pul_<desen>, mühür, eşyalar, posta kutusu, araba, `kart_postaci.svg`). Gerçek bir posta şirketinin logosu, rengi ya da boynuzlu posta amblemi kullanılmaz (`LISANSLAR.md` incelemesi). Sesler `sesler/ses_uret.py` ile (ortak `sentez.py`: zarf hışırtısı, göz "tık", bant cırtı, mühür "küt", motor döngüsü, korna, posta kutusu kapağı, kapı zili; hayvan sesleri Besle'den). Kayıt dosyası `user://hayvan_postacisi.cfg` (`[ilerleme] gun`, sonsuzda yazılmaz; `[album] <hayvan>_<tür>`). Oyunda yazı yoktur; yalnızca menü adı çevrilir.

**Uygulama sırası** (küçük PR'lar, dallar `emir/hayvan-postacisi-*`; her adımda oyun F6 ile açılıp denenir, ekran görüntüsüne bakılır)
1. İskelet + tek tur uçtan uca: postane (renk anahtarı, 3 ev, 4 mektup), `yol_agi.gd`, harita ve sürüş, teslim ve hayvan tepkisi, postaneye dönüş. F6 ile açılır, menüde yok. Kök `CLAUDE.md` sahiplik listesine eklenir, oyun klasörüne `CLAUDE.md` konur.
2. Anahtarlar: şekil, hayvan silueti, nokta; `posta.gd`, yanlış göz geri bildirimi, 10 ev.
3. Gişe: BOX [boyut], PACK, FOLD, TAPE, WEIGH, STICK [adet], STAMP; paket dağıtıma katılır, kapıya bırakılır.
4. Büyüyen harita ve trafik: bariyerler, köprü, açılış kutlaması, trafik ışığı, ördekli yaya geçidi.
5. Günler (12), kayıt, gün sonu, `OyunBitti`, sonsuz posta.
6. Pul albümü.
7. Cila ve testler: `IpucuEli` (postanede mektubu göze, haritada arabayı eve, gişede sırası gelen aleti), sesler, `tablo_testi.gd` (headless: `problems()`, yol ağı bağlı mı, her gün her alıcının evi açık yoldan ulaşılabilir mi, 12 gün + sonsuz × 200 gün gönderi, 7 ekran oranında postane / gişe / harita yerleşimi), `oynanis_testi.gd` (pencereli: her anahtar, yanlış göz, gişenin bütün adımları, sürüş ve teslim, ışık ve ördek beklemesi, gün sonu, final, sonsuz mod, geri).
8. **Menü kartı** (ortak dosya, ayrı küçük PR, mem1nce'ye haber verilir): `oyun_listesi.gd` kaydı (`"kategori": "ogren"`, `"genis": true`, `"premium": true`, `"yeni": true`, ilerleme gün / 12), kapak `svg_uret.py` `GENIS_KARTLAR` (ortada postacı pelikan, iki yanında mektubunu alan mutlu hayvanlar), ortak testlere kayıt (`oyun_bitti_testi.gd`, `ekran_uyumu_testi.gd` `ADIMLAR`: postane, gişe, harita; `ipucu_eli_testi.gd`), `python lisans_denetle.py`. CHANGELOG maddesi premium'un yayınlandığı sürümde yazılır.

### 14. Yedinci premium oyun: Hayvan Spor Şenliği (`oyunlar/spor_senligi/`)

**Durum:** 1. adım bitti (iskelet: uzun atlama, üç deneme, tören ve madalya takma, rekor kaydı ve bayrağı). 2. adım bitti (soyunma odası: 10 hayvandan sporcu, forma rengi, deseni, amblemi, kafa aksesuarı; son seçim kaydedilir; dal ve tören sporcuyu formasıyla gösterir; tören bitince soyunma odasına dönülür). 3. adım bitti (çuval yarışı, yüzme, basket; dal temel sınıfı ortak katmanlarla; şenlik alanı gelene kadar dallar sırayla gelir, düdükte sıradaki dalın simgesi). 4. adım bitti (bisiklet: pedalın çevresinde daire, tepeli yol; kayak: yukarı-aşağı sürükleyerek bayrak kapıları; ortak ipucu eline daire hareketi eklendi). 5. adım bitti (şenlik alanı, 12 gün, mekân açılışları, kayıt, rekor bayrakları; 12. gün meydanda bayrak koşusu, kapanış töreni, final ekranı: kanguru antrenör, sonsuz şenlik; zorluk düzeyleri çuval, uzun atlama ve kayakta). 6. adım bitti (madalya albümü: 10 hayvan x 6 dal; madalya mekândan albüm düğmesine uçar). 7. adım bitti (cila: çentikli ekranda pedal düğmesi güvenli alana alınır; dalların kenar payı denetimi; ipucu eli, sesler ve testler önceki adımlarda eklendi). 8. adım bitti (menü kartı: ortada kanguru antrenör, iki yanda formalı ve madalyalı sporcular; ortak testlere kayıt; `MARKALAR`'a korunan adın sözcükleri). Oyun hazır; kart `"premium": true` ile yalnızca debug derlemede görünür. Sahibi: **emirsalihgmrk**. Menü adı "Hayvan Spor Şenliği" / "Animal Sports Day" (öneri; tescilli sözcük yok, `lisans_denetle.py` ile denetlenir). Kategori **Hareket**: paketin ilk Hareket oyunu. Bu plan yalnızca oyunun kendisini kapsar; faturalama ve ebeveyn kapısı (3. bölüm) ayrı iştir. Kart, öteki premium oyunlardaki gibi `"premium": true` ile yalnızca debug derlemede görünür.

**Neden premium ve öteki oyunlardan farkı:** Premium oyunların beşi "müşteri gelir, raftan alet alınır" döngüsündedir. Ücretsiz Hareket oyunları (Araba Yarışı, Zıpla Zıpla, Uçan Kuş, Kule Yapma, Meyve Topla, Köstebek) ise tek bir hareketle oynanır. Bu oyunda **7 dal** var ve her dal **farklı bir dokunma hareketiyle** oynanır. Bunlara ek olarak soyunma odasında forma giydirme, büyüyen şenlik alanı, **12 gün**, madalya töreni, **madalya albümü**, **rekor bayrakları** ve **sonsuz şenlik** modu var. **Rakip sıralaması yok:** her dalın sonunda madalya verilir; iyi oynamak yalnızca kutlamayı büyütür ve kişisel rekor bayrağını ileri taşır. Skor, süre, can, para ve yazı yok. Kaza ve düşme de yok: kaçan kapı ya da giremeyen top yalnızca bir gülümsemedir.

**Öğrettikleri:** sol ve sağ (yüzme), 1–5 sayma (basket, noktalarla gösterilir), ritim (çuval), zamanlama (uzun atlama), renk ve desen (forma), sıra bekleme ve takım (bayrak koşusu).

**Güncelleme (2026-12, uygulanan tasarım):** uzun atlama kalktı, yerine **okçuluk** geldi (basılı tut, nişan gezinir, bırakınca ok). Çuval, yüzme, bisiklet ve kayak artık **rakipli yarış** (sporcu + 3 rakip, 4 şerit, daha uzun pist); yarış bitince sıralama panosu açılır, madalya sıraya göre (1 altın, 2 gümüş, 3 bronz, 4 katılım rozeti; 4. olunca dal yeniden denenir). Basket ve okçuluk tek kişilik, madalya puana göre. Albümde hücre başına en iyi madalya. Aşağıdaki dal tablosu ilk plandır; güncel hâli `oyunlar/spor_senligi/CLAUDE.md`.

**Akış (bir gün = 2 dal + tören)**
1. **Şenlik alanı (merkez):** sabit, kaydırmasız harita (tasarım alanı 1280x720; arka plan ekranı kaplar). Haritada 6 mekân (pist, kum havuzu, yüzme havuzu, basket sahası, bisiklet yolu, karlı tepe), soyunma odası, tören kürsüsü ve albüm düğmesi olur. Kapalı mekânın önünde kurdele ve balonlar durur, açıldığı gün kısa bir açılış kutlaması yapılır. Günün iki dalı parlar, sırası serbesttir. Rekoru olan mekânın önünde, rekoru kıran hayvanın yüzüyle bir rekor bayrağı durur.
2. **Soyunma odası:** dolaplarda 10 hayvan bekler, çocuk birine dokunur. Sonra formayı seçer: renk (8), desen (düz, yatay çizgi, puantiye, yıldızlı, yarım), göğüste amblem (yıldız, kalp, şimşek, çiçek, nota; rakam yok), aksesuar (ter bandı, şapka, gözlük, fiyonk). Yazısız büyük "hazır" düğmesi (düdük). Son kullanılan forma hazır gelir, böylece hızlı geçilebilir.
3. **Dal:** 30–60 sn. Başlama düdüğü çalar, arkadaş hayvanlar tribünde tezahürat yapar (yarışmazlar).
4. **Tören:** sporcu kürsüye çıkar, çocuk madalyayı sürükleyip sporcunun boynuna takar. Konfeti ve alkış olur, albüme madalya gider. Rekor kırıldıysa bayrak mekânın önüne dikilir ve kutlama büyür.
5. İki dal bitince **gün sonu** olur (12 yıldızdan biri dolar). 12. gün **bayrak koşusu** ve **kapanış töreni** (konfeti, balon, bütün sporcular kürsüde) yapılır, sonra `OyunBitti` gelir (karakter: düdüklü, şapkalı **kanguru antrenör**, yeni çizim `kart_antrenor.svg`). "Sonsuz" düğmesiyle sonsuz şenlik başlar.

**Dallar ve hareketler** (`ayarlar.gd` `Kind`)

| Dal | Hareket | Nasıl | Rekor |
|---|---|---|---|
| Çuval yarışı (pist) | TAP | her dokunuşta çuvalla bir hop; ritimde dokunulursa (halka küçülünce) süper hop ve yıldız | süper hop sayısı |
| Uzun atlama (kum) | HOLD_RELEASE | basılı tutunca koşar ve hızlanır (hız şeridi); bırakınca tahtadan atlar. Faul yok: erken bırakırsa da tahtada atlar. Kumda iz kalır | mesafe |
| Yüzme (havuz) | ALTERNATE | ekranın sol ve sağ yarısına sırayla dokun (iki büyük kulaç simgesi sırayla parlar); aynı taraf üst üste gelirse küçük ilerler, ceza yok | – |
| Basket (saha) | FLING | topu sürükle, bırak; kesik noktalı yörünge ön izlemesi var, pota cömert; 3–5 atış, giren atış nokta olarak yanar | giren atış |
| Bisiklet (tepe yolu) | CIRCLE | pedalın çevresinde parmakla daire çiz; çevirdikçe ilerler, yokuşta yavaşlar, inişte kendiliğinden kayar; geri kayma yok | – |
| Kayak (karlı tepe) | STEER | kayakçı kendiliğinden kayar, parmağı yukarı aşağı sürükleyerek şerit değiştirir, bayrak kapılarından geçer; kaçan kapıda ceza yok | geçilen kapı |
| Bayrak koşusu (12. gün, pist) | TAP + HANDOFF | günlerde seçilen 4 sporcu sırayla koşar (TAP), çocuk sopayı sıradakinin eline sürükler | – |

Her dal bitirilebilir: dokunulmazsa ilerlemez, `IpucuEli` gösterir. Basket ve kayak atışlar / yol bitince kendiliğinden biter; hiç basket girmese de madalya verilir.

**Zorluk** (`DAYS`, 12 gün)
- 1.–6. gün her gün bir dal açılır (çuval, uzun atlama, yüzme, basket, bisiklet, kayak). Yeni dal kolay ayarla ve daha önce açılmış bir dalla birlikte gelir.
- 7.–11. gün dallar zorlaşır ve karışık gelir: basket potası uzaklaşır, sonra yavaşça sağa sola kayar; kayak kapıları sıklaşır; bisiklet yolunda yokuş artar; çuval ritmi hızlanır; uzun atlamada kumda hedef bayrakları olur.
- 12. gün bayrak koşusu ve kapanış.
- **Sonsuz şenlik:** her gün rastgele 2 dal, zorluk en üst düzeyin biraz altında; rekorlar yazılır.
- Hayvanlar Hayvanları Besle'deki 10 hayvandır.

**Koleksiyon**
- **Madalya albümü:** her hayvan × dal çifti için bir madalya olur (10 × 6 = 60; bayrak koşusu sayılmaz). Albümde her dal bir sayfadır. Madalyanın ortasında hayvanın yüzü, şeritte dalın simgesi olur. Dolu madalyaya dokununca hayvan zıplar, sesini çıkarır. Bu, her hayvanı her dalda denemeye teşvik eder.
- **Rekor bayrakları:** şenlik alanında mekânların önünde (çuval, uzun atlama, basket, kayak); bayrakta rekoru kıran hayvanın yüzü.

**Marka ve güvenlik:** Uluslararası büyük spor oyunlarının korunan adı, beş halka ve meşale kullanılmaz; ateş yok, kapanışta konfeti ve balon olur. Formalarda gerçek spor markası çağrışımı (üç paralel şerit, kıvrık tik) yok. `lisans_denetle.py` `MARKALAR` listesine korunan adın sözcükleri eklenir (menü kartı PR'ında), gerekçe `LISANSLAR.md`'ye yazılır.

**Teknik:** Hayvan Postacısı'ndan kopyalanıp uyarlanır, Postacı'ya ve öteki oyunlara dokunulmaz. Uyarlanacaklar: hayvan ve yüz (`hayvan.gd`; yeni `run`, `swim`, `ride`, `ski` pozları, gövde önden çizilir, koşarken zıplar; `hayvan_yuzu.gd`, `hayvan_verisi.gd` + `hayvanlar/*.tres`, forma için yeni alanlar `head_center_y`, `head_size`, `torso_width`), `album.gd` + `pul.gd` → `madalya.gd`, `yildizlar.gd`, `efektler.gd` (+ su sıçraması, kar tozu, kum bulutu, konfeti), `sesler.gd` (döngüler: pedal, kayak hışırtısı), kökteki durum makinesi ve `run_id` / geri / F9 (`OyunBitti.kisayol`) / `_ipucu` örüntüsü. Parabol atlama hesabı Zıpla Zıpla'nın `kurbaga.gd`'sinden, paralaks kayan arka plan onun `arka_plan.gd`'sinden uyarlanır. Araba Yarışı mem1nce'nindir, ona dokunulmaz. Ortaklar: `IpucuEli`, `OyunBitti`, `EkranYardimcisi` + `ortak/arayuz_koku.tscn`, ortak geri düğmesi (çift dokunuşlu; çocuk dallarda ekrana sürekli dokunur), `SahneGecis.geri_yakalayici`, `SesYoneticisi`, `ortak/suruklenebilir.gd` (madalya ve sopa). Yeni dosyalar şunlardır:
- `ayarlar.gd` (tek yer): `Kind`, `ANIMALS`, `EVENTS` (mekân, hareket, zorluk düzeylerinin ayarları), `VENUES` (haritadaki yerler, açıldığı gün), `KIT_COLORS`, `KIT_PATTERNS`, `EMBLEMS`, `ACCESSORIES`, `DAYS`, `ENDLESS`, `RECORD_EVENTS`, süreler, `field_layout()`, `locker_layout()`, `podium_layout()`, `event_layout(dal)`, `problems()`.
- `hesap.gd`: sahneden bağımsız saf hesap (headless test edilir): atlama mesafesi (hız → mesafe, tekdüze artan), basket yörüngesi ve giriş toleransı, daire çizme açısı → pedal turu, kayak şeridi ve kapı geçişi, çuval ritim penceresi.
- `forma.gd`: formayı kodla çizer (renk, desen, amblem, aksesuar; forma bir sözlüktür, `normalize`; atlet gövde elipsine oturur, genişliği `torso_width`, aksesuar kafa ölçülerine göre).
- `dallar/dal.gd` (temel sınıf: `start(sporcu, forma, zorluk)`, `touch_down` / `touch_move` / `touch_up` / `cancel`, `finished(sonuç)` sinyali, `hint()` ipucu eli için) ve her dal için bir dosya: `cuval.gd`, `uzun_atlama.gd`, `yuzme.gd`, `basket.gd`, `bisiklet.gd`, `kayak.gd`, `bayrak_kosusu.gd`.
- `senlik_alani.gd` (harita, mekânlar, kurdeleler, rekor bayrakları), `soyunma_odasi.gd`, `kursu.gd` (tören: kürsü, madalyayı boyna takma), `tribun.gd` (tezahürat eden arkadaşlar), `arka_plan.gd` (mekân zeminleri: pist, kum, havuz, saha, tepe yolu, kar).
- `spor_senligi.gd/.tscn` (kök; durumlar FIELD / LOCKER / EVENT / PODIUM / TRANSITION / CELEBRATING; arayüz `ortak/arayuz_koku.tscn` altında). Geri: dal → soyunma odası → şenlik alanı → ana menü (dalın ortasında geri basılırsa dal iptal olur, madalya verilmez).

Görseller `gorseller/svg_uret.py` ile üretilir (Besle'ninkini içe aktarır; çuval, top, pota, bisiklet, kayak takımı, bayrak kapısı, sopa, madalya, düdük, kurdele, `kart_antrenor.svg`, menü kapağının parçaları), sesler `sesler/ses_uret.py` ile (ortak `sentez.py`: düdük, alkış ve tezahürat, su sıçraması, top sekmesi, file "fıs", pedal cırcırı, kar hışırtısı, çuval hopu, kum "pof", madalya "çın", gün sonu, final; hayvan sesleri Besle'den). Müzik yok. Kayıt dosyası `user://spor_senligi.cfg` (`[ilerleme] gun`, sonsuzda yazılmaz; `[album] <hayvan>_<dal>`; `[rekor] <dal>` = değer ve hayvan; `[forma] son`). Oyunda yazı yoktur; yalnızca menü adı çevrilir.

**Uygulama sırası** (küçük PR'lar, dallar `emir/spor-senligi-*`; her adımda oyun F6 ile açılıp denenir, ekran görüntüsüne bakılır)
1. İskelet + tek dal uçtan uca: kök sahne, sabit sporcu (kedi, düz forma), **Uzun atlama** (HOLD_RELEASE, `hesap.gd`, kum izi), tören ve madalya takma. F6 ile açılır, menüde yok. Kök `CLAUDE.md` sahiplik listesine eklenir, oyun klasörüne `CLAUDE.md` konur.
2. Soyunma odası ve forma: hayvan seçimi, `forma.gd`, 10 `.tres`'e kafa ölçüleri ve `torso_width`, son formanın kaydı.
3. Dallar: **Çuval** (TAP + ritim), **Yüzme** (ALTERNATE), **Basket** (FLING + yörünge).
4. Dallar: **Bisiklet** (CIRCLE), **Kayak** (STEER).
5. Şenlik alanı ve günler (12), mekân açılışları, kayıt, gün sonu, rekor bayrakları, bayrak koşusu, kapanış, `OyunBitti`, sonsuz şenlik.
6. Madalya albümü.
7. Cila ve testler: `IpucuEli` (her dalın hareketi; madalyayı boyna sürükleme), sesler, `tablo_testi.gd` (headless: `problems()`, `hesap.gd` sınırları, her zorlukta her dalı bir bot bitirebiliyor mu, 7 ekran oranı × çentik için harita / soyunma / dal / kürsü yerleşimi), `oynanis_testi.gd` (pencereli: her dal, rekor, gün sonu, final, sonsuz mod, ortada geri, kayıtların yedeklenmesi).
8. **Menü kartı** (ortak dosya, ayrı küçük PR, mem1nce'ye haber verilir): `oyun_listesi.gd` kaydı (`"kategori": "hareket"`, `"genis": true`, `"premium": true`, `"yeni": true`, ilerleme gün / 12), kapak `svg_uret.py` `GENIS_KARTLAR` (ortada kanguru antrenör, iki yanında madalyalı sporcular), ortak testlere kayıt (`oyun_bitti_testi.gd`, `ekran_uyumu_testi.gd` `ADIMLAR`: alan, soyunma, dal; `ipucu_eli_testi.gd`), `MARKALAR`'a korunan adın sözcükleri, `python lisans_denetle.py`. CHANGELOG maddesi premium'un yayınlandığı sürümde yazılır.

### 15. Sekizinci premium oyun: Hayvan İtfaiyesi (`oyunlar/hayvan_itfaiyesi/`)

**Durum:** Oyun hazır (8 adımın hepsi): altı olay (ağaçta kedi, yanan çöp kutusu, dumanlı pencere, çatıda hayvan, su basmış bodrum, köprüde kurtarma), kavşak, iki olaylı çağrılar, 12 gün, kayıt, final, sonsuz itfaiye, rozet albümü, teşekkür panosu. Menüde geniş kartla duruyor, ama `"premium": true` olduğu için satın alma altyapısı gelene kadar yalnızca debug derlemede görünür. Sahibi: **mem1nce**. Menü adı "Hayvan İtfaiyesi" / "Animal Fire Station" (tescilli sözcük yok, `lisans_denetle.py` ile denetlenir). Kategori **Hareket** (merdiven, hortum, sürüş; Hayvan Spor Şenliği ile aynı kategoride, ondan farkı: yarış / dal yok, kurtarma görevleri). Bu plan yalnızca oyunun kendisini kapsar; faturalama ve ebeveyn kapısı (3. bölüm) ayrı iştir. Kart, öteki premium oyunlardaki gibi `"premium": true` ile yalnızca debug derlemede görünür.

**Neden premium ve öteki premium oyunlardan farkı:** Doktor, Pastane, Tamirhane ve Kuaför'de müşteri tezgâha gelir, iş yerinde yapılır. Burada **itfaiye olay yerine gider**: istasyonda alarm çalar, çocuk itfaiyeciyi hazırlar, kırmızı araç sirenle mahalleye gider, olay yerinde **merdiveni uzatıp döndürür, hortumu yöneltir, su basıncını pompalar**. Ekran olay yerine göre değişir (ağaç, ev, köprü, göl kıyısı). **6 olay türü**, **12 gün × 3 çağrı**, **kahraman rozeti albümü**, **istasyondaki teşekkür panosu** ve **sonsuz itfaiye** modu var. Skor, süre, can, para ve yazı yok.

**Güvenlik ve ton:** Yangınlar küçük, sevimli ve yüzlüdür (kızgın değil, şaşkın küçük alevler; söndürülünce "pıf" diye dumana dönüp kaybolur). Kimse yaralanmaz, korkutucu ses ya da görüntü yoktur; çağıran hayvan endişeli ama gülümser. Oyun, çocuğa yangında kendisinin değil itfaiyenin müdahale ettiğini gösterir (çocuk itfaiyecidir; hiçbir sahnede çocuk karakter ateşe yaklaşmaz, kibrit / çakmak görünmez). İtfaiye ekibi tanınan bir çizgi film ekibini çağrıştırmaz: benekli köpek yavrusu ekibi, isimli karakterler, rozet / logo yok; araç düz kırmızı, üstünde yalnızca simge (su damlası) var.

**Öğrettikleri:** yükseklik ve sayma (merdiveni kata göre uzat: 1–4. kat, pencerenin yanındaki noktalar), açı ve hedef (hortumu aleve yönelt), 1–5 sayma (alev sayısı), renk eşleştirme (hortumu aynı renkteki yangın musluğuna bağla), sıralı iş yapma, sabır (basılı tutup pompalamak), giysi sırası (kask, ceket, çizme).

**Akış (bir gün = 3 çağrı)**
1. **İstasyon ve alarm:** itfaiye istasyonu içeriden görünür (kırmızı araç, askıda ekipman, direk). Alarm lambası döner, çan çalar. Duvardaki küçük ekranda **çağrı balonu** belirir: çağıran hayvanın yüzü ve olayın simgesi (ağaçta kedi, yanan çöp kutusu, pencerede duman...). Balon çağrı boyunca köşede açık kalır.
2. **Hazırlan (kısa):** itfaiyeci (günün ekip üyesi, Besle'nin 10 hayvanından biri) direkten kayarak iner. Askıdaki takımı (kask, ceket, çizme bir arada) tek sürüklemeyle itfaiyeciye bırakınca hepsi giyilir. 1. günden sonra seçenekli: doğru beden çizme [büyüklük] ya da çağrıya uygun alet (balta değil: halat, kurtarma ağı, fener) [seçim].
3. **Yola çık:** itfaiyeci araca biner, kapı açılır. Çocuk siren düğmesine dokunur (siren çalar, ışıklar yanar), araç kendiliğinden mahalleye gider; yolda çocuk direksiyon gibi davranan büyük oka dokunarak kavşakta yön seçer (çağrı balonundaki evin rengi kavşak tabelasında, 2 seçenek; yanlış yön ceza değil: araç kısa bir tur atıp kavşağa döner). Kısa sürer (~10 sn).
4. **Olay yeri:** olay türünün adımları (aşağıda). Sırası gelen düğme / alet parlar.
5. **Teşekkür:** çağıran hayvan sevinir, kalpler uçar, itfaiyeciye sarılır; fotoğraf çekilir ve istasyondaki teşekkür panosuna uçar; çağıran hayvandan albüme bir rozet gider. Araç istasyona döner.
6. 3 çağrı bitince **gün sonu** (12 yıldızdan biri dolar). 12. günden sonra `OyunBitti` gelir (karakter: kasklı, hortumlu itfaiyeci ayı `kart_itfaiyeci.svg`), "sonsuz" düğmesiyle rastgele çağrılar başlar.

**Araç ve aletler** (`itfaiye_araci.gd`, kodla çizilir; Tamirhane `arac.gd` birim ölçülü çizim örüntüsü)
- **Merdiven:** aracın üstünde; çocuk merdivenin ucunu tutup yukarı sürükleyince **uzar** (bölümler tek tek "klak" diye açılır) ve **döner** (kök noktası etrafında). Ucundaki sepette itfaiyeci durur. Merdiven yalnızca yolun ve binaların izin verdiği açıda döner (çarpmaz, sınırda durur).
- **Hortum:** sepetteki ya da yerdeki hortumun ucu parmağın gösterdiği yöne döner; parmak basılıyken su akar (parçacıklar, yay çizen su). Su yalnızca **su deposu doluyken** akar: depo göstergesi aracın yanında; boşalınca pompa kolu parlar.
- **Pompa / musluk:** yangın musluğuna hortumu bağla [renk] → kolu aşağı yukarı pompala (Tamirhane PUMP) → depo dolar.
- **Kurtarma ağı, halat, fener, fan**: olay türüne göre rafta.

**Olaylar** (günler ilerledikçe açılır; her biri 2–4 adım)
1. **Ağaçta kedi (ya da sincap, kuş):** merdiveni dalın yanına uzat ve döndür → sepetteki itfaiyeci hayvanı alır (hayvana dokun) → merdiveni indir → hayvan sahibine koşar. Dal yüksekliği günle artar.
2. **Yanan çöp kutusu / mangal:** hortumu musluğa bağla [renk] → pompa → hortumu alevlere yönelt; her alev ıslandıkça küçülür, söner, dumana döner (1–5 alev, sayma) → kalan dumanı fanla dağıt.
3. **Pencerede duman (evde yangın):** merdiveni doğru kata uzat [kat: balonda ve binada noktalar, 1–4] → sepetteki itfaiyeci pencereyi açar (dokun) → hortumla içerideki alevleri söndür (pencereden görünür) → içerideki hayvanı (ya da oyuncağını) sepete al, indir.
4. **Çatıda mahsur kalan:** merdiveni çatının kenarına uzat, döndür → hayvan sepete geçer → indir. Rüzgârlı günde çatıdaki balonlar uçuşur, merdiven onlara değmeden ilerler (ceza yok; değince balon kenara kayar).
5. **Su basmış bodrum:** emme pompasını pencereye koy → kolu pompala, su seviyesi iner (gösterge) → çıkan eşyaları (top, kitap, ayıcık) kuruması için ipe as (sürükle).
6. **Göle düşen yavru / sıkışmış ördek (köprü):** kurtarma ağını ya da halatı seç [seçim] → köprüden aşağı sallandır (ipi sürükle) → hayvan tutunur → yukarı çek (aşağı yukarı sürükleme). Su hep sığ ve sakin; boğulma çağrışımı yok (yavru yüzer simidin üstünde neşeyle bekler).

**Zorluk:** 1. gün yalnızca ağaçta kedi ve çöp kutusu (tek adım seçimsiz; alev 1–2, merdiven kısa). Yeni olay ilk geldiği gün tek başına gelir. Gün ilerledikçe alevler 5'e, kat 4'e, musluk / ekipman seçenekleri 2'den 4'e çıkar, kavşak tabelası gelir (4. gün). 8. günden sonra iki olay bir arada (ör. pencerede duman + ağaçta kedi aynı sokakta). Bir günde aynı çağıran iki kez gelmez. Hayvanlar Hayvanları Besle'deki 10 hayvandır (çizimler Kuaför'deki gibi Besle'nin `svg_uret.py`'sinden; kask, ceket kodla / SVG ile üstüne).

**Koleksiyon**
- **Kahraman rozeti albümü:** her çağıran hayvan × olay türü için bir rozet (10 × 6 = 60; kalkan biçimli rozette hayvanın yüzü ve olayın simgesi; Spor Şenliği'nin madalyalarıyla karışmasın diye madalya değil). Albümde her olay türü bir sayfadır. Dolu rozete dokununca hayvan sesini çıkarır, rozet parlar.
- **Teşekkür panosu:** istasyonun duvarında son 6 çağrının fotoğrafı (kurtarılan hayvan + itfaiyeci, olayın simgesiyle). Kaydedilir.

**Teknik:** Tamirhane ve Hayvan Kuaförü'nden kopyalanıp uyarlanır, onlara ve öteki oyunlara dokunulmaz. Uyarlanacaklar: alet ve raf (`alet.gd`, `raf.gd`), hayvan ve yüz (Kuaför `musteri.gd`: tepkiler, `walk_in` / `walk_out`, aksesuar yerine kask / ceket / çizme), `album.gd`, `cikartma.gd` (rozet), Tamirhane `pano.gd` (teşekkür panosu), Kuaför `istek_balonu.gd` → `cagri_balonu.gd` (çağıranın yüzü + olay simgesi + adım simgeleri), `yildizlar.gd`, `efektler.gd` (+ su akışı, duman, söndürülen alev "pıf", siren ışığı), `sesler.gd` (döngü sesi), durum makinesi ve `run_id` / geri / F9 (`OyunBitti.kisayol`) / `_ipucu` örüntüsü. Ortaklar: `IpucuEli`, `OyunBitti`, `EkranYardimcisi` + `ortak/arayuz_koku.tscn`, ortak geri düğmesi, `SahneGecis.geri_yakalayici`, `SesYoneticisi`. Yeni dosyalar şunlardır:
- `ayarlar.gd` (tek yer): `Kind` (DRESS, SIREN, ROUTE, EXTEND, AIM, SPRAY, PUMP, CONNECT, TAP, DRAG, HANG), `ANIMALS`, `GEAR` (kask, ceket, çizme bedenleri), `INCIDENTS` (adımlar, `choice`, sahne), `SCENES` (ağaç, ev, çatı, bodrum, köprü, çöp kutusu: hedef noktaları, kat yükseklikleri), `HYDRANT_COLORS`, `DAYS`, `ENDLESS_*`, eşikler (merdiven uzama / dönme sınırları, alev başına su, pompa yolu), süreler, `station_layout()`, `scene_layout()`, `problems()`.
- `cagri.gd`: sahneden bağımsız çağrı üreticisi (`make(gün, sıra)` → çağıran, olay(lar), alev sayısı, kat, musluk rengi, seçenekler; `steps`, `choice_tools`, `problems`).
- `merdiven.gd` (uzayan ve dönen merdiven, sepet; uç noktası, çarpışma sınırları; saf hesap kısmı headless test edilir), `hortum.gd` (su yayı: basit balistik parçacıklar, değdiği alevi ıslatır), `alev.gd` (yüzlü küçük alev: boy 1 → 0, duman), `itfaiye_araci.gd`, `istasyon.gd` (iç mekân, alarm, direk), `olay_yeri.gd` (sahne çizimi: SCENES'e göre ağaç / ev / çatı / bodrum / köprü), `yol.gd` (kavşaklı kısa sürüş).
- `hayvan_itfaiyesi.gd/.tscn` (kök; durumlar STATION / DRESS / DRIVE / SCENE / TRANSITION / CELEBRATING; arayüz `ortak/arayuz_koku.tscn` altında). Geri: olay yeri ya da yol → istasyon → ana menü.

Görseller `gorseller/svg_uret.py` ile üretilir (Besle'ninkini içe aktarır; kask, ceket, çizme_<beden>, hortum ucu, musluk_<renk>, pompa, fan, kurtarma ağı, halat, fener, olay simgeleri `olay_<ad>`, rozet, `kart_itfaiyeci.svg`; araç, merdiven, alevler, binalar kodla çizilir). Sesler `sesler/ses_uret.py` ile (ortak `sentez.py`: yumuşak siren (iki ton, kısık ve kısa), alarm çanı, su akışı döngüsü, "pıf" sönme, merdiven "klak", pompa, direkten kayma "vıjjj", kapı; hayvan sesleri Besle'den). Siren hiçbir zaman yüksek / uzun değildir (çocuk kulağı; `SesYoneticisi` seviyesi). Kayıt dosyası `user://hayvan_itfaiyesi.cfg` (`[ilerleme] gun`, sonsuzda yazılmaz; `[album] <hayvan>_<olay>`; `[pano] fotograflar`). Oyunda yazı yoktur; yalnızca menü adı çevrilir.

**Uygulama sırası** (küçük PR'lar, dallar `mehmet/itfaiye-*`; her adımda oyun F6 ile açılıp denenir, ekran görüntüsüne bakılır)
1. İskelet + tek çağrı uçtan uca: istasyon ve alarm, çağrı balonu, giyinme (kask, ceket, çizme), siren ve kısa sürüş (kavşaksız), olay yeri **Ağaçta kedi** (`merdiven.gd`: uzat, döndür, al, indir), teşekkür ve dönüş. F6 ile açılır, menüde yok. Kök `CLAUDE.md` sahiplik listesine eklenir, oyun klasörüne `CLAUDE.md` konur.
2. Su: musluk [renk] ve pompa, depo göstergesi, `hortum.gd`, `alev.gd`; **Yanan çöp kutusu** [alev sayısı] ve fan.
3. Ev ve kat: **Pencerede duman** [kat], **Çatıda mahsur**; merdivenin binaya çarpmama sınırları; `cagri.gd`, seçenekli ekipman, yanlış seçim geri bildirimi.
4. **Su basmış bodrum**, **Köprüde kurtarma** [ağ / halat]; kavşaklı yol [renk tabelası]; iki olaylı çağrılar.
5. Günler (12), kayıt, gün sonu, `OyunBitti`, sonsuz itfaiye.
6. Rozet albümü ve teşekkür panosu.
7. Cila ve testler: `IpucuEli` (giyinmede ekipmanı itfaiyeciye, olay yerinde merdiven ucunu hedefe, hortumu aleve), sesler, `tablo_testi.gd` (headless: `problems()`, merdivenin her sahnede her hedefe çarpmadan ulaşabildiği, 12 gün + sonsuz için yüzlerce çağrı, 7 ekran oranında istasyon / yol / olay yeri yerleşimi), `oynanis_testi.gd` (pencereli: her olay, yanlış seçimler, boş depo, gün sonu, final, sonsuz mod, geri).
8. **Menü kartı** (ortak dosya, ayrı küçük PR, emirsalihgmrk'ye haber verilir): `oyun_listesi.gd` kaydı (`"kategori": "hareket"`, `"genis": true`, `"premium": true`, `"yeni": true`, ilerleme gün / 12), kapak `svg_uret.py` `GENIS_KARTLAR` (ortada itfaiyeci ayı, iki yanında kurtarılan mutlu hayvanlar, merdivenli kırmızı araç), ortak testlere kayıt (`oyun_bitti_testi.gd`, `ekran_uyumu_testi.gd` `ADIMLAR`: istasyon, olay yeri, albüm; `ipucu_eli_testi.gd`), `python lisans_denetle.py` (itfaiye temalı tanınan çizgi film adları `MARKALAR`'a eklenir). CHANGELOG maddesi premium'un yayınlandığı sürümde yazılır.

### 16. Dokuzuncu premium oyun: Hayvan Denizaltısı (`oyunlar/hayvan_denizaltisi/`)

**Durum:** Oyun hazır (8 adımın hepsi): altı görev (ağa takılmış kaplumbağa, deniz temizliği, karanlık mağara, kaybolan yavru, batık sandık, mercan bahçesi), alet rafı, parmakla sürüş, şamandıra ipleri ve sürpriz, akıntı, iki görevli dalışlar, 12 gün, kayıt, final, sonsuz dalış, keşif albümü (12 canlı), kabuk ipi; tablo ve oynanış testleri. Menüde Hayvan İtfaiyesi'nin altında geniş kartla duruyor, ama `"premium": true` olduğu için satın alma altyapısı gelene kadar yalnızca debug derlemede görünür. Sahibi: **mem1nce**. Menü adı "Hayvan Denizaltısı" / "Animal Submarine" (tescilli sözcük yok, `lisans_denetle.py` ile denetlenir). Kategori **Hareket** (denizaltıyı parmakla sürmek, kıskaç, fener). Bu plan yalnızca oyunun kendisini kapsar; faturalama ve ebeveyn kapısı (3. bölüm) ayrı iştir. Kart, öteki premium oyunlardaki gibi `"premium": true` ile yalnızca debug derlemede görünür.

**Neden premium ve öteki oyunlardan farkı:** Balık Tutma'da çocuk kayıktan olta atar, su yüzeyinin altına inmez. Burada **çocuk denizaltıyı denizin içinde sürer**: limandan dalar, ekran aşağı doğru kayar (sığ, güneşli su → mercan bahçesi → loş derinlik), denizaltı parmağı yumuşakça izler. Her dalışta bir **görev** vardır: ağa dolanan kaplumbağayı kurtarmak, çöp toplamak, kaybolan yavruyu annesine götürmek, karanlık mağarada saklanan ahtapotu fenerle bulmak, batık sandığı balonla yüzeye çıkarmak, mercan bahçesini onarmak. **6 görev türü**, **12 gün × 3 dalış**, **deniz canlıları keşif albümü** (fotoğraf makinesiyle), **limandaki deniz kabuğu rafı** ve **sonsuz dalış** modu var. Skor, süre, can, para, oksijen göstergesi ve yazı yok.

**Güvenlik ve ton:** Deniz aydınlık ve sakindir; köpek balığı, ısıran / kovalayan canlı, boğulma, oksijen bitmesi, çarpınca hasar yoktur (denizaltı kayaya değince yumuşakça seker, "boing"). Derinlik "loş" olur ama korkutucu karanlık olmaz (fenerin dışı koyu lacivert, hep biraz görünür). Çöp ve ağ görevleri denizi korumayı anlatır, suçlamaz. **Tanınan bir çizgi filmi çağrıştırmaz**: hayvan ekibiyle deniz canlılarını kurtaran bir dizi bilinir; bu yüzden üniformalı / amblemli ekip, ahtapot biçimli üs, balık biçimli araç filosu, isimli karakterler yoktur. Denizaltı tek, yuvarlak gövdeli, **turuncu-turkuaz** (sarı değil), lombozlu, pervaneli sade bir araçtır; ekip yalnızca günün kaptanıdır. Tanınan balık / deniz karakterlerine (palyaço balığı + mavi cerrah ikilisi, deniz kızı, sünger) benzeyen çizim yapılmaz.

**Öğrettikleri:** yön ve yer (yukarı / aşağı / sağ / sol, derinlik), 1–5 sayma (düğüm, çöp, ışıltı), renk eşleştirme (mercan, işaret şamandırası), büyüklük (yavruyu kendi annesine), sıralı iş yapma, sabır (basılı tutup balon şişirmek), deniz canlılarının adları yerine görünüşleri ve sesleri (albüm), çevre bilinci (çöp denize atılmaz, ağ canlıya dolanır).

**Akış (bir gün = 3 dalış)**
1. **Liman:** iskelede denizaltı bekler; günün kaptanı (Besle'nin 10 hayvanından biri) yüzerken takılan dalgıç gözlüğüyle (kask değil, yuvarlak cam başlık) iskelede durur. Bir deniz canlısı (kaplumbağa, yunus yavrusu, ahtapot...) suyun içinden kafasını çıkarır ve **görev balonu** açılır: canlının yüzü + görevin simgesi (+ gerekiyorsa sayı noktaları / renk). Balon dalış boyunca köşede kalır.
2. **Hazırlan (kısa):** kaptanı denizaltının kapağına sürükle (biner, kapak kapanır). 2. günden sonra raftaki aletlerden görevin istediğini denizaltıya sürükle [seçim]: kıskaç, fener, kaldırma balonu, makas (ağ için; yuvarlak uçlu), file (çöp için). Yanlış alet nazikçe rafa döner.
3. **Dalış:** halkaya (dalış düğmesi) dokun: kabarcıklar, denizaltı batar, ekran aşağı kayar. Çocuk denizaltıyı **parmağıyla sürer** (parmak neredeyse denizaltı oraya süzülür; hız sınırlı, yumuşak dönüş, pervane kabarcıkları). Görev yerine giden yolu **renkli şamandıra ipleri** gösterir (balondaki renk; 4. günden sonra iki renk, yanlış iple gidilen yer çıkmaz sokak değil, küçük bir sürprizle (kabuk / canlı) döner).
4. **Görev yeri:** görevin adımları (aşağıda). Sırası gelen alet / nesne parlar.
5. **Teşekkür:** canlı sevinir, takla atar, kabarcık kalpler çıkar; görev yerinde bulunan **deniz kabuğu** limandaki rafa gider. Denizaltı yüzeye çıkar (yüzeye çıkma kısa, kendiliğinden).
6. **Fotoğraf (her dalışta, isteğe bağlı):** dalışta yanından geçen canlılara (balık sürüsü, denizatı, denizanası, yengeç...) fotoğraf düğmesiyle dokununca flaş, canlı albüme girer. Kaçırmanın cezası yok.
7. 3 dalış bitince **gün sonu** (12 yıldızdan biri dolar). 12. günden sonra `OyunBitti` (karakter: cam başlıklı, el sallayan kaptan ayı `kart_kaptan.svg`), "sonsuz" düğmesiyle rastgele dalışlar.

**Denizaltı ve aletler** (`denizalti.gd`, kodla çizilir; birim ölçülü)
- **Sürüş:** hedef parmak; ivme ve en çok hız sınırı, sağa / sola dönünce gövde yumuşakça döner, hafif yukarı aşağı salınım. Kayalar / deniz tabanı / yüzey sınırdır (değince yumuşak geri itme). Akıntı (7. günden sonra) çok hafif yana iter, ok biçimli kabarcıklarla görünür.
- **Kıskaç:** denizaltının önünde katlanır kol; hedef nesnenin yanında **kola dokununca** uzanıp tutar, dokununca bırakır.
- **Fener:** denizaltının önünden çıkan ışık konisi; loş derinlikte koninin içi aydınlık, dışı koyu lacivert (tam karanlık değil).
- **Kaldırma balonu:** nesneye bağla, **basılı tutarak şişir** (Tamirhane / İtfaiye pompa örüntüsü), şişince nesne yavaşça yükselir.
- **Makas (yuvarlak uçlu) ve file:** ağ düğümlerine dokununca kesilir; file çöpleri toplar.

**Görevler** (günler ilerledikçe açılır; her biri 2–4 adım)
1. **Ağa dolanan kaplumbağa:** kaplumbağanın yanına sür → makasla ağın düğümlerine dokun (1–5 düğüm, sayma) → ağ çözülür, kaplumbağa yüzerek teşekkür eder → ağı kıskaçla al, sepete koy.
2. **Deniz temizliği:** filedeki denizaltıyla dibe in → çöpleri (şişe, kutu, eski terlik) kıskaçla tut, denizaltının arkasındaki sepete bırak (1–5 çöp) → balıklar geri gelir, mercan renklenir.
3. **Kaybolan yavru:** yosun ormanında saklanan yavruyu (yunus / balina / fok) bul (yosunları iterek aralanır) → yavru denizaltının arkasından gelir → onu **aynı renk / büyüklükteki annesine** götür (2–3 anne arasından) [eşleştirme].
4. **Karanlık mağara:** fener seç [seçim] → mağaraya gir, feneri gezdir → saklanan ahtapotu ve parıldayan yavru balıkları bul (1–5 ışıltı, sayma) → ahtapot ışığa sevinir, mağaradan çıkışa eşlik eder.
5. **Batık sandık:** kum içindeki sandığı kıskaçla çıkar (dokun, kum kalkar) → kaldırma balonunu bağla, basılı tutup şişir → sandık yüzeye çıkar, içinden kabuklar ve oyuncaklar (kayıp oyuncak sahibine: iskeledeki hayvan).
6. **Mercan bahçesi:** solmuş mercanların yanına sür → balondaki renkteki yavru mercanları (sepetten) doğru renkli yuvalara sürükle [renk] → bahçe canlanır, balıklar döner.

**Zorluk:** 1. gün yalnızca kaplumbağa ve temizlik (alet seçimi yok, 1–2 düğüm / çöp, sığ su). Yeni görev ilk geldiği gün tek başına gelir. Gün ilerledikçe sayılar 5'e, derinlik loşa, alet seçenekleri 2'den 4'e, şamandıra ipleri ikiye (4. gün), akıntı (7. gün) çıkar. 9. günden sonra bazı dalışlarda iki görev (ör. temizlik + kaplumbağa aynı yerde). Bir günde aynı canlı iki kez çağırmaz.

**Canlılar ve ekip:** Kaptanlar Hayvanları Besle'nin 10 hayvanıdır (çizimler Besle'nin `svg_uret.py`'sinden, İtfaiye'deki gibi; cam başlık SVG ile üstüne). Deniz canlıları yeni çizilir (oyunun `gorseller/svg_uret.py`): görev canlıları kaplumbağa, yunus yavrusu, balina yavrusu, fok yavrusu, ahtapot; albüm canlıları denizatı, denizanası, yengeç, denizyıldızı, kirpi balığı, vatoz, ışıltılı fener balığı, balık sürüsü, ahtapot, kaplumbağa, yunus (12; Balık Tutma'nın balık türleriyle karışmasın diye balıklar az, öteki canlılar çok). Yüzleri sevimli ve gülümser; hiçbiri tanınan bir karaktere benzemez.

**Koleksiyon**
- **Keşif albümü:** 12 deniz canlısı (fotoğrafı çekilmemişler gölge). Dolu fotoğrafa dokununca canlı küçük bir hareket yapar ve sesini çıkarır (kabarcık, vıkvık). Albüm sağ üstteki düğmeyle açılır (İtfaiye `album.gd` örüntüsü).
- **Kabuk rafı:** limandaki rafta görevlerden gelen deniz kabukları ve oyuncaklar (görev türü başına bir çeşit; son 8). Kaydedilir.

**Teknik:** Hayvan İtfaiyesi'nden kopyalanıp uyarlanır (o oyun mem1nce'nin; ona ve öteki oyunlara dokunulmaz). Uyarlanacaklar: `ayarlar.gd` / `cagri.gd` örüntüsü (→ `gorev.gd`), hayvan ve yüz (`hayvan.gd`, `hayvan_yuzu.gd`, `hayvan_verisi.gd`), `cagri_balonu.gd` (→ `gorev_balonu.gd`), `takim.gd` (aletler), `pompa.gd` (balon şişirme), `album.gd`, `pano.gd` (→ `kabuk_rafi.gd`), `yildizlar.gd`, `efektler.gd` (+ kabarcık), `sesler.gd`, durum makinesi, `run_id`, geri, F9 (`OyunBitti.kisayol`), `_ipucu`, testler. Ortaklar: `IpucuEli`, `OyunBitti`, `EkranYardimcisi` + `ortak/arayuz_koku.tscn`, ortak geri düğmesi, `SahneGecis.geri_yakalayici`, `SesYoneticisi`. Yeni dosyalar:
- `ayarlar.gd` (tek yer): `Kind` (BOARD, CHOOSE, DIVE, STEER, CUT, GRAB, DROP, LIGHT, INFLATE, PLANT, LEAD), `ANIMALS`, `CREATURES` (görev ve albüm canlıları), `MISSIONS` (sahne, adımlar, alet), `MISSION_ORDER`, `DOUBLE_PAIRS`, `TOOLS`, `BUOY_COLORS`, `DAYS`, `ENDLESS_LEVEL`, sürüş ayarları (hız, ivme, akıntı), derinlik katmanları, süreler, `layout()`, `problems()`.
- `gorev.gd` (sahneden bağımsız görev üreticisi: `make`, `make_day`, `steps`, `problems`).
- `denizalti.gd` (sürüş, kıskaç, fener konisi, pervane), `deniz.gd` (derinlikle değişen renk, ışık hüzmeleri, kabarcıklar, kum, kaya, yosun, mercan; ekran genişliğince), `canli.gd` (deniz canlısı: yüzme, sevinme, takip etme), `ag.gd` (düğümlü ağ), `kaldirma_balonu.gd`.
- `hayvan_denizaltisi.gd/.tscn` (kök; ekranlar liman / dalış / görev yeri; durumlar TRANSITION / PLAYING / CELEBRATING; arayüz `ortak/arayuz_koku.tscn` altında). Geri: dalış → liman → ana menü.

Görseller `gorseller/svg_uret.py` ile (Besle'ninkini içe aktarır; cam başlık, aletler `alet_*`, görev simgeleri `gorev_*`, deniz canlıları `canli_*`, çöpler, kabuklar, `kart_kaptan.svg`; denizaltı, deniz, kayalar kodla). Sesler `sesler/ses_uret.py` (ortak `sentez.py`: kabarcık, pervane döngüsü (kısık), dalış "blup", yüzeye çıkış, kıskaç "çıt", makas, balon şişirme, flaş, canlı sesleri; yumuşak ve kısa). Kayıt `user://hayvan_denizaltisi.cfg` (`[ilerleme] gun`, sonsuzda yazılmaz; `[album] <canli>`; `[raf] kabuklar`). Oyunda yazı yoktur; yalnızca menü adı çevrilir.

**Uygulama sırası** (küçük PR'lar, dallar `mehmet/denizalti-*`; her adımda oyun F6 ile açılıp denenir, ekran görüntüsüne bakılır)
1. İskelet + tek dalış uçtan uca: liman, görev balonu, kaptanı denizaltıya bindirme, dalış düğmesi, parmakla sürüş (`denizalti.gd`, `deniz.gd`: sığ su), görev **Ağa dolanan kaplumbağa** (makas, düğüm sayısı), teşekkür, yüzeye çıkış. F6 ile açılır, menüde yok. Kök `CLAUDE.md` sahiplik listesine eklenir, oyun klasörüne `CLAUDE.md` konur.
2. Kıskaç ve sepet: **Deniz temizliği** [çöp sayısı]; çarpma sınırları (kaya, taban, yüzey).
3. Fener ve derinlik: **Karanlık mağara** [ışıltı sayısı]; alet seçimi (raf, yanlış alet geri döner); `gorev.gd`.
4. **Kaybolan yavru** [anne eşleştirme, takip], **Batık sandık** [balon şişirme]; şamandıra ipleri [renk]; iki görevli dalışlar.
5. **Mercan bahçesi** [renk yuvaları]; günler (12), kayıt, gün sonu, `OyunBitti`, sonsuz dalış; akıntı.
6. Fotoğraf makinesi ve keşif albümü; limandaki kabuk rafı.
7. Cila ve testler: `IpucuEli` (her adım), sesler, `tablo_testi.gd` (headless: `problems()`, her görev yerine sürülebildiği, 12 gün + sonsuz için binlerce görev, 7 ekran oranında yerleşim), `oynanis_testi.gd` (pencereli: her görev uçtan uca, yanlış seçimler, gün sonu, final, sonsuz, geri, albüm).
8. **Menü kartı** (ortak dosya, ayrı küçük PR, emirsalihgmrk'ye haber verilir): `oyun_listesi.gd` kaydı (`"kategori": "hareket"`, `"genis": true`, `"premium": true`, `"yeni": true`, ilerleme gün / 12), kapak `svg_uret.py` `GENIS_KARTLAR` (ortada denizaltı ve kaptan ayı, iki yanında mutlu deniz canlıları, kabarcıklar), ortak testlere kayıt (`oyun_bitti_testi.gd`, `ekran_uyumu_testi.gd` `ADIMLAR`), `python lisans_denetle.py` (denizaltı / deniz temalı tanınan çizgi film ve şarkı adları `MARKALAR`'a eklenir). CHANGELOG maddesi premium'un yayınlandığı sürümde yazılır.

### 17. Onuncu premium oyun: Hayvan Dedektifi (`oyunlar/hayvan_dedektifi/`)

**Durum:** Oyun hazır (7 adımın hepsi); kart `"premium": true` ile yalnızca debug derlemede görünür. 1. adım bitti (iskelet: büro, park, büyüteç ve örtüler, 3 şüpheli ve ayak izi ipucu, buluş ve eşyayı sahibine verme; vakalar art arda gelir; F6 ile açılır, menüde yok). 2. adım bitti (`vaka.gd` çok ipuçlu eleme: ayak izi, tüy yumağı, yiyecek kırıntısı, aksesuar parçası; şüphelilerde şapka / atkı / gözlük / fiyonk; 3-6 şüpheli; yanlış seçimde ipucunun hayvandaki karşılığı balonda; 12 günlük tablo). 3. adım bitti (mutfak, bahçe, plaj, oyuncak odası, kamp gecesi; örtüler ve sürprizler; fırçayla toz, yırtık fotoğraf, fenerle gece araması). 4. adım bitti (12 gün × 2 vaka, gün yıldızları ve gün sonu kutlaması, kayıt, final ekranı: dedektif baykuş, sonsuz dedektiflik, F9). 5. adım bitti (iz defteri: 10 hayvan x ayak izi / tüy / yiyecek; vaka panosu: son 8 vakanın polaroidi, büyük pano). 6. adım bitti (`tablo_testi.gd`; büyüteç ve şüpheli sırası çentikten uzak; ipucu eli, sesler ve oynanış testi önceki adımlarda). 7. adım bitti (menü kartı: ortada dedektif baykuş, iki yanda eşyasına kavuşan hayvanlar; ortak testlere kayıt; `MARKALAR`'a dedektif karakterlerinin adları). Sahibi: **emirsalihgmrk**. Menü adı "Hayvan Dedektifi" / "Animal Detective" (öneri; tescilli sözcük yok, `lisans_denetle.py` ile denetlenir). Kategori **Bulmaca** (İnşaatçılar'dan sonra ikinci Bulmaca premium oyunu). Bu plan yalnızca oyunun kendisini kapsar; faturalama ve ebeveyn kapısı (3. bölüm) ayrı iştir. Kart, öteki premium oyunlardaki gibi `"premium": true` ile yalnızca debug derlemede görünür.

**Neden premium ve öteki oyunlardan farkı:** Premium oyunların çoğu "müşteri gelir, raftan alet alınır" döngüsündedir; burada alet rafı yoktur. Çekirdek **gözlem + eleme**: olay yerinde büyüteçle gizli ipuçları aranır, sonra ipuçlarına göre şüpheli sırası daralır ve sonunda tek hayvan kalır (küme mantığı). Bir vaka 4 ekrandır (büro → olay yeri → şüpheli sırası → buluş). **6 olay yeri**, **7 etkileşim türü**, **4 ipucu türü**, **12 gün × 2 vaka**, **iz defteri**, **vaka panosu** ve **sonsuz dedektiflik** modu var. Skor, süre, can, para ve yazı yok.

**Ton ve güvenlik:** Hırsızlık, suç, polis, kelepçe ve hapis yok. Eşyayı bir arkadaş izinsiz **ödünç almıştır**, masum bir nedenle (sincap topla oynuyordur, kuş şapkayı yuva yapmıştır). Yakalanan hayvan utanır (kızaran yanaklar, ter damlası, aşağı bakar) ve eşyayı utanarak geri verir; sahibi onu affeder, iki hayvan barışıp birlikte oynar: oyun izin istemeyi, paylaşmayı ve affetmeyi anlatır. Elenen hayvanlar gülümseyip el sallayarak oturur. Pipo yok. Tanınan dedektif karakterlerine benzeyen çizim yok (ünlü romanın kahramanı, pembe kedi, alet dolu pardösülü müfettiş, minibüslü köpek ekibi, çocuk dedektif); dedektif kasketi düzdür, ekose / kulaklı değil. Adlar menü kartı PR'ında `MARKALAR`'a eklenir, gerekçe `LISANSLAR.md`'ye yazılır.

**Öğrettikleri:** gözlem ve dikkat, sınıflandırma ve eleme (birden fazla özelliğe göre süzme), hayvanların ayak izleri, tüyleri ve en sevdiği yiyecekler (Hayvanları Besle'ye köprü), renk, sıralı düşünme, paylaşma.

**Akış (bir vaka)**
1. **Büro:** kapı çalar, sahibi üzgün yüzle girer; balonunda kaybolan eşya görünür (balon vaka boyunca köşede kalır). Büroda dedektif baykuş ve duvarda vaka panosu durur. Çocuk büyük yazısız "yola çık" düğmesine (büyüteç) dokunur.
2. **Olay yeri:** sabit, kaydırmasız sahne (tasarım alanı 1280x720, arka plan ekranı kaplar). Sahnede 1–3 gizli ipucu ve birkaç örtü (çalı, yastık, kum tepesi, kutu) olur. Bazı örtülerin altından yalnızca sürpriz çıkar (kurbağa zıplar, kelebek uçar); ceza yok. Bulunan ipucu üstteki **ipucu şeridine** kart olarak uçar. Hepsi bulununca şüpheli sırasına geçilir.
3. **Şüpheli sırası:** 3–6 hayvan önden görünür, her birinde rastgele bir aksesuar olur (renkli şapka, atkı, gözlük, fiyonk). İpucu kartları sırayla parlar; çocuk ipucuna **uyan** her hayvana dokunur, dokunulan öne adım atar. Uyanların hepsi seçilince uymayanlar el sallayıp banka oturur. Uymayana dokunulursa hayvan nazikçe başını sallar ve ipucunun yeri hayvanın üstünde gösterilir (ayağını kaldırıp tabanını gösterir, tüyü parlar, düşünce balonunda sevdiği yiyecek çıkar, aksesuarı parlar). Sonraki ipucu kalanlar arasında uygulanır; son ipucundan sonra tek hayvan kalır.
4. **Buluş:** ödünç alan eşyayı arkasından çıkarır, masum nedenini kısa bir animasyonla gösterir. Çocuk eşyayı sahibine sürükler; sahibi sevinir, ikisi birlikte oynar, kalpler uçar. Flaş patlar, vakanın fotoğrafı büro panosuna asılır, iz defterine kayıt düşer.
5. İki vaka bitince **gün sonu** olur (12 yıldızdan biri dolar). 12. günden sonra `OyunBitti` gelir (karakter: kasketli, büyüteçli **dedektif baykuş**, yeni çizim `kart_dedektif.svg`), "sonsuz" düğmesiyle sonsuz dedektiflik başlar.

**Etkileşim türleri** (`ayarlar.gd` `Kind`)

| Tür | Nasıl | Nerede |
|---|---|---|
| SCAN tara | büyüteci sahnede gezdir; gizli ipucu yalnızca camın içinde görünür, üstünde kısa tutunca bulunur | her olay yeri |
| LIFT kaldır | örtüye dokun; çalı aralanır, yastık kalkar, kum dağılır | her olay yeri |
| DUST toz sür | fırçayı camın / kapının üstünde sürt; pati izi belirir (Doktor'daki sürtme gibi) | 5. günden sonra |
| LAMP fener | kamp gecesinde ekran loş, parmağın çevresinde ışık halkası | kamp (10. gün) |
| PIECES parça | yırtık fotoğrafın 2–4 parçasını yerine sürükle; fotoğrafta ödünç alanın aksesuarı görünür | oyuncak odası (9. gün) |
| PICK seç | ipucuna uyan şüphelilere dokun | şüpheli sırası |
| RETURN teslim | eşyayı sahibine sürükle | buluş |

**İpucu türleri** (hayvanın özellikleri `TRAITS`'te; aksesuarlar vaka başına rastgele)
- **Ayak izi:** pati (kedi, köpek, ayı, panda), toynak (inek), kuş ayağı (kuş), uzun ayak (tavşan), el (maymun, sincap), minik pati (fare). Sonraki günlerde boy da sayılır (büyük / küçük).
- **Tüy:** hayvanın rengi (turuncu, kahverengi, beyaz, gri, siyah-beyaz, kızıl, mavi kuş tüyü).
- **Yiyecek kırıntısı:** hayvanın Besle'deki yiyeceği (havuç, kemik, muz, peynir, fındık, bal, bambu, ot, tohum, balık); görseller Besle'den.
- **Aksesuar parçası:** şapka, atkı, gözlük, fiyonk; son günlerde rengiyle. Aynı türden iki hayvan olsa da tek çözümü bu ipucu mümkün kılar.

**Olay yerleri** (günlerle açılır, `PLACES`): park (1), mutfak (3), bahçe (5), plaj (7), oyuncak odası (9), kamp gecesi (10). Her yerin tasarım biriminde gizli nokta listesi, örtüleri ve sürprizleri olur. Kayıp eşyalar (`ITEMS`): top, şapka, uçurtma, oyuncak ayı, kova-kürek, kitap, davul, balon, kaşık; her birinin masum neden animasyonu var, olmayanda genel "oynuyordu" animasyonu.

**Zorluk** (`DAYS`, 12 gün)
- 1–2. gün: park, 3 şüpheli, 1 ipucu (ayak izi; türler belirgin farklı), yalnızca SCAN ve LIFT.
- 3–4. gün: mutfak ve yiyecek ipucu, 4 şüpheli, 2 ipucu. 5–6. gün: bahçe, tüy ipucu, DUST. 7–8. gün: plaj, aksesuar ipucu, 5 şüpheli. 9. gün oyuncak odası ve PIECES, 10. gün kamp ve LAMP.
- 11–12. gün: 6 şüpheli, 3 ipucu, aksesuar + renk, yerler karışık.
- Yeni ipucu türü ilk geldiği gün tek başına gelir. **Sonsuz:** rastgele yer, 4–6 şüpheli, 2–3 ipucu.
- Hayvanlar Hayvanları Besle'deki 10 hayvandır. Sahibi aynı vakada şüpheli olmaz.

**Koleksiyon**
- **İz defteri** (albüm): her hayvanın bir sayfası, sayfada üç kayıt: ayak izi, tüy, yiyecek (10 × 3 = 30). Kayıt, o hayvanın o türdeki ipucu bir vakada bulununca dolar. Sayfadaki hayvana dokununca sesini çıkarır; kazanılmamış kayıt kesik çizgili siluettir.
- **Vaka panosu:** büro duvarında son 8 vakanın fotoğrafı (sahibi, eşya ve ödünç alan bir arada), renkli iplerle bağlı. Dokununca fotoğraf büyür, hayvanlar el sallar. Kaydedilir.

**Teknik:** Hayvan Spor Şenliği'nden kopyalanıp uyarlanır (hayvanlar önden çizilir, kafa ölçüleri hazır); Şenlik'e ve öteki oyunlara dokunulmaz. Uyarlanacaklar: `hayvan.gd` (yeni pozlar `step_forward`, `sit_down`, `show_foot`, `think` (yiyecek balonu), `reveal_item`, `play_with`), `hayvan_yuzu.gd`, `hayvan_verisi.gd` + `hayvanlar/*.tres` (`head_center_y`, `head_size`, `torso_width`), `forma.gd` `draw_accessory` → `aksesuar.gd` (şapka, gözlük, fiyonk + yeni atkı; renkli), `yildizlar.gd`, `efektler.gd`, `sesler.gd`, kökteki durum makinesi ve `run_id` / geri / F9 (`OyunBitti.kisayol`) / `_ipucu` örüntüsü. Albüm Hayvan Postacısı'nın `album.gd`'sinden (`iz_defteri.gd`). Ortaklar: `IpucuEli`, `OyunBitti`, `EkranYardimcisi` + `ortak/arayuz_koku.tscn`, ortak geri düğmesi, `SahneGecis.geri_yakalayici`, `SesYoneticisi`, `ortak/suruklenebilir.gd` + `surukleme_girdisi.gd` (büyüteç, fırça, parça, eşya). Yeni dosyalar şunlardır:
- `ayarlar.gd` (tek yer): `Kind`, `ANIMALS`, `TRAITS`, `FOOTPRINTS`, `FURS`, `FOODS`, `ACCESSORIES`, `ACCESSORY_COLORS`, `ITEMS`, `PLACES`, `CLUE_KINDS`, `DAYS`, `ENDLESS`, süreler, `office_layout()`, `scene_layout(yer)`, `lineup_layout(n)`, `reveal_layout()`, `problems()`.
- `vaka.gd`: sahneden bağımsız vaka üreticisi (headless test edilir): `make_case(gün tanımı)` → sahibi, eşya, ödünç alan, şüpheliler ve aksesuarları, sıralı ipuçları, yer, gizli noktalar; `matches(hayvan, ipucu)`, `filter`, `problems(vaka)` (tek çözüm, her ipucu en az bir hayvanı eler, son küme yalnızca ödünç alan, sahibi şüpheli değil).
- `ipucu.gd` (ayak izi, tüy, kırıntı, aksesuar parçası ve ipucu kartı statik çizimleri), `buro.gd`, `olay_yeri.gd` (yer çizimleri, örtüler, sürprizler), `buyutec.gd`, `mercek.gdshader` (camın içini gösteren küçük canvas_item shader'ı; fener halkası da bununla), `parca.gd`, `supheli_sirasi.gd`, `bulus.gd`, `pano.gd`, `arka_plan.gd`.
- `hayvan_dedektifi.gd/.tscn` (kök; durumlar OFFICE / SCENE / LINEUP / REVEAL / TRANSITION / CELEBRATING; arayüz `ortak/arayuz_koku.tscn` altında). Geri: olay yeri / şüpheli sırası → büro → ana menü; vaka bellekte kalır, büroda "yola çık" kaldığı yerden açar.

Görseller `gorseller/svg_uret.py` ile üretilir (Besle'ninkini içe aktarır; `kart_dedektif` (baykuş), eşyalar, büyüteç, fırça, fener, örtüler, sürpriz canlılar, menü kapağının parçaları; yiyecekler Besle'den). Sesler `sesler/ses_uret.py` ile (ortak `sentez.py`: büyüteç "tın", bulundu "ding", çalı hışırtısı, fırça, fener "tık", flaş, kâğıt, öne adım, oturma, `hayir`, sayfa, gün sonu, final; hayvan sesleri Besle'den). Müzik yok. Kayıt dosyası `user://hayvan_dedektifi.cfg` (`[ilerleme] gun`, sonsuzda yazılmaz; `[defter] <hayvan>_<tür>`; `[pano] vakalar`). Oyunda yazı yoktur; yalnızca menü adı çevrilir.

**Uygulama sırası** (küçük PR'lar, dallar `emir/hayvan-dedektifi-*`; her adımda oyun F6 ile açılıp denenir, ekran görüntüsüne bakılır)
1. İskelet + tek vaka uçtan uca: büro, park, SCAN + LIFT, 3 şüpheli + ayak izi ipucu, PICK, buluş + RETURN. F6 ile açılır, menüde yok. Oyun klasörüne `CLAUDE.md` konur.
2. `vaka.gd` ve eleme: dört ipucu türü, aksesuarlar (`aksesuar.gd`), 3–6 şüpheli, yanlış seçim geri bildirimi.
3. Olay yerleri: mutfak, bahçe, plaj, oyuncak odası, kamp; DUST, LAMP, PIECES; sürprizler.
4. Günler (12), kayıt, gün sonu, `OyunBitti` (baykuş), sonsuz dedektiflik.
5. İz defteri ve vaka panosu.
6. Cila ve testler: `IpucuEli`, sesler, `tablo_testi.gd` (headless: `problems()`, 12 gün + sonsuz × 500 vaka, hepsinin çözümü tek; gizli noktalar tasarım alanında, dokunma alanları ≥120 px; 7 ekran oranı × çentik için büro / olay yeri / sıra / buluş yerleşimi), `oynanis_testi.gd` (pencereli: her etkileşim, yanlış seçim, gün sonu, final, sonsuz mod, ortada geri, defter ve pano, kayıtların yedeklenmesi).
7. **Menü kartı** (ortak dosya, ayrı küçük PR, mem1nce'ye haber verilir): `oyun_listesi.gd` kaydı (`"kategori": "bulmaca"`, `"genis": true`, `"premium": true`, `"yeni": true`, ilerleme gün / 12), kapak `svg_uret.py` `GENIS_KARTLAR` (ortada dedektif baykuş, iki yanında eşyasına kavuşan mutlu hayvanlar), ortak testlere kayıt (`oyun_bitti_testi.gd`, `ekran_uyumu_testi.gd` `ADIMLAR`, `ipucu_eli_testi.gd`), tanınan dedektif karakterlerinin adları `MARKALAR`'a, `python lisans_denetle.py`. CHANGELOG maddesi premium'un yayınlandığı sürümde yazılır.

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

**Durum:** plan (14 Aralık 2026), kod yok. Reklam ekleme kararı verildi; ağ, yerleşim ve sıklık kararları aşağıdaki açık sorularda. Sahibi: **emirsalihgmrk** (Play Console ve AdMob hesabı). Menü, `SahneGecis` ve gizlilik metinleri ortak olduğu için mem1nce'ye haber verilir.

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
- **Bouncy Zoo Plus alınmışsa hiç reklam gösterilmez** (`Premium.acik_mi()`). Plus ekranına "reklamsız" maddesi eklenir; paketin değerini artırır.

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
- `.playstore/listing.md` ve Play Console: kısa / tam açıklamadaki "reklamsız" ifadeleri, özellikler listesi, "Reklamlar: Evet", Veri güvenliği formu, Aileler formu, IARC soruları. **`.playstore/premium_surumu.md`'de hazırlanan premium metinleri "reklamsız" diyor**; reklamlar premium'la birlikte ya da ondan önce çıkarsa bu metinler de yeniden yazılır (4. bölüm).
- 1. bölümdeki "Abonelik yok, reklam yok" ve 4. bölümdeki "'Reklamsız' vurgusu korunur" maddeleri güncellenir.
- `CHANGELOG.md`'ye TR + EN madde.

**Uygulama sırası** (küçük PR'lar, dallar `emir/reklam-*`)
1. AdMob hesabı, uygulama kaydı ve reklam birimleri (kod dışı); eklentinin seçimi ve lisans incelemesi.
2. `ortak/reklam.gd` + sahte mod + `reklam_testi.gd`; menüye dönüşte ara reklam.
3. Eklenti, Android derlemesi, manifest kontrolü (AD_ID), çocuklara yönelik ayarlar; telefonda test reklamlarıyla deneme.
4. `lisans_denetle.py` kuralları, metinler ve Play Console formları; dahili test, sonra kademeli yayın.

**Açık sorular**
- Reklam ağı AdMob mu olacak?
- Yerleşim: yalnızca menüye dönüşte ara reklam mı, yoksa başka yerler de mi? Sıklık ne olacak?
- Reklamsızlık Bouncy Zoo Plus'a mı dahil olacak, yoksa ayrı bir "reklamları kaldır" ürünü mü olacak?
- Reklamlar premium sürümle birlikte mi, ondan önce mi, sonra mı çıkacak?
