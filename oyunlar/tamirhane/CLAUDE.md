# Tamirhane

4-8 yaş, **yatay** ekran, hiç yazı yok, **premium** oyun (plan: kök `ROADMAP.md` 10. bölüm). Müşteri hayvan aracını soldaki garaj kapısından sürerek getirir, platformun üstünde durur. Sürücü araçtan iner ve aracın solunda bekler. Başının yanındaki balonda arızaların simgeleri görünür. Çocuk arızaları adım adım giderir: sağdaki rafta yalnızca o adımın aleti durur ve parlar, çocuk onu tutup araca sürükler. Bütün arızalar bitince süsleme başlar: rafta çıkartmalar durur, en az bir çıkartmadan sonra korna parlar. Kornaya dokununca müşteri sevinir ve araca biner. Araç "dıt dıt" diye öter, egzozundan kalpler çıkarak sağdaki kapıdan çıkar (test sürüşü). Sonra yeni müşteri gelir. Skor, süre, can, para yok.

- **Çamurlu**: süngerle lekeleri ov (çamur köpüğe döner) → hortumla köpüğü yıka (su damlaları kalır) → bezle kurula.
- **İnik lastik**: lastik basık, araç o yana eğik. Pompanın ucunu lastiğe yakın tut, aşağı yukarı pompala (her vuruşta hava puf). Lastik dolunca "pış" sesi gelir ve çan çalar.
- **Kırık far**: raf boş; kırık camı parmakla tutup çek (az çekilip bırakılırsa yerine döner) → rafta 3 far (`CHOICES`), boş yuvanın şeklindeki farı tak → bezle sil, far yanar.
- **Göçük**: vantuzu göçüğe götür (yapışır), parmağı uzaklaştır (göçük yarıya iner) → çekiçle kaldırıp indirerek vur (`TAP_HITS`; astar görünür) → rafta 3 sprey, aracın rengindekiyle boya.
- **Çizik**: zımparala (astar görünür) → aracın rengindeki spreyle boya → cilala (parıltılar).
- **Patlak lastik**: lastikte çivi. Kriko kolunu krikonun yanında aşağı yukarı sür (patlak tekerin tarafı kalkar, gövde öbür tekerin üstünde eğilir) → anahtarı tekerin göbeğine götür (sıradaki bijona takılır), parmağı tekerin çevresinde döndür; bijonlar tek tek gevşeyip fırlar, anahtar kendiliğinden sıradakine geçer (`NUTS`: 3-5 bijon) → eski lastiği elle çek (az çekilip bırakılırsa yerine döner; çıkınca savrulur) → boş yuvanın kesik çizgili gölgesi doğru boyu gösterir, rafta 3 lastik boyu; doğru boydakini tak → bijonları aynı şekilde sık; kriko kendiliğinden iner.
- **Boş depo**: depo kapağı parlar; kapağa dokun (kapak açılır) → yakıt tabancasını ağza götürüp tut (tabanca eğilir, damlalar düşer, kapağın çevresindeki gösterge halkası kırmızıdan yeşile dolar, `POUR_TIME`); dolunca kapak kendiliğinden kapanır.
- **Dumanlı motor**: kaputtan duman çıkar. Kaputu parmakla yukarı kaydır (`OPEN_DIST`; az kaydırılıp bırakılırsa kapanır; motor bölmeden yükselir) → anahtarı gevşek cıvataya götür, parmağı kaputun çevresinde döndür (`BOLTS`: 2-4 gevşek cıvata, sallanıp parlar) → yağdanlığı yağ ağzına götürüp tut (gösterge dolar) → kaputu aşağı kaydırıp kapat; duman kesilir.
- **Kopuk egzoz**: egzoz sarkıp sallanır. Elle çek (çıkınca savrulur) → boş yerin kesik çizgili gölgesine yeni egzozu tak (mat) → fırçayla parlat.

Seçim adımlarında hiçbir seçenek parlamaz; ipucu araçta: boş far yuvası doğru şekli, gövde doğru rengi, boş lastik yuvasının gölgesi doğru boyu gösterir. Yanlış seçenek araca gelince müşteri nazikçe başını sallar, ipucu yeri sarı parlar (`vehicle.flash`), balon zıplar, alet rafa döner.

**Durum (3. adım: depo, motor, egzoz):** beş araç (`VEHICLE_ORDER`), dokuz arıza (`FAULT_ORDER`: çamurlu, inik, kırık far, göçük, çizik, patlak, depo, motor, egzoz). İlk turda her arıza sırayla tek başına gelir, sonra ziyaret başına `LATER_FAULTS` (2) rastgele arıza (`Order.random_faults`; `CLASHES`'taki çiftler birlikte gelmez, çünkü yerleri çakışır). Araç her ziyarette bir kayar (`vehicle_for`); aynı hayvan art arda gelmez. Arıza balonu müşterinin başının üstünde. Sıradaki: 4. adım (günler / kayıt / final). Kalan adımlar ROADMAP 10. bölümde: günler / kayıt / final, albüm ve pano, menü kartı. `yildizlar.gd` (Doktor kopyası) 4. adımda gün yıldızları için duruyor, şimdilik sahnede yok. Müzik yok. Geri: ana menüye çıkar. Sahibi: mem1nce.

- **Ayarların yeri (tek yer): `ayarlar.gd`**:
  - `Kind`: etki türleri: SCRUB, SPRAY, PUMP (pompa, kriko), TURN (anahtar: bijon, cıvata), PULL (elle ya da vantuzla çekme), TAP (çekiç), PLACE (far, lastik, egzoz), POUR (yakıt tabancası, yağdanlık: ucu ağızda tutulur), OPEN (elle: depo kapağına dokunma, kaputu kaydırma), STICK.
  - `ANIMALS`, `COLORS` / `COLOR_ORDER` (araç renkleri: açık, ana, koyu).
  - `VEHICLES` (boy `length`, tekerler `wheels`: konum ve boy), `VEHICLE_ORDER`, `WHEELS` (teker boylarının yarıçapı).
  - `STICKERS`, `STICKER_TOOL`.
  - `TOOLS`: tür, görselin uç noktası `tip`, araç birimine oranla genişlik, döngü sesi `loop`, raftaki simgenin büyütmesi `icon`. Seçenekli aletler önekle (`tool_info`): `far_<şekil>`, `sprey_<renk>`, `lastik_<boy>` (parmaktaki lastik tekerin gerçek boyunda, rafta `TIRE_ICON` ile ayrılır), `cikartma_`.
  - `FAULTS`: her arızanın adımları; `kind` + `tool` (ya da seçimde `choice` + `prefix`) + hedef (`TARGETS`: leke aşamaları, `"tire"`, far, göçük / çizik, patlak lastikte `"jack"` / `"nuts_off"` / `"tire_off"` / `"tire_on"` / `"nuts_on"`, depoda `"cap"` / `"fuel"`, motorda `"hood_open"` / `"bolts"` / `"oil"` / `"hood_close"`, egzozda `"exhaust_off"` / `"exhaust_on"` / `"exhaust_shine"`). `FAULT_ORDER`, birlikte gelmeyenler `CLASHES`, seçenek sayısı `CHOICES`, ilk turdan sonra ziyaret başına arıza `LATER_FAULTS`.
  - Eşikler: `MUD` (leke sayısı aralığı), `SPOT_PATH` (bir leke aşaması için sürtme yolu, birim), `SPOT_REACH`, `PUMP_PATH` / `PUMP_STROKE`, `PATCH_*`, `PULL_*`, `TAP_HITS`, `PLACE_REACH`, `PLACE_HOLD`, `NUTS`, `BOLTS`, `JACK_LIFT` / `JACK_PATH`, `TURN_PER_NUT` (bir bijon / cıvata için anahtarın dönmesi gereken açı), `POUR_REACH` / `POUR_TIME`, `OPEN_DIST` (kaputu açmak için kaydırma yolu), `HOOD_REACH`, `MAX_STICKERS`, `MAX_STEP`.
  - Süreler: `HINT_DELAY`, `CELEBRATION_TIME`, `DRIVE_IN_TIME`, `DRIVE_OUT_TIME`.
  - `layout(ekran, tasarım alanı, sağ pay, geri düğmesi)`: araç birimi, platform, askı panosu (en uzun aracın tavanının üstünde), müşteri, korna (aracın sağ altında), raf (sağ kenarda, alanın tam yüksekliğinde ortalı; geri düğmesi solda olduğu için onun altından başlamaz), sol kapı. Dar ekranda raf yaklaşırsa araç sola kayar.
  - `problems()`: açılışta denetlenir.
- **İş emri: `is_emri.gd`** (sahneden bağımsız):
  - `make(araç, hayvan, arızalar)` → `{"animal", "vehicle", "color", "shape", "faults", "wheel", "size", "nuts", "bolts", "mud"}`. `wheel`: inik / patlak teker, `size` onun boyu (doğru lastik), `nuts` bijon sayısı, `bolts` motorun gevşek cıvata sayısı; `shape` far şekli; `mud`: lekeler. `choice_tool` / `choice_tools`: seçim adımının doğrusu / raftaki seçenekleri.
  - `random_faults(sayı)`: birbiriyle çakışmayan rastgele arızalar; `clashes(a, b)`.
  - `steps(iş emri)`: arızaların adımları (`"fault"` anahtarıyla), sonda süsleme (STICK).
  - `problems(iş emri)`.
- **Yapı**:
  - `tamirhane.gd/.tscn` (GarageGame):
    - Durumlar TRANSITION / PLAYING / CELEBRATING.
    - Akış: `_next_customer` (araç soldan girer, zıplar; sürücü başı camdan kaybolur, müşteri kapıdan iner, balon açılır) → `_start_step`.
    - Etkiler: `_rub` / `_rub_patch` (sünger, hortum, bez, zımpara, sprey, cila: aletin ucu yerin yakınında gezdikçe ilerler; yanlış sprey `_wrong("body")`), `_pump` (tekere 1,7 yarıçap yakın dikey hareket basıklığı azaltır) / `_jack` (krikonun yanında dikey hareket aracı kaldırır), `_turn` (anahtar göbeğe gelince bijona takılır; parmağın tekerin merkezine göre açısı birikir, `tool.twist`), `_pull_hand` (kırık cam / eski lastik elle), `_pull_tool` (vantuz), `_tap` (çekiç, her kare), `_place_part` (far / lastik; yanlışı `_wrong("light" / "wheel")`), `_stick` (çıkartmayı bırakınca ya da `PLACE_HOLD` bekleyince yapışır; araç dışına bırakılanı rafa döner). Bijonlar sıkılınca `_lower_jack`. `_turn` cıvatalarda da çalışır (merkez kaput, `_turn_center` / `_turn_radius`). `_open_cap` (kapağa dokunma), `_slide_hood` (kaputu parmakla kaydırma; `_pull_hand` çağırır), `_pour` (her kare: kabın ucu ağzın yakınındaysa kap eğilir, damla düşer, gösterge dolar). Egzoz `_pull_hand` (`exhaust_off`), `_place_part` (`exhaust_on`), `_rub_patch` (`exhaust_shine`). Kaput kapanana kadar motordan duman (`_process`).
    - Bitiş: `_finish_step` (arıza bitince balonda yeşil tik) → `_test_drive` (müşteri sevinir, dans eder, `step_in` ile biner; korna, motor, egzozdan kalpler, sağa çıkış).
    - `run_id` ile iptal edilen beklemeler; tek parmak kilidi; boşta ipucu (`_idle_hint`) ve `IpucuEli` (`_ipucu`: rafın aletini ilk bitmemiş lekeye ya da inik tekere sürükle, sonra ileri geri / aşağı yukarı gezdir; süslemede çıkartmayı araca, sonra kornaya dokun).
    - Çizim sırası (z): arka plan, araç (2), müşteri (3), korna (4), raf (10), balon (15), efektler (20), alet (30), geri düğmesi (40).
  - `arac.gd` (Vehicle): aracı kodla, birim ölçüyle çizer (`draw_set_transform`). Gövde parçaları `parts(tür)` (`_car`, `_pickup`, `_bus`, `_tractor`, `_tow_truck`): gövde, camlar, sürücü camı, far, stop, tamponlar, egzoz ve `exhaust_at`, leke adayları; isteğe bağlı kapı, kol, `trim` şerit, `lines`, `metal` (vinç), `hook`, `beacon`, `passengers` (otobüste iki yan camda başka hayvanlar). Dış hat `Geometry2D.offset_polygon` ile birleşik, alt yarı `intersect_polygons` ile koyu.
    - Durum: `lift` (kriko; patlak lastikte yalnızca o teker kalkar), `bounce`, `spin` (teker dönüşü), `spots` (leke: aşama `p` 0..3 = çamur → köpük → su → temiz), `wheels` (`flat` 0..1; basık lastik yayılır, jant iner, gövde o yana eğilir: `body_transform`), `stickers`, far (`shape`, `light_state`, `light_shine`, `glass_offset`), göçük / çizik `patch`, patlak lastik (`puncture`, `tire_state` "nail" / "off" / "new", `nuts` 1 sıkı / 0.25 gevşek / 0 yok, `tire_offset`, `jack_on`; uçan eski lastik, bijonlar ve egzoz `_flying`), depo `fuel` (`cap` açıklık, `level` 0..1), motor `engine` (`open` kaput 0..1, `bolts` 4 yuva: 1 sıkı / 0.25 gevşek, `oil`, `smoke`), egzoz `exhaust_state` ("loose" / "off" / "new" / ""), `exhaust_shine`, `exhaust_offset`, ipucu parlaması `hint` / `flash()` ("light", "body", "tire", "wheel", "cap", "hood", "exhaust").
    - Parçalarda ayrıca `light` / `light_r`, `patch`, `bottom` (krikonun dayandığı gövde altı), `hood` (kaput bölmesi, Rect2), `cap` (depo kapağı).
    - Gösterge halkası `_draw_gauge` (`_ring` çokgenleri; ölçekli çizimde `draw_arc` / `draw_polyline` bulanık olduğu için çizgiler `_draw_bar` / `_ring` ile çizilir).
    - Sorgular: `wheel_center_global`, `exhaust_global`, `spot_global`, `spot_near`, `spots_done`, `light_global`, `patch_global`, `jack_global` / `jack_x`, `nut_global` / `next_nut`, `cap_global`, `hood_global`, `bolt_global` / `next_bolt`, `oil_global`, `exhaust_center_global`, `body_contains`, `bounds`; değişiklik `add_sticker`, `fling_nut`, `remove_tire`, `put_tire`, `remove_exhaust`, `put_exhaust`; `to_dict` / `from_dict` (5. adımda pano için).
    - Sürücü sürücü camında görünür (`surucu_<hayvan>.svg`, cam çokgenine UV ile kırpılır).
  - `musteri.gd` (Customer): Pastane uyarlaması. Tepkiler `cheer`, `shake_head`, `set_happy`, `dance`, `hop`, `watch`. Araçtan iniş `step_out(kapı, gecikme)`, biniş `step_in(kapı, bitince)` (küçülerek kapıya girer, sonra kendini siler). `musteri_yuzu.gd` Pastane kopyası; `musteri_verisi.gd` (`GarageAnimalData`) + `hayvanlar/<ad>.tres`.
  - `alet.gd` (GarageTool) ve `raf.gd` (Shelf): Pastane kopyası / uyarlaması. Aletin ucu parmağın `lift` px üstünde. Sünger ve bez harekete eğilir, hortum hafif aşağı bakar, pompa dikey hızla sallanır.
  - `ariza_balonu.gd`: müşterinin sağ üstünde kapsül balon, arıza simgeleri (`ariza_<ad>.svg`). Sıradaki kıpırdar, biten yeşil tikli (`set_done`); `pulse`.
  - `korna.gd`: kodla çizilen korna düğmesi (`active` parlar, `honk`).
  - `arka_plan.gd`: duvar, tavan kirişi ve lambalar, iki garaj kapısı (gökyüzü, yol, kepenk), askı panosu, zemin, sarı platform.
  - `efektler.gd`: Doktor / Pastane kopyası + `water`, `bubbles`, `air`, `exhaust` (duman ve kalpler), `smoke` (motor dumanı).
  - `sesler.gd`: ortak ses havuzu + döngü sesi `set_loop`, müşteri sesi `set_voice`.
- **Görseller** `gorseller/svg_uret.py` (Besle'nin `svg_uret.py`'sini içe aktarır; ona dokunmaz):
  - Hayvan gövde / kafa çizimleri (`hayvanlar/`) ve sürücü başları `surucu_<ad>.svg`.
  - Aletler `sunger`, `hortum`, `bez`, `pompa`, `zimpara`, `cila`, `vantuz`, `cekic`, `kriko` (kriko kolu), `anahtar` (artı biçimli bijon anahtarı), `tabanca` (yakıt tabancası), `yag` (yağdanlık), `egzoz` (yeni egzoz borusu), `firca`; seçenekler `far_<şekil>`, `sprey_<renk>`, `lastik_<kucuk/orta/buyuk>`. Uç noktalarını çalıştırınca yazdırır; `ayarlar.gd` `tip`'e kopyala.
  - Çıkartmalar `cikartma_<yildiz/kalp/simsek/cicek/gokkusagi>` (beyaz kesim kenarlı; rafta ve araçta aynı).
  - Arıza simgeleri `ariza_<camur/inik/far/gocuk/cizik/patlak/depo/motor/egzoz>`.
  - `yildiz`, `isilti`, `kalp` Besle'den kopya.
  - Araç, korna, balon ve garaj kodla çizilir. İçe aktarma: SVG 2x + mipmap.
- **Sesler** `sesler/ses_uret.py` (ortak `sentez.py`; Besle ve Banyo betiklerini içe aktarır):
  - Döngüler `sunger`, `su` (hortum), `bez`, `sprey`, `zimpara` (zımpara ve fırça), `dolum` (yakıt / yağ dolumu).
  - Kısa sesler `garaj`, `motor`, `pompa`, `sisti`, `korna`, `yapis`, `tamam`, `hayir`, `temiz`, `adim`, `pop`, `kikir`, `plop`, `tik`, `otur`, `cam`, `bijon`, `circir`, `kriko`, `boing`, `kapak` (depo kapağı), `kaput`, `klonk` (egzoz çıkınca).
  - Hayvan sesleri Besle'den kopya (CREDITS.md / LISANSLAR.md'de kayıtlı).
  - WAV `compress/mode=0` (döngü için gerekli).
- **Kayıt**: henüz yok (4. adımda `user://tamirhane.cfg`: `[ilerleme] gun`, `[album]`, `[pano]`). İpucu eli `user://ipucu_eli.cfg`.
- **Testler**: `testler/oynanis_testi.gd`. Pencereli çalışır: `--fixed-fps 60 --resolution 1280x720 -s res://oyunlar/tamirhane/testler/oynanis_testi.gd -- <klasör>`. Menü açıldıktan sonra oyunu SahneGecis ile açar; ipucu eli ve kayıtları yedekleyip geri yazar. Denedikleri:
  - Çamurlu araba: ilk açılışta ipucu eli; boşluğa bırakılan alet rafa döner; ikinci parmak yok sayılır; sünger / hortum / bez aşamaları; balonda tik.
  - Süsleme: çıkartmasız korna çalışmaz; araç dışına bırakılan çıkartma rafa döner; 3 çıkartma.
  - Test sürüşü ve sonraki müşteri.
  - İnik lastik: tekerden uzakta pompalamak işe yaramaz; pompa, süsleme, test sürüşü.
  - Sonra her arıza bir ziyarette (`_visit` + arızaya göre `_fix_<arıza>`, adımlar `game.step`'e göre): kırık far, göçük, çizik, patlak, depo, motor, egzoz; en sonda iki arızalı bir ziyaret. Az çekilen cam / lastik / kaput yerine döner, yanlış seçenek oturmaz ve ipucu yeri parlar, kriko kolu krikodan uzakta işe yaramaz, bijonlar / cıvatalar sökülür / sıkılır, kriko iner, gösterge dolunca kapak kapanır, kaput kapanınca duman kesilir; araçlar sırayla geliyor mu.
  - Her aracın leke yerleri gövdenin üstünde, camların / tekerlerin / farın dışında; far ve göçük yeri tekerlerden uzak; kaput ve depo kapağı tekerlerden, camlardan ve birbirinden uzak; kriko her tekerde tekerlerle çakışmıyor ve gövdenin altına dayanıyor; araç askı panosuna değmiyor (`_check_parts`).
  - Çift dokunuşlu geri ile menüye dönüş; ekran görüntüleri.
  - Farklı oran için `--resolution 1680x720` / `1280x960`.
  - Ekran uyumu testi oyunu menü kartı gelince (7. adım) açacak.
