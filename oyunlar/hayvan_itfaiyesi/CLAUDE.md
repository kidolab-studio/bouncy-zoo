# Hayvan İtfaiyesi (premium)

Sahibi: **mem1nce**. Kategori: Hareket. Plan: kök `ROADMAP.md` 15. bölüm (8 adım; bitenler: 1. iskelet + ağaçta kedi,
2. su + yanan çöp kutusu, 3. ev: dumanlı pencere + çatıdaki hayvan, alet seçimi, doğru musluk, 4. bodrum, köprü,
kavşak, iki olaylı çağrı, 5. 12 gün, kayıt, gün sonu, final, sonsuz itfaiye, 6. rozet albümü ve teşekkür panosu, 7. tablo testi, 8. menü kartı). Menüde "Hayvan İtfaiyesi" /
"Animal Fire Station", premium (yalnızca debug derlemede görünür).

İstasyonda alarm çalar, çağrı balonu (yardım isteyen hayvan + olay simgesi; evde kat noktaları, gerekiyorsa alet
rozeti) açılır, itfaiyeci direkten kayar. Çocuk askıdaki takımı itfaiyeciye sürükler; çağrı alet istiyorsa raftan
balondaki aleti sürükler (yanlışı geri döner), itfaiyeci araca biner; siren düğmesine dokununca araç yola çıkar.
Kavşakta tabelada iki yol (yokuş / düz) ve evler: balonun sol üstündeki evin rengine dokunur (yanlışında araç tur atıp
kavşağa döner). İki olaylı çağrıda balonda iki simge; ilk olaydan sonra araç istasyona dönmeden ikinci olaya gider.
Olaylar:
- Ağaçta kedi: merdivenin ucunu hedefe uzatır, hayvana dokunur (sepete atlar), merdiveni indirir; hayvan sahibine koşar.
- Yanan çöp kutusu: hortumun ucunu doğru renkli musluğa takar (yanlışı bırakınca geri döner), pompa koluyla depoyu
  doldurur, basılı tutarak alevlere su sıkar (söndükçe dumana döner), fana dokunur.
- Dumanlı pencere (ev, 1-4. kat): sepetle balondaki kata uzanır (merdiven duvardan geçmez: `wall_x`), pencereye dokunur
  (açılır, alevler görünür), sepetteki su topuyla söndürür, içerideki hayvana dokunur, indirir.
- Çatıda hayvan: sepeti saçağa uzatır, hayvana dokunur, indirir.
- Su basmış bodrum: hortumun ucunu evin lombozuna takar, pompalar (su bodrumdan depoya çekilir, eşyalar iner),
  bodrumdaki eşyaları (top, kitap, ayıcık) çamaşır ipine sürükler (ipin yakınına bırakılan sıradaki mandala asılır).
- Köprüde kurtarma: istasyonda ağ ya da halat seçilir; köprüdeki itfaiyecinin ipinin ucunu suda simidin üstündeki
  hayvana indirir (tutunur), yukarı çeker; hayvan köprüye atlar, sahibine koşar.
Kutlama, araç döner, sıradaki çağrı. Her gün 3 çağrı (`DAYS`: o günün olayları, ilk kez gelen olay günün ilk ve tek
başına gelen çağrısı, zorluk; günün itfaiyecisi aynı, çağıranlar farklı); üstte 12 yıldız ve günün 3 noktası. Gün
bitince istasyonda kutlama, yıldız dolar; 12. günden sonra final (`OyunBitti`, karakter `kart_itfaiyeci.svg`), sonra
sonsuz itfaiye (`ENDLESS_LEVEL`, kaydedilmez). Yazı, skor yok.

Kutlamada fotoğraf çekilir (ekran beyaz parlar), fotoğraf istasyondaki teşekkür panosuna asılır (son 6; istasyona
dönünce yenisi zıplar). Çağıran hayvana kahraman rozeti verilir, rozet sağ üstteki albüm düğmesine uçar. Albüm
(oyun sırasında düğmeye dokununca açılır) her olay için bir sayfa: 10 hayvanın rozeti; kazanılmamışı gölge.
Kaydırınca ya da oklara dokununca sayfa döner; geri düğmesi önce albümü kapatır.

## Dosyalar

- `hayvan_itfaiyesi.gd/.tscn` — oyun: çağrı akışı (`_new_call` → adımlar → `_finish_call`), dokunma, ipucu eli.
  Çağrı `job` sözlüğünde (`Call.make`); `hydrant` doğru musluk, `Hydrants` / `Tools` kapları.
- `cagri.gd` (Call) — çağrı üretimi: `make(olay, LEVEL, kaçınılacaklar)` (arayan, hayvan, alev, kat, musluk rengi,
  alet, kavşak rengi), `make_double(çift)` (ikinci olay `next` içinde), `steps(job)` (giyin, [alet seç], siren,
  [kavşak], olayın adımları), `make_day(gün, sonsuz)` (günün 3 çağrısı), `incidents(job)`, `problems(job)`.
- `ayarlar.gd` — tek ayar yeri: hayvanlar, olaylar ve adımları (`INCIDENTS`: `scene`, `crew`, isteğe bağlı `tool` /
  `water`; `Kind`), `INCIDENT_ORDER`, `DOUBLE_PAIRS`, `TOOLS`, `ITEMS`, `HYDRANT_COLORS`, `ROUTE_COLORS`, günler `DAYS` /
  `DAY_CALLS` / `day_info` / `day_pairs`, sonsuz `ENDLESS_LEVEL` (zorluk: alev / kat aralığı, musluk ve alet sayısı,
  kavşak, iki olay olasılığı, dal yüksekliği), merdiven sınırları, süreler, ekranların yerleşimi (`layout`; testler de kullanır),
  `problems()`.
- `hayvan.gd` (FireAnimal) — hayvan: yüz, kask + ceket (`dress`), `walk_to`, `slide_down`, `jump_to`, `step_in`.
  `hayvan_yuzu.gd`, `hayvan_verisi.gd` (`FireAnimalData`), `hayvanlar/*.tres`: Hayvan Kuaförü'nden uyarlama.
- `itfaiye_araci.gd` (aracın çizimi, siren lambaları, `drive_to`, hortum ağızları), `merdiven.gd` (aracın alt düğümü;
  `aim`, `rest`, `wall_x`, sepet `inside`), `pompa.gd` (pompa kolu + depo göstergesi), `siren_dugmesi.gd`,
  `takim.gd` (DraggableItem; takım ve aletler, `vanish`), `cagri_balonu.gd`, `arka_plan.gd` (istasyon / ağaçlı sokak /
  çöp kutulu sokak / ev / çatılı ev / bodrum / köprü / kavşak; `rescue_point(kat)`, `window_rect`, `wall_x`,
  `suction_point`, `item_spot`, `peg`, `pond_seat`, `sign_rect`, `ramp`), `ip.gd` (köprüdeki ip, ucunda ağ / simit), `musluk.gd`, `hortum.gd` (besleme
  ve lans hortumu ya da sepet su topu `attack_line=false`; balistik damlalar, `hit` ile alevlere sorar), `alev.gd`,
  `fan.gd`, `efektler.gd`, `sesler.gd` (su döngüsü: `set_loop`).
- `rozet.gd` (HeroBadge: olay renginde kalkan, mutlu hayvan, olay simgesi; kazanılmamışı gölge), `album.gd` (Kuaför'den
  uyarlama; sayfalar `INCIDENT_ORDER`, `add(hayvan, olay)`, `sticker_tapped`), `pano.gd` (ThanksBoard: mantar pano,
  3x2 fotoğraf `{crew, animal, incident}`, `add` / `pop`). Alarm lambası garaj kapısının üstünde (`alarm_point`);
  albüm düğmesi ekranın sağ üst köşesinde (geri düğmesi gibi; geniş ekranda tasarım alanının dışında).
- `yildizlar.gd` (Kuaför'den kopya: gün yıldızları + günün çağrı noktaları). Geliştirici kısayolu: debug derlemede F9
  günü bitirir (`_dev_finish_day`).
- Test kancaları: `next_incident` (boş değilse sıradaki çağrı bu olay), `next_pair` (iki olaylı çağrı).
- Görseller: `gorseller/svg_uret.py` (hayvanlar Hayvanları Besle'nin üreticisinden; kask, ceket, takım, aletler
  `alet_*`, olay simgeleri `olay_*`, bodrum eşyaları `esya_*`; menü kartının parçaları `kart_arac`, `kart_<hayvan>`,
  `kart_itfaiyeci`: `ana_menu/svg_uret.py` `hayvan_itfaiyesi()` birleştirir). Sesler: `sesler/ses_uret.py` (ortak `sentez.py`; hayvan sesleri Besle'den
  kopya). Yeni SVG'yi 2x + mipmap, yeni WAV'ı QOA (`compress/mode=2`; `su` gibi kodla döngüye alınan ses `compress/mode=0`) ile içe aktar.

## Test

`godot --headless --path . -s res://oyunlar/hayvan_itfaiyesi/testler/tablo_testi.gd` (headless; `problems()`, 12 gün +
sonsuz için binlerce çağrı, 7 ekran oranında çentikli / çentiksiz yerleşim, merdivenin her sahnede (dalın her
yüksekliği, 1-4. kat, çatı) duvara çarpmadan kurtarma noktasına yetişmesi).

`godot --path . --fixed-fps 60 --resolution 1280x720 -s res://oyunlar/hayvan_itfaiyesi/testler/oynanis_testi.gd -- <klasör>`
(pencereli; her olay ve iki olaylı çağrı baştan sona, yüzlerce rastgele çağrının denetimi, yanlış alet / musluk /
levha, duvar sınırı, geri düğmesi;
kayıtları yedekleyip geri yazar).

Kayıt dosyası: `user://hayvan_itfaiyesi.cfg` (`[ilerleme] gun`: başlanan gün, 0'dan; sonsuzda yazılmaz;
`[album] <hayvan>_<olay>`: kazanılan rozetler; `[pano] fotograflar`: panodaki son fotoğraflar; ikisi sonsuzda da yazılır).
