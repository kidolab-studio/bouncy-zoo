# Hayvan Pastanesi sesleri: sadece Python standart kütüphanesiyle üretilir.
# Çalıştırma: python ses_uret.py   (bu klasöre .wav yazar, sonunda hepsini denetler)
# Ortak yardımcılar ortak/ses/sentez.py içinde; pop, çiğneme, hayır ve kıkırdama Hayvanları Besle'nin, temiz, adim ve
# seamless Hayvan Banyosu'nun ses_uret.py'sinden (oradan içe aktarılır, o dosyalara dokunulmaz).
# Hepsi save_loudness() ile eşitlenir.
#
# - Döngüler (parmak hareket ettikçe açılır, durunca susar; sesler.gd döngü yapar): dok (un dökülürken hışırtı),
#   karistir (kaşıkla hamur karıştırma), oklava (hamur açma: yumuşak yuvarlanma), sir (sır sürme: kaygan),
#   serp (serpme kabındaki şekerlerin tıkırtısı).
# - Kısa sesler: kapi (müşteri gelince kapı zili), kalip (kalıp basılınca "tık-puf"), firin (fırın kapağı), ding
#   (pişti), sus (süs konunca), zil (servis zili), hayir (yanlış seçim: yumuşak "ıh-ıh"), nom (ısırık), afiyet
#   (müşteri yiyip sevinince), gun_sonu (üç müşteri bitince), final (son gün), sayfa (albüm sayfası), cikartma
#   (çıkartma kazanılınca), temiz (adım bitince ışıltı), adim,
#   pop, kikir.
# - Hayvan sesleri Hayvanları Besle'den KOPYADIR (bu betik kopyalar): kedi, kopek, inek (CC0 kayıtlar,
#   bkz. CREDITS.md) ve tavsan, maymun, fare, ayi, sincap, panda, kus (orada sentezlenmiş yer tutucular).

import importlib.util
import math
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
GAMES = os.path.join(HERE, "..", "..")
BESLE = os.path.join(GAMES, "hayvan_besle", "sesler")
sys.path.insert(0, os.path.join(GAMES, "..", "ortak", "ses"))
from sentez import RATE, bandpass, bell, envelope, lowpass, melody, mix, note, noise, check_all, save_loudness, sweep  # noqa: E402


def _load(name: str, path: str):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


besle = _load("besle_ses", os.path.join(BESLE, "ses_uret.py"))
banyo = _load("banyo_ses", os.path.join(GAMES, "hayvan_banyosu", "sesler", "ses_uret.py"))

TARGET = 0.1
VOICES = ["kedi", "kopek", "inek", "tavsan", "maymun", "fare", "ayi", "sincap", "panda", "kus"]


def save(name: str, samples: list, target: float = TARGET) -> None:
    save_loudness(HERE, name, samples, target)


# --- Döngüler ---

def pour_loop() -> list:
    # Un dökülüyor: yumuşak, kuru hışırtı
    out = bandpass(noise(1.2, 81), 900, 5000)
    out = [v * (0.75 + 0.25 * math.sin(2 * math.pi * 1.7 * i / RATE)) for i, v in enumerate(out)]
    return banyo.seamless(lowpass(out, 5500))


def stir_loop() -> list:
    # Hamur karıştırma: ağır, yapışkan "şlop şlop" ve kaşığın kaseye hafif sürtünmesi
    s = 1.4
    out = bandpass(noise(s, 82), 200, 1400)
    out = [v * (0.4 + 0.6 * abs(math.sin(2 * math.pi * 1.4 * i / RATE))) for i, v in enumerate(out)]
    for k in range(4):
        mix(out, sweep(300 + k * 30, 160, 0.12, 0.01, 16.0, 0.7), 0.1 + k * 0.33, 0.5)
    return banyo.seamless(lowpass(out, 1800))


def roll_loop() -> list:
    # Oklava: hamurun üstünde yumuşak yuvarlanma, pes uğultu
    out = bandpass(noise(1.3, 83), 120, 700)
    out = [v * (0.6 + 0.4 * math.sin(2 * math.pi * 2.2 * i / RATE)) for i, v in enumerate(out)]
    return banyo.seamless(lowpass(out, 900))


def icing_loop() -> list:
    # Sır sürme: kaygan, ıslak sürtünme
    out = bandpass(noise(1.3, 84), 300, 2000)
    out = [v * (0.55 + 0.45 * abs(math.sin(2 * math.pi * 2.4 * i / RATE))) for i, v in enumerate(out)]
    for k in range(5):
        mix(out, sweep(300 + k * 40, 560 + k * 50, 0.08, 0.006, 20.0, 0.7), 0.05 + k * 0.25, 0.25)
    return banyo.seamless(lowpass(out, 2400))


def sprinkle_loop() -> list:
    # Serpme kabı: kavanozda sallanan şekerlerin hafif hışırtısı ve üstünde yumuşak, tiz tıkırtılar
    out = [v * 0.25 for v in bandpass(noise(1.0, 89), 2500, 8000)]
    for k in range(26):
        t = (k * 0.0383 + (k * 7 % 5) * 0.004) % 0.96
        mix(out, envelope(bandpass(noise(0.03, 90 + k), 3000, 8000), 0.003, 90.0), t, 0.5 + 0.3 * ((k * 3) % 4) / 3)
    return banyo.seamless(lowpass(out, 8500), 0.05)


# --- Kısa sesler ---

def door_bell() -> list:
    # Müşteri geldi: kapıdaki küçük çanın iki tatlı notası
    out = bell(note("E6"), 0.9, 4.0)
    mix(out, bell(note("C6"), 0.9, 4.0), 0.18, 0.9)
    return out


def stamp() -> list:
    # Kalıp basıldı: yumuşak "tık" ve hamurun "puf"u
    out = sweep(900, 500, 0.05, 0.001, 60.0, 0.6)
    mix(out, envelope(bandpass(noise(0.15, 85), 200, 1200), 0.005, 18.0), 0.03, 0.8)
    return lowpass(out, 4000)


def oven_door() -> list:
    # Fırın kapağı: kısa metal "klak" ve hava üflemesi
    out = sweep(500, 260, 0.08, 0.001, 35.0, 0.6)
    mix(out, envelope(bandpass(noise(0.3, 86), 300, 2000), 0.02, 8.0), 0.02, 0.5)
    return lowpass(out, 4000)


def ding() -> list:
    # Pişti: parlak tek çan
    out = bell(note("A6"), 1.0, 3.0)
    mix(out, bell(note("A7"), 0.6, 5.0), 0.0, 0.2)
    return out


def deco() -> list:
    # Süs kondu: minik "pıt" ve parıltı
    out = sweep(800, 1600, 0.05, 0.001, 50.0, 0.5)
    mix(out, bell(note("E7"), 0.25, 12.0), 0.03, 0.25)
    return out


def service_bell() -> list:
    # Servis zili: "dıııng"
    out = bell(note("D7"), 1.2, 2.5)
    mix(out, bell(note("D6"), 1.0, 3.0), 0.0, 0.4)
    return out


def happy() -> list:
    # Müşteri yedi ve sevindi: zıplayan dört nota
    out = melody(["C5", "E5", "G5", "C6"], 0.09, 0.5)
    mix(out, bell(note("G7"), 0.5, 7.0), 0.28, 0.25)
    return out


def page_turn() -> list:
    # Albüm sayfası çevrildi: kısa kağıt hışırtısı (Hayvan Doktoru'ndaki gibi)
    out = envelope(bandpass(noise(0.25, 71), 1200, 6000), 0.03, 12.0)
    out = [v * (1.0 - i / len(out)) for i, v in enumerate(out)]
    return lowpass(out, 7000)


def sticker() -> list:
    # Çıkartma kazanıldı: yukarı süzülen "fıııt" ve iki parlak çan (Hayvan Doktoru'ndaki gibi)
    out = sweep(600, 1800, 0.18, 0.004, 10.0, 0.6)
    mix(out, bell(note("G6"), 0.4, 8.0), 0.12, 0.4)
    mix(out, bell(note("C7"), 0.4, 8.0), 0.2, 0.35)
    return out


def copy_voices() -> None:
    for name in VOICES:
        shutil.copyfile(os.path.join(BESLE, name + ".wav"), os.path.join(HERE, name + ".wav"))
        print(name + ".wav (Hayvanları Besle'den kopya)")


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    save("dok.wav", pour_loop())
    save("karistir.wav", stir_loop())
    save("oklava.wav", roll_loop())
    save("sir.wav", icing_loop())
    save("serp.wav", sprinkle_loop())
    save("kapi.wav", door_bell())
    save("kalip.wav", stamp())
    save("firin.wav", oven_door())
    save("ding.wav", ding())
    save("sus.wav", deco())
    save("zil.wav", service_bell())
    save("hayir.wav", besle.refuse())
    save("nom.wav", besle.chew())
    save("afiyet.wav", happy())
    save("gun_sonu.wav", besle.level_end())
    save("final.wav", besle.finale())
    save("sayfa.wav", page_turn())
    save("cikartma.wav", sticker())
    save("temiz.wav", banyo.clean())
    save("adim.wav", banyo.step_done())
    save("pop.wav", besle.pop())
    save("kikir.wav", besle.giggle())
    copy_voices()
    if not check_all(HERE):
        print("\nDenetim: SORUN VAR")
        sys.exit(1)
    print("\nDenetim: hepsi tamam")
