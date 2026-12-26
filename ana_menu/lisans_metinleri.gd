extends RefCounted
# Lisanslar ekranının (lisanslar.gd) sabit metinleri. Godot'un kendi lisansı ve içindeki bileşenler çalışırken
# Engine.get_license_text() / get_copyright_info() / get_license_info() ile okunur; burada yalnızca motorun
# bilmediği şeyler var: yazı tipi lisansı, faturalandırma ve reklam eklentilerinin lisansları ve indirilen seslerin kaynakları.
# OFL metni ortak/fontlar/OFL.txt ile aynıdır (dışa aktarımda .txt dosyaları pakete girmeyebildiği için buraya
# gömüldü); ses listesi ortak/sesler/SESLER.md ve CREDITS.md ile aynı tutulmalı.

const GIRIS := "Bouncy Zoo'daki bütün çizimler ve seslerin çoğu bu uygulama için özgün olarak hazırlandı. Uygulamada kullanılan açık lisanslı bileşenler aşağıdadır."

const NUNITO_TELIF := "Copyright 2014 The Nunito Project Authors (https://github.com/googlefonts/nunito)"

# addons/GodotGooglePlayBilling/LICENSE ile aynı (Google Play faturalandırma eklentisi)
const FATURALANDIRMA_LISANS := """MIT License

Copyright (c) 2020 Godot Engine contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE."""

# addons/AdmobPlugin/LICENSE ile aynı (AdMob reklam eklentisi, godot-admob 7.0)
const ADMOB_LISANS := """MIT License

Copyright (c) 2025 Cengiz (https://github.com/cengiz-pz) and Godot Engine Community SDK Integrations

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE."""

const SES_ACIKLAMA := "Müzikler ve bazı ses efektleri aşağıdaki CC0 (kamu malı) kaynaklardan alındı ve bu uygulama için düzenlendi. CC0 isim vermeyi gerektirmez; emeği geçenlere teşekkür ederiz. Diğer sesler bu uygulama için üretildi."

const GIZLILIK_ADRESI := "https://kidolab-studio.github.io/legal/bouncy-zoo/privacy-policy"

const GIZLILIK := """Gizlilik / Privacy

Oyunlar internet olmadan oynanır. Yayıncı kişisel veri toplamaz; uygulama ad, kesin konum, kamera veya mikrofon verisi istemez. Hesap, kullanım istatistiği, çökme raporlama ve sosyal özellik yoktur.

Ücretsiz sürümde, yalnızca bir oyundan oyun listesine dönerken ve en fazla birkaç dakikada bir Google AdMob ile reklam gösterilir; oyun sırasında reklam yoktur. Reklam istekleri çocuklara yönelik olarak işaretlenir: kişiselleştirilmiş reklam yoktur, yalnızca genel izleyiciye uygun reklamlar istenir ve reklam kimliği kullanılmaz. Reklam göstermek için Google'ın reklam kütüphanesi Google'a IP adresi (yaklaşık konum), reklam etkileşimleri, teşhis bilgisi ve uygulama kümesi kimliği gibi cihaz tanımlayıcıları gönderir (Google'ın gizlilik politikasına tabidir). Bouncy Zoo Plus alınmışsa reklam gösterilmez ve reklam istenmez.

Bouncy Zoo Plus isteğe bağlı, tek seferlik bir satın almadır; ek oyunları açar ve reklamları kaldırır. Yalnızca ebeveyn onayından sonra, Google Play üzerinden yapılır. Ödeme bilgilerini Google işler; uygulama ve yayıncı bu bilgileri görmez. Satın almayı doğrulamak için uygulamadaki Google Play satın alma kütüphanesi Google ile iletişim kurar ve Google'a teşhis bilgisi gönderebilir (Google'ın gizlilik politikasına tabidir). Uygulama yayıncıya veri göndermez.

Oyun ilerlemesi, ses tercihi, Boyama Kitabı eserleri ve satın alma durumu yalnızca bu cihazda saklanır. Uygulama silinirse yerel kayıtlar kaybolabilir; satın alma Google hesabına bağlıdır ve "Satın alımları geri yükle" ile geri gelir.

Games are played without an internet connection. The publisher does not collect personal data; the app does not ask for names, precise location, camera or microphone data. There are no accounts, usage measurement, crash reporting or social features.

In the free version, ads are shown through Google AdMob only when returning from a game to the game list, and at most once every few minutes; there are no ads during gameplay. Ad requests are tagged as child-directed: no personalized ads, only ads suitable for general audiences, and the advertising ID is not used. To serve ads, Google's ad library sends Google the IP address (approximate location), ad interactions, diagnostic information and device identifiers such as the App Set ID (subject to Google's privacy policy). If Bouncy Zoo Plus has been purchased, no ads are shown and none are requested.

Bouncy Zoo Plus is an optional one-time purchase that unlocks more games and removes ads. It is made only through Google Play, after a parental check. Payment details are handled by Google; the app and the publisher never see them. To verify purchases, the Google Play billing library in the app communicates with Google and may send diagnostic information to Google (subject to Google's privacy policy). The app does not send any data to the publisher.

Game progress, sound preferences, Coloring Book artwork and the purchase status are stored only on this device. Local records may be lost when the app is deleted; the purchase is tied to the Google account and returns with "Restore purchases".

Güncel gizlilik politikası / Current privacy policy:
https://kidolab-studio.github.io/legal/bouncy-zoo/privacy-policy

Gizlilik soruları için / Privacy questions:
kidolab.support@gmail.com

Bu ekran kısa bir özettir. Ayrıntılı ve güncel politika yukarıdaki adreste bulunur.
This screen is a summary. The full and current policy is available at the address above."""

# [ad, yapan, kaynak]
const SES_KAYNAKLARI := [
	["Interface Sounds, Impact Sounds, Music Jingles, Digital Audio, Casino Audio, RPG Audio", "Kenney", "kenney.nl"],
	["Boing", "Aeva", "opengameart.org/content/boing"],
	["Pleasing Bell Sound Effect", "Spring Spring", "opengameart.org/content/pleasing-bell-sound-effect"],
	["Steam whistle, Steam release sounds", "bart", "opengameart.org/content/steam-whistle"],
	["80 CC0 creature SFX, 30 CC0 SFX loops", "rubberduck", "opengameart.org"],
	["Children's Game Music 3 - Home", "heartade", "opengameart.org/content/childrens-game-music-3-home"],
	["Flowerbed Fields", "Zane Little Music", "opengameart.org/content/flowerbed-fields-loop"],
	["Feel Good Island", "Brandon Morris (döngü: AntumDeluge)", "opengameart.org/content/feel-good-island-loop"],
	["Cozy Puzzle Jingle / Result", "MintoDog", "opengameart.org/content/cozy-puzzle-jingle-result"],
	["Heavenly Loop", "isaiah658", "opengameart.org/content/heavenly-loop"],
	["Children's March Theme", "Cleyton Kauffman", "opengameart.org/content/childrens-march-theme"],
	["Joyful Jungle, Sunny City, Sky Blue Street, Fever Stadium, Pure Raceway, Blossom Mountain, Bravery Run", "MintoDog", "opengameart.org/users/mintodog"],
	["Applause in a large hall or church", "eXpl0it3r", "opengameart.org/content/applause-in-a-large-hall-or-church"],
	["Well Done", "qubodup", "opengameart.org/content/well-done"],
	["Cat Purr & Meow", "Kerzoven", "opengameart.org/content/cat-purr-meow"],
	["Dog Barking Mono", "Brandon Morris", "opengameart.org/content/dog-barking-mono"],
	["Cow Moos #1, Sheep #1, Ducks, Rooster Song", "Joseph Sardin", "bigsoundbank.com"],
	["Ribbit Frog Sounds", "EZduzziteh", "opengameart.org/content/ribbit-frog-sounds"],
]

const OFL := """This Font Software is licensed under the SIL Open Font License, Version 1.1.
This license is copied below, and is also available with a FAQ at:
http://scripts.sil.org/OFL


-----------------------------------------------------------
SIL OPEN FONT LICENSE Version 1.1 - 26 February 2007
-----------------------------------------------------------

PREAMBLE
The goals of the Open Font License (OFL) are to stimulate worldwide
development of collaborative font projects, to support the font creation
efforts of academic and linguistic communities, and to provide a free and
open framework in which fonts may be shared and improved in partnership
with others.

The OFL allows the licensed fonts to be used, studied, modified and
redistributed freely as long as they are not sold by themselves. The
fonts, including any derivative works, can be bundled, embedded, 
redistributed and/or sold with any software provided that any reserved
names are not used by derivative works. The fonts and derivatives,
however, cannot be released under any other type of license. The
requirement for fonts to remain under this license does not apply
to any document created using the fonts or their derivatives.

DEFINITIONS
"Font Software" refers to the set of files released by the Copyright
Holder(s) under this license and clearly marked as such. This may
include source files, build scripts and documentation.

"Reserved Font Name" refers to any names specified as such after the
copyright statement(s).

"Original Version" refers to the collection of Font Software components as
distributed by the Copyright Holder(s).

"Modified Version" refers to any derivative made by adding to, deleting,
or substituting -- in part or in whole -- any of the components of the
Original Version, by changing formats or by porting the Font Software to a
new environment.

"Author" refers to any designer, engineer, programmer, technical
writer or other person who contributed to the Font Software.

PERMISSION & CONDITIONS
Permission is hereby granted, free of charge, to any person obtaining
a copy of the Font Software, to use, study, copy, merge, embed, modify,
redistribute, and sell modified and unmodified copies of the Font
Software, subject to the following conditions:

1) Neither the Font Software nor any of its individual components,
in Original or Modified Versions, may be sold by itself.

2) Original or Modified Versions of the Font Software may be bundled,
redistributed and/or sold with any software, provided that each copy
contains the above copyright notice and this license. These can be
included either as stand-alone text files, human-readable headers or
in the appropriate machine-readable metadata fields within text or
binary files as long as those fields can be easily viewed by the user.

3) No Modified Version of the Font Software may use the Reserved Font
Name(s) unless explicit written permission is granted by the corresponding
Copyright Holder. This restriction only applies to the primary font name as
presented to the users.

4) The name(s) of the Copyright Holder(s) or the Author(s) of the Font
Software shall not be used to promote, endorse or advertise any
Modified Version, except to acknowledge the contribution(s) of the
Copyright Holder(s) and the Author(s) or with their explicit written
permission.

5) The Font Software, modified or unmodified, in part or in whole,
must be distributed entirely under this license, and must not be
distributed under any other license. The requirement for fonts to
remain under this license does not apply to any document created
using the Font Software.

TERMINATION
This license becomes null and void if any of the above conditions are
not met.

DISCLAIMER
THE FONT SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO ANY WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT
OF COPYRIGHT, PATENT, TRADEMARK, OR OTHER RIGHT. IN NO EVENT SHALL THE
COPYRIGHT HOLDER BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
INCLUDING ANY GENERAL, SPECIAL, INDIRECT, INCIDENTAL, OR CONSEQUENTIAL
DAMAGES, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
FROM, OUT OF THE USE OR INABILITY TO USE THE FONT SOFTWARE OR FROM
OTHER DEALINGS IN THE FONT SOFTWARE."""
