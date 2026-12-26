# Emeği Geçenler ve Lisanslar

Dışarıdan alınan her varlık (yazı tipi, görsel, ses, kod eklentisi) burada listelenir. Yalnızca açık lisanslı (CC0 / OFL, kodda MIT) varlıklar kullanılır.

## Yazı tipleri

- **Nunito**: Copyright 2014 The Nunito Project Authors (https://github.com/googlefonts/nunito). SIL Open Font License 1.1 (`ortak/fontlar/OFL.txt`). Kaynak: Google Fonts. Kullanım: `ortak/fontlar/Nunito.ttf` (tema, Toplama ve Çıkarma Öğreniyorum rakamları).

## Kod eklentisi

- **GodotGooglePlayBilling 3.3.0**: Copyright (c) 2020 Godot Engine contributors (https://github.com/godot-sdk-integrations/godot-google-play-billing). MIT lisansı (`addons/GodotGooglePlayBilling/LICENSE`). Kullanım: premium paketin Google Play üzerinden satın alınması (`ortak/premium.gd`).
- **godot-admob (AdmobPlugin) 7.0**: Copyright (c) 2025 Cengiz (https://github.com/cengiz-pz) and Godot Engine Community SDK Integrations (https://github.com/godot-mobile-plugins/godot-admob). MIT lisansı (`addons/AdmobPlugin/LICENSE`; ortak `addons/GMPShared/` de aynı pakettendir). Kullanım: ücretsiz sürümdeki ara reklam (`ortak/reklam.gd`). Derlemede Google Mobile Ads SDK'sı (`com.google.android.gms:play-services-ads:24.9.0`) eklenir; Google'ın şartlarıyla dağıtılır, repoda bulunmaz.

## Görseller ve sesler

- Oyunlardaki bütün SVG görseller projede elle çizildi.
- Oyunların kendi sesleri projede Python ile sentezlendi (`ortak/ses/sentez.py` ve oyunların `sesler/ses_uret.py` betikleri); aşağıdaki kayıtlar hariç.
- Ortak sesler ve müzikler (`ortak/sesler/`) CC0 paketlerinden alındı (Kenney, OpenGameArt); dosya dosya dökümü `ortak/sesler/SESLER.md` içinde.
- Bütün varlıkların telif ve lisans incelemesi `LISANSLAR.md` içinde, kanıtları (arşiv kopyaları, dosya özetleri) `LISANS_KANITLARI.md` içinde. Kayıtların tutarlılığı `python lisans_denetle.py` ile denetlenir. Uygulamadaki Lisanslar ekranının metinleri `ana_menu/lisans_metinleri.gd`'de; buraya ya da `SESLER.md`'ye yeni bir dış kaynak eklenince orası da güncellenmeli.

## İndirilen sesler (CC0)

- **Kedi miyavlaması** (Müzik Kutusu `sesler/kedi.wav`; Hayvanları Besle, Hayvan Banyosu, Hayvan Doktoru, Hayvan Pastanesi, Tamirhane, Hayvan İnşaatçıları, Hayvan Spor Şenliği ve Labirent'te kopyası): "Cat Purr & Meow", Kerzoven, CC0. Kaynak: https://opengameart.org/content/cat-purr-meow (`cat_mewfood.wav`, `oyunlar/muzik_kutusu/sesler/kaynak/` içinde; `ses_uret.py` keser ve seviyesini ayarlar).
- **Köpek havlaması** (Müzik Kutusu `sesler/kopek.wav`; Hayvanları Besle, Hayvan Banyosu, Hayvan Doktoru, Hayvan Pastanesi, Tamirhane, Hayvan İnşaatçıları, Hayvan Spor Şenliği ve Labirent'te kopyası): "Dog Barking Mono", Brandon Morris, CC0 (OGA-BY 3.0 ile çift lisanslı; CC0 seçildi). Kaynak: https://opengameart.org/content/dog-barking-mono (`dog_barking_mono.wav`, aynı klasörde).
- **İnek, koyun, ördek, horoz** (Müzik Kutusu `sesler/inek.wav`, `koyun.wav`, `ordek.wav`, `horoz.wav`; inek Hayvanları Besle, Hayvan Banyosu, Hayvan Doktoru, Hayvan Pastanesi, Tamirhane, Hayvan İnşaatçıları, Hayvan Spor Şenliği ve Labirent'te kopyası): BigSoundBank, Joseph Sardin, CC0. Kaynak: https://bigsoundbank.com ("Cow Moos #1", "Sheep #1", "Ducks", "Rooster Song"); dosya dosya bağlantılar `oyunlar/muzik_kutusu/sesler/CREDITS.md` içinde.
- **Kurbağa** (Müzik Kutusu `sesler/kurbaga.wav`): "Ribbit Frog Sounds", EZduzziteh, CC0. Kaynak: https://opengameart.org/content/ribbit-frog-sounds (`frog_ribbit_03.wav`).
- **Tribün alkışı** (Hayvan Spor Şenliği; `ortak/sesler/alkis_kalabalik.ogg`): "Applause in a large hall or church", eXpl0it3r, CC0 (https://opengameart.org/content/applause-in-a-large-hall-or-church) ve "Well Done", qubodup, CC0 (https://opengameart.org/content/well-done); `ortak/sesler/ses_hazirla.py` üst üste bindirip kısaltır.
- **Spor Şenliği müzikleri** (`ortak/sesler/muzik_spor_*.ogg`): MintoDog'un yarış müzikleri, CC0: "Joyful Jungle", "Sunny City", "Sky Blue Street", "Fever Stadium", "Pure Raceway", "Blossom Mountain" (remake), "Bravery Run" (https://opengameart.org/users/mintodog); dosya dosya döküm `ortak/sesler/SESLER.md` içinde.
