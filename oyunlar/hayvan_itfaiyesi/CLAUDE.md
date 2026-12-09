# Hayvan İtfaiyesi (premium)

Sahibi: **mem1nce**. Kategori: Hareket. Plan: kök `ROADMAP.md` 15. bölüm (8 adım; bitenler: 1. iskelet + ağaçta kedi,
2. su + yanan çöp kutusu, 3. ev: dumanlı pencere + çatıdaki hayvan, alet seçimi, doğru musluk).

İstasyonda alarm çalar, çağrı balonu (yardım isteyen hayvan + olay simgesi; evde kat noktaları, gerekiyorsa alet
rozeti) açılır, itfaiyeci direkten kayar. Çocuk askıdaki takımı itfaiyeciye sürükler; çağrı alet istiyorsa raftan
balondaki aleti sürükler (yanlışı geri döner), itfaiyeci araca biner; siren düğmesine dokununca araç yola çıkar.
Olaylar:
- Ağaçta kedi: merdivenin ucunu hedefe uzatır, hayvana dokunur (sepete atlar), merdiveni indirir; hayvan sahibine koşar.
- Yanan çöp kutusu: hortumun ucunu doğru renkli musluğa takar (yanlışı bırakınca geri döner), pompa koluyla depoyu
  doldurur, basılı tutarak alevlere su sıkar (söndükçe dumana döner), fana dokunur.
- Dumanlı pencere (ev, 1-4. kat): sepetle balondaki kata uzanır (merdiven duvardan geçmez: `wall_x`), pencereye dokunur
  (açılır, alevler görünür), sepetteki su topuyla söndürür, içerideki hayvana dokunur, indirir.
- Çatıda hayvan: sepeti saçağa uzatır, hayvana dokunur, indirir.
Kutlama, araç döner, sıradaki çağrı. Yazı, skor yok.

## Dosyalar

- `hayvan_itfaiyesi.gd/.tscn` — oyun: çağrı akışı (`_new_call` → adımlar → `_finish_call`), dokunma, ipucu eli.
  Çağrı `job` sözlüğünde (`Call.make`); `hydrant` doğru musluk, `Hydrants` / `Tools` kapları.
- `cagri.gd` (Call) — çağrı üretimi: `make(olay, LEVEL, kaçınılacaklar)` (arayan, hayvan, alev, kat, musluk rengi,
  alet), `steps(job)` (giyin, [alet seç], siren, olayın adımları), `problems(job)`.
- `ayarlar.gd` — tek ayar yeri: hayvanlar, olaylar ve adımları (`INCIDENTS`: `scene`, `crew`, isteğe bağlı `tool` /
  `water`; `Kind`), `INCIDENT_ORDER`, `TOOLS`, `HYDRANT_COLORS`, zorluk `LEVEL` (alev / kat aralığı, musluk ve alet
  sayısı; 5. adımda güne göre), merdiven sınırları, süreler, ekranların yerleşimi (`layout`; testler de kullanır),
  `problems()`.
- `hayvan.gd` (FireAnimal) — hayvan: yüz, kask + ceket (`dress`), `walk_to`, `slide_down`, `jump_to`, `step_in`.
  `hayvan_yuzu.gd`, `hayvan_verisi.gd` (`FireAnimalData`), `hayvanlar/*.tres`: Hayvan Kuaförü'nden uyarlama.
- `itfaiye_araci.gd` (aracın çizimi, siren lambaları, `drive_to`, hortum ağızları), `merdiven.gd` (aracın alt düğümü;
  `aim`, `rest`, `wall_x`, sepet `inside`), `pompa.gd` (pompa kolu + depo göstergesi), `siren_dugmesi.gd`,
  `takim.gd` (DraggableItem; takım ve aletler, `vanish`), `cagri_balonu.gd`, `arka_plan.gd` (istasyon / ağaçlı sokak /
  çöp kutulu sokak / ev / çatılı ev; `rescue_point(kat)`, `window_rect`, `wall_x`), `musluk.gd`, `hortum.gd` (besleme
  ve lans hortumu ya da sepet su topu `attack_line=false`; balistik damlalar, `hit` ile alevlere sorar), `alev.gd`,
  `fan.gd`, `efektler.gd`, `sesler.gd` (su döngüsü: `set_loop`).
- Test kancası: `next_incident` (boş değilse sıradaki çağrı bu olay).
- Görseller: `gorseller/svg_uret.py` (hayvanlar Hayvanları Besle'nin üreticisinden; kask, ceket, takım, aletler
  `alet_*`, olay simgeleri `olay_*`). Sesler: `sesler/ses_uret.py` (ortak `sentez.py`; hayvan sesleri Besle'den
  kopya). Yeni SVG'yi 2x + mipmap, yeni WAV'ı `compress/mode=0` ile içe aktar.

## Test

`godot --path . --fixed-fps 60 --resolution 1280x720 -s res://oyunlar/hayvan_itfaiyesi/testler/oynanis_testi.gd -- <klasör>`
(pencereli; her olay baştan sona, 400 rastgele çağrının denetimi, yanlış alet / musluk, duvar sınırı, geri düğmesi;
kayıtları yedekleyip geri yazar).

Kayıt dosyası (5. adımda gelecek): `user://hayvan_itfaiyesi.cfg`.
