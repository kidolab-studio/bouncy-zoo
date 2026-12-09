# Hayvan İtfaiyesi (premium)

Sahibi: **mem1nce**. Kategori: Hareket. Plan: kök `ROADMAP.md` 15. bölüm (8 adım; bitenler: 1. iskelet + ağaçta kedi, 2. su + yanan çöp kutusu).

İstasyonda alarm çalar, çağrı balonu (yardım isteyen hayvan + olay simgesi) açılır, itfaiyeci direkten kayar. Çocuk
askıdaki takımı itfaiyeciye sürükler, itfaiyeci araca biner; siren düğmesine dokununca araç yola çıkar. Olay yerinde
ağaçta kedi: merdivenin ucunu tutup hedefe uzatır, hayvana dokunur (sepete atlar), merdiveni araca indirir; hayvan
sahibine koşar. Yanan çöp kutusu: hortumun ucunu musluğa takar, pompa koluyla depoyu doldurur, basılı tutarak alevlere
su sıkar (1-3 yüzlü alev; söndükçe dumana döner), fana dokunur. Kutlama, araç döner, sıradaki çağrı. Yazı, skor yok.

## Dosyalar

- `hayvan_itfaiyesi.gd/.tscn` — oyun: çağrı akışı (`_new_call` → adımlar → `_finish_call`), dokunma, ipucu eli.
- `ayarlar.gd` — tek ayar yeri: hayvanlar, olaylar ve adımları (`INCIDENTS`, `Kind`), merdiven sınırları, süreler,
  iki ekranın yerleşimi (`layout`; testler de kullanır), `problems()`.
- `hayvan.gd` (FireAnimal) — hayvan: yüz, kask + ceket (`dress`), `walk_to`, `slide_down`, `jump_to`, `step_in`.
  `hayvan_yuzu.gd`, `hayvan_verisi.gd` (`FireAnimalData`), `hayvanlar/*.tres`: Hayvan Kuaförü'nden uyarlama.
- `itfaiye_araci.gd` (aracın çizimi, siren lambaları, `drive_to`, hortum ağızları), `merdiven.gd` (aracın alt düğümü;
  `aim`, `rest`, sepet `inside`), `pompa.gd` (aracın alt düğümü: pompa kolu + depo göstergesi), `siren_dugmesi.gd`,
  `takim.gd` (DraggableItem), `cagri_balonu.gd`, `arka_plan.gd` (istasyon / ağaçlı sokak / çöp kutulu sokak),
  `musluk.gd`, `hortum.gd` (besleme ve lans hortumu, balistik su damlaları; `hit` ile alevlere sorar), `alev.gd` (yüzlü
  alev → duman), `fan.gd`, `efektler.gd`, `sesler.gd` (su döngüsü: `set_loop`).
- Test kancası: `next_incident` (boş değilse sıradaki çağrı bu olay).
- Görseller: `gorseller/svg_uret.py` (hayvanlar Hayvanları Besle'nin üreticisinden; kask, ceket, takım, olay
  simgeleri). Sesler: `sesler/ses_uret.py` (ortak `sentez.py`; hayvan sesleri Besle'den kopya). Yeni SVG'yi 2x +
  mipmap, yeni WAV'ı `compress/mode=0` ile içe aktar.

## Test

`godot --path . --fixed-fps 60 --resolution 1280x720 -s res://oyunlar/hayvan_itfaiyesi/testler/oynanis_testi.gd -- <klasör>`
(pencereli; iki çağrı baştan sona, yanlış hareketler, geri düğmesi; kayıtları yedekleyip geri yazar).

Kayıt dosyası (5. adımda gelecek): `user://hayvan_itfaiyesi.cfg`.
