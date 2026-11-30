# Gölge Eşleştirme

1-3 yaş, hiç yazı yok. Eşyayı sürükleyip kendi gölgesine bırakma, 10 bölüm, sonra büyük kutlama ve ortak final ekranı (`OyunBitti`); oradan **sonsuz mod**.

- Veri odaklı:
  - Her eşya `esyalar/<kategori>/<ad>.svg` + `.tres` (`ShadowItemData`: görsel + siluet grubu).
  - Her bölüm `bolumler/bolum_XX.tres` (`ShadowLevelData`); bölüm listesi kök düğümün `levels` dizisinde.
  - `_check_data()` aynı siluet grubundan iki eşyanın aynı bölümde olmasını engeller.
- **Sonsuz mod** (final ekranındaki "sonsuz" düğmesi; oyun bitmiş olarak yeniden açılınca kısa final ekranında da var): `random_level()` bütün bölümlerdeki eşyalardan `endless_item_count` (4) tane seçer: her biri başka siluet grubundan (`_group_of`), önceki bölümün eşyaları mümkünse gelmez; gökyüzü bölümlerden birinin renkleri. Üstteki noktalar `endless_round` (5) bölümlük turu gösterir; tur bitince büyük kutlama, sonra noktalar baştan. İkisi de kök düğümde (`@export`, "Sonsuz mod" grubu). Sonsuz modda ilerleme kaydı yazılmaz. Yeni eşya bir bölüme eklenince sonsuz modda da çıkar. Akış: `_start_level(index)` kaydedip `_show_level(bölüm)` çağırır.
- Gölge ayrı çizilmez, `golge.gdshader` ile eşyanın kendi görselinden üretilir.
- Ayarlar (bırakma toleransı, ipucu süresi, animasyon süreleri) `golge_eslestirme.gd` başında `@export`.
- Sürükle-bırak ortak bileşenle: `esya.gd` ortak `ortak/suruklenebilir.gd`'yi extends eder, dokunmayı sahnedeki `DragInput` (`ortak/surukleme_girdisi.gd`) okur (tek parmak kilidi, basılı geri düğmesi); oyun sinyallerini dinler.
- Test: `testler/oynanis_testi.gd` (`--fixed-fps 60 --resolution 1280x720 [-- <klasör>]`; 10 bölümü sürükleyerek oynar, boş/yanlış bırakma, ikinci parmak, final → baştan oyna; sonsuz mod: 500 rastgele bölüm denetimi, 6 bölüm, tur sonu kutlaması, kayıt değişmiyor; klasör verilirse sonsuz modun ekran görüntüleri; kaydı yedekleyip geri yazar).
- Sesler `sesler/ses_uret.py` ile sentezlenmiş `.wav` (`sesler.gd` ortak ses havuzunu kullanır).
- Ayrıntılar ve yeni eşya/bölüm ekleme `TASARIM.md` içinde.
- İlerleme `user://golge_eslestirme.cfg` (sonsuz modda yazılmaz).
