# Tamirhane

4-8 yaş, **yatay** ekran, hiç yazı yok, **premium** oyun (plan: kök `ROADMAP.md` 10. bölüm). Müşteri hayvan aracını soldaki garaj kapısından sürerek getirir, platformun üstünde durur. Sürücü araçtan iner ve aracın solunda bekler. Başının yanındaki balonda arızaların simgeleri görünür. Çocuk arızaları adım adım giderir: sağdaki rafta yalnızca o adımın aleti durur ve parlar, çocuk onu tutup araca sürükler. Bütün arızalar bitince süsleme başlar: rafta çıkartmalar durur, en az bir çıkartmadan sonra korna parlar. Kornaya dokununca müşteri sevinir ve araca biner. Araç "dıt dıt" diye öter, egzozundan kalpler çıkarak sağdaki kapıdan çıkar (test sürüşü). Sonra yeni müşteri gelir. Skor, süre, can, para yok.

- **Çamurlu**: süngerle lekeleri ov (çamur köpüğe döner) → hortumla köpüğü yıka (su damlaları kalır) → bezle kurula.
- **İnik lastik**: lastik basık, araç o yana eğik. Pompanın ucunu lastiğe yakın tut, aşağı yukarı pompala (her vuruşta hava puf). Lastik dolunca "pış" sesi gelir ve çan çalar.
- **Kırık far**: raf boş; kırık camı parmakla tutup çek (az çekilip bırakılırsa yerine döner) → rafta 3 far (`CHOICES`), boş yuvanın şeklindeki farı tak → bezle sil, far yanar.
- **Göçük**: vantuzu göçüğe götür (yapışır), parmağı uzaklaştır (göçük yarıya iner) → çekiçle kaldırıp indirerek vur (`TAP_HITS`; astar görünür) → rafta 3 sprey, aracın rengindekiyle boya.
- **Çizik**: zımparala (astar görünür) → aracın rengindeki spreyle boya → cilala (parıltılar).

Seçim adımlarında hiçbir seçenek parlamaz; ipucu araçta: boş far yuvası doğru şekli, gövde doğru rengi gösterir. Yanlış seçenek araca gelince müşteri nazikçe başını sallar, ipucu yeri sarı parlar (`vehicle.flash`), balon zıplar, alet rafa döner.

**Durum (2b: seçimli arızalar):** beş araç (`VEHICLE_ORDER`), beş arıza sırayla (`FAULT_ORDER`: çamurlu, inik, kırık far, göçük, çizik), ziyaret başına bir arıza; araç her turda bir kayar (`vehicle_for`); aynı hayvan art arda gelmez. Arıza balonu müşterinin başının üstünde. Sıradaki: 2c patlak lastik. Planın kalan adımları ROADMAP 10. bölümde: seçimli arızalar ve diğer araçlar, iki arızalı ziyaretler, günler / kayıt / final, albüm ve pano, menü kartı. `yildizlar.gd` (Doktor kopyası) 4. adımda gün yıldızları için duruyor, şimdilik sahnede yok. Müzik yok. Geri: ana menüye çıkar. Sahibi: mem1nce.

- **Ayarların yeri (tek yer): `ayarlar.gd`**:
  - `Kind`: etki türleri (şimdilik SCRUB, SPRAY, PUMP, STICK).
  - `ANIMALS`, `COLORS` / `COLOR_ORDER` (araç renkleri: açık, ana, koyu).
  - `VEHICLES` (boy `length`, tekerler `wheels`: konum ve boy), `VEHICLE_ORDER`, `WHEELS` (teker boylarının yarıçapı).
  - `STICKERS`, `STICKER_TOOL`.
  - `TOOLS`: tür, görselin uç noktası `tip`, araç birimine oranla genişlik, döngü sesi `loop`, raftaki simgenin büyütmesi `icon`.
  - `FAULTS`: her arızanın adımları; `kind` + `tool` + hedef aşama (`"mud"` / `"foam"` / `"wet"` / `"tire"`). `FAULT_ORDER`.
  - Eşikler: `MUD` (leke sayısı aralığı), `SPOT_PATH` (bir leke aşaması için sürtme yolu, birim), `SPOT_REACH`, `PUMP_PATH` / `PUMP_STROKE`, `PLACE_HOLD`, `MAX_STICKERS`, `MAX_STEP`.
  - Süreler: `HINT_DELAY`, `CELEBRATION_TIME`, `DRIVE_IN_TIME`, `DRIVE_OUT_TIME`.
  - `layout(ekran, tasarım alanı, sağ pay, geri düğmesi)`: araç birimi, platform, askı panosu (en uzun aracın tavanının üstünde), müşteri, korna (aracın sağ altında), raf (sağ kenarda, alanın tam yüksekliğinde ortalı; geri düğmesi solda olduğu için onun altından başlamaz), sol kapı. Dar ekranda raf yaklaşırsa araç sola kayar.
  - `problems()`: açılışta denetlenir.
- **İş emri: `is_emri.gd`** (sahneden bağımsız):
  - `make(araç, hayvan, arızalar)` → `{"animal", "vehicle", "color", "faults", "wheel", "mud"}`. `wheel`: inik teker; `mud`: lekeler.
  - `steps(iş emri)`: arızaların adımları (`"fault"` anahtarıyla), sonda süsleme (STICK).
  - `problems(iş emri)`.
- **Yapı**:
  - `tamirhane.gd/.tscn` (GarageGame):
    - Durumlar TRANSITION / PLAYING / CELEBRATING.
    - Akış: `_next_customer` (araç soldan girer, zıplar; sürücü başı camdan kaybolur, müşteri kapıdan iner, balon açılır) → `_start_step`.
    - Etkiler: `_rub` (sünger / hortum / bez: aletin ucu lekenin yakınında gezdikçe aşama ilerler; hortum su da püskürtür), `_pump` (tekere 1,7 yarıçap yakın dikey hareket basıklığı azaltır), `_stick` (çıkartmayı bırakınca ya da `PLACE_HOLD` bekleyince yapışır; araç dışına bırakılanı rafa döner).
    - Bitiş: `_finish_step` (arıza bitince balonda yeşil tik) → `_test_drive` (müşteri sevinir, dans eder, `step_in` ile biner; korna, motor, egzozdan kalpler, sağa çıkış).
    - `run_id` ile iptal edilen beklemeler; tek parmak kilidi; boşta ipucu (`_idle_hint`) ve `IpucuEli` (`_ipucu`: rafın aletini ilk bitmemiş lekeye ya da inik tekere sürükle, sonra ileri geri / aşağı yukarı gezdir; süslemede çıkartmayı araca, sonra kornaya dokun).
    - Çizim sırası (z): arka plan, araç (2), müşteri (3), korna (4), raf (10), balon (15), efektler (20), alet (30), geri düğmesi (40).
  - `arac.gd` (Vehicle): aracı kodla, birim ölçüyle çizer (`draw_set_transform`). Gövde parçaları `parts(tür)` (`_car`, `_pickup`, `_bus`, `_tractor`, `_tow_truck`): gövde, camlar, sürücü camı, far, stop, tamponlar, egzoz ve `exhaust_at`, leke adayları; isteğe bağlı kapı, kol, `trim` şerit, `lines`, `metal` (vinç), `hook`, `beacon`, `passengers` (otobüste iki yan camda başka hayvanlar). Dış hat `Geometry2D.offset_polygon` ile birleşik, alt yarı `intersect_polygons` ile koyu.
    - Durum: `lift` (kriko), `bounce`, `spin` (teker dönüşü), `spots` (leke: aşama `p` 0..3 = çamur → köpük → su → temiz), `wheels` (`flat` 0..1; basık lastik yayılır, jant iner, gövde o yana eğilir: `body_transform`), `stickers`.
    - Sorgular: `wheel_center_global`, `exhaust_global`, `spot_global`, `spot_near`, `spots_done`, `body_contains`, `bounds`; ekleme `add_sticker`; `to_dict` / `from_dict` (5. adımda pano için).
    - Sürücü sürücü camında görünür (`surucu_<hayvan>.svg`, cam çokgenine UV ile kırpılır).
  - `musteri.gd` (Customer): Pastane uyarlaması. Tepkiler `cheer`, `shake_head`, `set_happy`, `dance`, `hop`, `watch`. Araçtan iniş `step_out(kapı, gecikme)`, biniş `step_in(kapı, bitince)` (küçülerek kapıya girer, sonra kendini siler). `musteri_yuzu.gd` Pastane kopyası; `musteri_verisi.gd` (`GarageAnimalData`) + `hayvanlar/<ad>.tres`.
  - `alet.gd` (GarageTool) ve `raf.gd` (Shelf): Pastane kopyası / uyarlaması. Aletin ucu parmağın `lift` px üstünde. Sünger ve bez harekete eğilir, hortum hafif aşağı bakar, pompa dikey hızla sallanır.
  - `ariza_balonu.gd`: müşterinin sağ üstünde kapsül balon, arıza simgeleri (`ariza_<ad>.svg`). Sıradaki kıpırdar, biten yeşil tikli (`set_done`); `pulse`.
  - `korna.gd`: kodla çizilen korna düğmesi (`active` parlar, `honk`).
  - `arka_plan.gd`: duvar, tavan kirişi ve lambalar, iki garaj kapısı (gökyüzü, yol, kepenk), askı panosu, zemin, sarı platform.
  - `efektler.gd`: Doktor / Pastane kopyası + `water`, `bubbles`, `air`, `exhaust` (duman ve kalpler).
  - `sesler.gd`: ortak ses havuzu + döngü sesi `set_loop`, müşteri sesi `set_voice`.
- **Görseller** `gorseller/svg_uret.py` (Besle'nin `svg_uret.py`'sini içe aktarır; ona dokunmaz):
  - Hayvan gövde / kafa çizimleri (`hayvanlar/`) ve sürücü başları `surucu_<ad>.svg`.
  - Aletler `sunger`, `hortum`, `bez`, `pompa`. Uç noktalarını çalıştırınca yazdırır; `ayarlar.gd` `tip`'e kopyala.
  - Çıkartmalar `cikartma_<yildiz/kalp/simsek/cicek/gokkusagi>` (beyaz kesim kenarlı; rafta ve araçta aynı).
  - Arıza simgeleri `ariza_<camur/inik>`.
  - `yildiz`, `isilti`, `kalp` Besle'den kopya.
  - Araç, korna, balon ve garaj kodla çizilir. İçe aktarma: SVG 2x + mipmap.
- **Sesler** `sesler/ses_uret.py` (ortak `sentez.py`; Besle ve Banyo betiklerini içe aktarır):
  - Döngüler `sunger`, `su` (hortum), `bez`.
  - Kısa sesler `garaj`, `motor`, `pompa`, `sisti`, `korna`, `yapis`, `tamam`, `hayir`, `temiz`, `adim`, `pop`, `kikir`.
  - Hayvan sesleri Besle'den kopya (CREDITS.md / LISANSLAR.md'de kayıtlı).
  - WAV `compress/mode=0` (döngü için gerekli).
- **Kayıt**: henüz yok (4. adımda `user://tamirhane.cfg`: `[ilerleme] gun`, `[album]`, `[pano]`). İpucu eli `user://ipucu_eli.cfg`.
- **Testler**: `testler/oynanis_testi.gd`. Pencereli çalışır: `--fixed-fps 60 --resolution 1280x720 -s res://oyunlar/tamirhane/testler/oynanis_testi.gd -- <klasör>`. Menü açıldıktan sonra oyunu SahneGecis ile açar; ipucu eli ve kayıtları yedekleyip geri yazar. Denedikleri:
  - Çamurlu araba: ilk açılışta ipucu eli; boşluğa bırakılan alet rafa döner; ikinci parmak yok sayılır; sünger / hortum / bez aşamaları; balonda tik.
  - Süsleme: çıkartmasız korna çalışmaz; araç dışına bırakılan çıkartma rafa döner; 3 çıkartma.
  - Test sürüşü ve sonraki müşteri.
  - İnik lastik: tekerden uzakta pompalamak işe yaramaz; pompa, süsleme, test sürüşü.
  - Kalan üç araç (otobüs çamurlu, traktör inik, kurtarma aracı çamurlu) baştan sona; araçlar sırayla geliyor mu.
  - Her aracın leke yerleri gövdenin üstünde, camların / tekerlerin / farın dışında; araç askı panosuna değmiyor (`_check_parts`).
  - Çift dokunuşlu geri ile menüye dönüş; ekran görüntüleri.
  - Farklı oran için `--resolution 1680x720` / `1280x960`.
  - Ekran uyumu testi oyunu menü kartı gelince (7. adım) açacak.
