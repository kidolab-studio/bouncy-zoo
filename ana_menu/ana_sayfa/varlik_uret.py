# Ana sayfanın trambolin hayvanlarını hazırlar. Proje kökünden:  py ana_menu/ana_sayfa/varlik_uret.py
#
# - hayvanlar/<ad>.svg: Araba Yarışı'nın hayvan çizimlerinin KOPYASI (oyunlar/araba_yarisi/gorseller/hayvanlar/);
#   yerdeki gölge atılır (hayvan zıplarken gölge onunla havalanmasın). Uygulama simgesindeki hayvanlarla aynı.
# - sesler/<ad>.wav: aslan Müzik Kutusu'ndan, panda ve tavşan Hayvanları Besle'den KOPYADIR (hepsi oralarda
#   sentezlenmiş yer tutucular); fil burada sentezlenir (yumuşak, kısa bir "pıırr" borazan sesi).
# Hepsi projenin kendi üretimi; dış kaynak yok. Kopyalar elle değiştirilmez, bu betik yeniden yazar.

import math
import os
import re
import shutil
import sys

KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BURASI = os.path.join(KOK, "ana_menu", "ana_sayfa")
CIZIMLER = os.path.join(KOK, "oyunlar", "araba_yarisi", "gorseller", "hayvanlar")
SESLER = os.path.join(BURASI, "sesler")
sys.path.insert(0, os.path.join(KOK, "ortak", "ses"))
from sentez import check_all, glide, lowpass, save_loudness, smooth_env, voice  # noqa: E402

HAYVANLAR = ["aslan", "panda", "tavsan", "fil"]
KOPYA_SESLER = {
    "aslan": os.path.join(KOK, "oyunlar", "muzik_kutusu", "sesler", "aslan.wav"),
    "panda": os.path.join(KOK, "oyunlar", "hayvan_besle", "sesler", "panda.wav"),
    "tavsan": os.path.join(KOK, "oyunlar", "hayvan_besle", "sesler", "tavsan.wav"),
}


def cizimleri_kopyala() -> None:
    hedef = os.path.join(BURASI, "hayvanlar")
    os.makedirs(hedef, exist_ok=True)
    for ad in HAYVANLAR:
        with open(os.path.join(CIZIMLER, ad + ".svg"), encoding="utf-8") as f:
            metin = f.read()
        metin = re.sub(r'\n?\s*<ellipse[^>]*url\(#golge\)[^>]*/>', "", metin)
        with open(os.path.join(hedef, ad + ".svg"), "w", encoding="utf-8", newline="\n") as f:
            f.write(metin)


def fil() -> list:
    # Yumuşak borazan: perde hızla yükselir, biraz titreyerek iner; burundan gelen "u-a" ünlüsü
    s = 0.75
    return lowpass(voice(
        s,
        lambda t: glide([(0, 330), (0.12, 520), (0.5, 470), (0.75, 380)], t) * (1 + 0.03 * math.sin(2 * math.pi * 9 * t)),
        lambda t: smooth_env(t, s, 0.05, 0.3),
        lambda t: [(glide([(0, 600), (0.2, 900)], t), 120, 1.0), (1500, 160, 0.7), (2800, 260, 0.2)],
        buzz=1.0, breath=0.15, seed=21), 3200)


def sesleri_hazirla() -> None:
    os.makedirs(SESLER, exist_ok=True)
    for ad, yol in KOPYA_SESLER.items():
        shutil.copyfile(yol, os.path.join(SESLER, ad + ".wav"))
    save_loudness(SESLER, "fil.wav", fil(), 0.085)


if __name__ == "__main__":
    cizimleri_kopyala()
    sesleri_hazirla()
    sys.exit(0 if check_all(SESLER) else 1)
