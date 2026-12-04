# Hayvan İnşaatçıları sesleri: sadece Python standart kütüphanesiyle üretilir.
# Çalıştırma: python ses_uret.py   (bu klasöre .wav yazar, sonunda hepsini denetler)
# Ortak yardımcılar ortak/ses/sentez.py içinde; pop, hayır ve kıkırdama Hayvanları Besle'nin, temiz, adim ve seamless
# Hayvan Banyosu'nun ses_uret.py'sinden (oradan içe aktarılır, o dosyalara dokunulmaz). Hepsi save_loudness() ile
# eşitlenir.
#
# - Döngüler (parmak hareket ettikçe açılır, durunca susar; sesler.gd döngü yapar): kazi (kepçe toprağı kazıyor),
#   beton (mikserden akan koyu beton), rulo (rulo çatıyı boyuyor), vinc (vincin motoru), su (kovadan akan su),
#   silindir (yol silindiri).
# - Kısa sesler: tugla (tuğla sırası oturunca "tok tok"), pencere (cam "tın"), kapi (tahta kapı "tok" ve menteşe),
#   cati (çatı ya da kütükler oturunca "güm" ve toz), cekic (çekiç çiviye "tink"), tahta (ahır paneli "tok"), sus (parça oturunca parıltı), ev (ev bitince sevinçli ezgi), hayir (yanlış
#   seçim), temiz (adım bitince ışıltı), adim, pop, kikir, gun_sonu ve final (Besle'den).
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

def dig_loop() -> list:
    # Kepçe toprağı kazıyor: kumlu, hışırtılı sürtünme ve ara ara düşen toprak topakları
    s = 1.4
    out = bandpass(noise(s, 91), 250, 2600)
    out = [v * (0.45 + 0.55 * abs(math.sin(2 * math.pi * 1.2 * i / RATE))) for i, v in enumerate(out)]
    for k in range(6):
        mix(out, envelope(bandpass(noise(0.08, 92 + k), 120, 700), 0.004, 30.0), 0.05 + k * 0.22, 0.6)
    return banyo.seamless(lowpass(out, 3000))


def concrete_loop() -> list:
    # Mikserden akan beton: koyu, ağır akış ve yumuşak "glup"lar
    s = 1.4
    out = bandpass(noise(s, 93), 90, 700)
    out = [v * (0.6 + 0.4 * math.sin(2 * math.pi * 1.6 * i / RATE)) for i, v in enumerate(out)]
    for k in range(5):
        mix(out, sweep(220 + k * 25, 120, 0.14, 0.01, 14.0, 0.6), 0.08 + k * 0.26, 0.45)
    return banyo.seamless(lowpass(out, 900))


def roller_loop() -> list:
    # Boya rulosu: ıslak, yapışkan yuvarlanma
    out = bandpass(noise(1.3, 94), 200, 1800)
    out = [v * (0.55 + 0.45 * abs(math.sin(2 * math.pi * 2.0 * i / RATE))) for i, v in enumerate(out)]
    for k in range(5):
        mix(out, sweep(260 + k * 30, 420 + k * 30, 0.08, 0.006, 18.0, 0.7), 0.06 + k * 0.25, 0.2)
    return banyo.seamless(lowpass(out, 2000))


def crane_loop() -> list:
    # Vincin motoru: yumuşak, pes vızıltı (oyuncak gibi)
    s = 1.2
    out = []
    for i in range(int(RATE * s)):
        t = i / RATE
        wobble = 1.0 + 0.03 * math.sin(2 * math.pi * 3.0 * t)
        v = math.sin(2 * math.pi * 110 * wobble * t) * 0.6 + math.sin(2 * math.pi * 220 * wobble * t) * 0.25
        v += math.sin(2 * math.pi * 330 * wobble * t) * 0.1
        out.append(v)
    mix(out, [v * 0.15 for v in bandpass(noise(s, 95), 400, 2000)], 0.0, 1.0)
    return banyo.seamless(lowpass(out, 1500))


def water_loop() -> list:
    # Kovadan akan su: yumuşak şırıltı ve küçük damlalar
    out = [v * 0.6 for v in bandpass(noise(1.3, 103), 600, 4000)]
    out = [v * (0.7 + 0.3 * math.sin(2 * math.pi * 3.1 * i / RATE)) for i, v in enumerate(out)]
    for k in range(10):
        mix(out, sweep(700 + k * 60, 1200 + k * 40, 0.05, 0.004, 40.0, 0.7), 0.04 + k * 0.12, 0.25)
    return banyo.seamless(lowpass(out, 5000))


def roller_engine_loop() -> list:
    # Yol silindiri: tok motor gürültüsü ve ağır yuvarlanma
    s = 1.2
    out = []
    for i in range(int(RATE * s)):
        t = i / RATE
        v = math.sin(2 * math.pi * 70 * t) * 0.5 + math.sin(2 * math.pi * 140 * t) * 0.25 * (0.6 + 0.4 * math.sin(2 * math.pi * 6 * t))
        out.append(v)
    mix(out, [v * 0.4 for v in bandpass(noise(s, 104), 80, 500)], 0.0, 1.0)
    return banyo.seamless(lowpass(out, 900))


# --- Kısa sesler ---

def brick() -> list:
    # Tuğla sırası oturdu: iki kısa, tok "tok"
    out = envelope(bandpass(noise(0.12, 96), 300, 1600), 0.002, 40.0)
    mix(out, sweep(420, 260, 0.08, 0.001, 45.0, 0.6), 0.0, 0.7)
    mix(out, envelope(bandpass(noise(0.12, 97), 300, 1600), 0.002, 40.0), 0.12, 0.8)
    mix(out, sweep(380, 240, 0.08, 0.001, 45.0, 0.6), 0.12, 0.6)
    return lowpass(out, 3500)


def window() -> list:
    # Pencere oturdu: cam "tın"
    out = bell(note("C7"), 0.6, 7.0)
    mix(out, bell(note("G7"), 0.4, 9.0), 0.04, 0.4)
    mix(out, envelope(bandpass(noise(0.05, 98), 2000, 7000), 0.002, 60.0), 0.0, 0.3)
    return out


def door() -> list:
    # Kapı oturdu: tahta "tok" ve küçük menteşe gıcırtısı
    out = envelope(bandpass(noise(0.15, 99), 150, 1000), 0.002, 30.0)
    mix(out, sweep(300, 180, 0.1, 0.001, 30.0, 0.6), 0.0, 0.8)
    mix(out, sweep(900, 1300, 0.18, 0.02, 10.0, 0.8), 0.12, 0.15)
    return lowpass(out, 3000)


def roof() -> list:
    # Çatı oturdu: yumuşak "güm" ve toz hışırtısı
    out = sweep(160, 70, 0.3, 0.002, 12.0, 0.5)
    mix(out, envelope(bandpass(noise(0.4, 100), 400, 3000), 0.01, 9.0), 0.02, 0.35)
    return lowpass(out, 3000)


def hammer() -> list:
    # Çekiç çiviye vurdu: kısa metal "tink" ve tahtanın tok sesi
    out = bell(note("A6"), 0.25, 18.0)
    mix(out, bell(note("E7"), 0.18, 24.0), 0.0, 0.4)
    mix(out, envelope(bandpass(noise(0.08, 101), 400, 2500), 0.001, 50.0), 0.0, 0.8)
    mix(out, sweep(320, 200, 0.06, 0.001, 50.0, 0.6), 0.0, 0.5)
    return lowpass(out, 7000)


def plank() -> list:
    # Ahır paneli oturdu: boş tahtanın tok "donk"u
    out = sweep(240, 150, 0.22, 0.002, 18.0, 0.6)
    mix(out, envelope(bandpass(noise(0.15, 102), 200, 1400), 0.002, 28.0), 0.0, 0.7)
    mix(out, sweep(480, 300, 0.1, 0.001, 30.0, 0.6), 0.0, 0.25)
    return lowpass(out, 3000)


def deco() -> list:
    # Parça oturdu: minik "pıt" ve parıltı (Hayvan Pastanesi'ndeki gibi)
    out = sweep(800, 1600, 0.05, 0.001, 50.0, 0.5)
    mix(out, bell(note("E7"), 0.25, 12.0), 0.03, 0.25)
    return out


def house_done() -> list:
    # Ev bitti: yukarı tırmanan neşeli ezgi ve parlak çan
    out = melody(["C5", "E5", "G5", "E5", "G5", "C6"], 0.1, 0.6)
    mix(out, bell(note("C7"), 0.7, 5.0), 0.5, 0.3)
    return out


def copy_voices() -> None:
    for name in VOICES:
        shutil.copyfile(os.path.join(BESLE, name + ".wav"), os.path.join(HERE, name + ".wav"))
        print(name + ".wav (Hayvanları Besle'den kopya)")


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    save("kazi.wav", dig_loop())
    save("beton.wav", concrete_loop())
    save("rulo.wav", roller_loop())
    save("vinc.wav", crane_loop())
    save("su.wav", water_loop())
    save("silindir.wav", roller_engine_loop())
    save("tugla.wav", brick())
    save("pencere.wav", window())
    save("kapi.wav", door())
    save("cati.wav", roof())
    save("cekic.wav", hammer())
    save("tahta.wav", plank())
    save("sus.wav", deco())
    save("ev.wav", house_done())
    save("hayir.wav", besle.refuse())
    save("gun_sonu.wav", besle.level_end())
    save("final.wav", besle.finale())
    save("temiz.wav", banyo.clean())
    save("adim.wav", banyo.step_done())
    save("pop.wav", besle.pop())
    save("kikir.wav", besle.giggle())
    copy_voices()
    if not check_all(HERE):
        print("\nDenetim: SORUN VAR")
        sys.exit(1)
    print("\nDenetim: hepsi tamam")
