# Hayvan Postacısı sesleri: sadece Python standart kütüphanesiyle üretilir.
# Çalıştırma: py ses_uret.py   (bu klasöre .wav yazar, sonunda hepsini denetler)
# Ortak yardımcılar ortak/ses/sentez.py içinde; pop, hayır, kıkırdama, gün sonu ve final Hayvanları Besle'nin, temiz,
# adim ve seamless Hayvan Banyosu'nun ses_uret.py'sinden (oradan içe aktarılır, o dosyalara dokunulmaz). Hepsi
# save_loudness() ile eşitlenir.
#
# - Döngüler: motor (posta arabası sürülürken), cirt (bant kutuya çekilirken; ikisini de sesler.gd döngü yapar,
#   hareket durunca susar).
# - Kısa sesler: zarf (mektup banttan alınınca kâğıt hışırtısı), goz (mektup göze girince tahta "tık"), kutu (mektup
#   posta kutusuna girince metal kapak "tın-tak"), korna (araba yola çıkınca ve postaneye dönünce iki kısa "düt düt"),
#   bant (mektup bantta kayarken kısa uğultu), karton (kutu tezgaha konunca tok karton sesi), kapak (kutunun kapağı
#   kapanınca "pof"), sayfa (albüm sayfası) ve cikartma (pul kazanılınca; ikisi Hayvan Pastanesi'nden), terazi (kutu teraziye konunca "ding"), pul (pul yapışınca "pıt"), muhur (mühür "küt"), hayir, temiz, adim, pop, kikir, gun_sonu, final.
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
from sentez import RATE, bandpass, bell, envelope, lowpass, mix, note, noise, check_all, save_loudness, sweep  # noqa: E402


def _load(name: str, path: str):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


besle = _load("besle_ses", os.path.join(BESLE, "ses_uret.py"))
banyo = _load("banyo_ses", os.path.join(GAMES, "hayvan_banyosu", "sesler", "ses_uret.py"))
pastane = _load("pastane_ses", os.path.join(GAMES, "hayvan_pastanesi", "sesler", "ses_uret.py"))

TARGET = 0.1
VOICES = ["kedi", "kopek", "inek", "tavsan", "maymun", "fare", "ayi", "sincap", "panda", "kus"]


def save(name: str, samples: list, target: float = TARGET) -> None:
    save_loudness(HERE, name, samples, target)


def motor_loop() -> list:
    # Posta arabasının motoru: yumuşak, oyuncak gibi tıkırdayan pes uğultu
    s = 1.2
    out = []
    for i in range(int(RATE * s)):
        t = i / RATE
        chug = 0.65 + 0.35 * abs(math.sin(2 * math.pi * 7.5 * t))
        v = math.sin(2 * math.pi * 95 * t) * 0.55 + math.sin(2 * math.pi * 190 * t) * 0.25
        v += math.sin(2 * math.pi * 285 * t) * 0.08
        out.append(v * chug)
    mix(out, [v * 0.18 for v in bandpass(noise(s, 201), 150, 900)], 0.0, 1.0)
    return banyo.seamless(lowpass(out, 1200))


def paper() -> list:
    # Mektup alındı: kısa kâğıt hışırtısı
    out = envelope(bandpass(noise(0.18, 202), 1500, 7000), 0.005, 18.0)
    mix(out, envelope(bandpass(noise(0.1, 203), 2500, 8000), 0.003, 30.0), 0.08, 0.6)
    return out


def slot() -> list:
    # Mektup göze girdi: kâğıt kayması ve tahta "tık"
    out = envelope(bandpass(noise(0.12, 204), 1200, 6000), 0.004, 25.0)
    mix(out, sweep(520, 360, 0.07, 0.001, 50.0, 0.6), 0.07, 0.8)
    mix(out, envelope(bandpass(noise(0.06, 205), 300, 1800), 0.001, 60.0), 0.07, 0.6)
    return lowpass(out, 6000)


def mailbox() -> list:
    # Mektup posta kutusuna girdi: metal kapak "tın-tak" ve küçük çan
    out = bell(note("E6"), 0.3, 14.0)
    mix(out, bell(note("B6"), 0.2, 18.0), 0.0, 0.35)
    mix(out, envelope(bandpass(noise(0.05, 206), 800, 4000), 0.001, 70.0), 0.0, 0.5)
    mix(out, envelope(bandpass(noise(0.06, 207), 600, 3000), 0.001, 60.0), 0.16, 0.7)
    mix(out, bell(note("G6"), 0.25, 16.0), 0.16, 0.3)
    return out


def horn() -> list:
    # İki kısa, sevimli korna "düt düt"
    out = []
    for start in (0.0, 0.2):
        tone = []
        for i in range(int(RATE * 0.15)):
            t = i / RATE
            v = math.sin(2 * math.pi * 440 * t) * 0.5 + math.sin(2 * math.pi * 554 * t) * 0.4
            v += math.sin(2 * math.pi * 880 * t) * 0.12
            tone.append(v)
        mix(out, envelope(tone, 0.01, 4.0), start, 1.0)
    return lowpass(out, 3500)


def belt() -> list:
    # Bant: mektup kayarken kısa yumuşak uğultu
    out = []
    for i in range(int(RATE * 0.45)):
        t = i / RATE
        out.append(math.sin(2 * math.pi * 130 * t) * 0.4 + math.sin(2 * math.pi * 260 * t) * 0.15)
    mix(out, [v * 0.3 for v in bandpass(noise(0.45, 208), 300, 1500)], 0.0, 1.0)
    return envelope(lowpass(out, 1500), 0.06, 4.0)


def tape_loop() -> list:
    # Koli bandı çekiliyor: cızırtılı, yapışkan "cırrrt"
    s = 1.0
    out = bandpass(noise(s, 209), 1500, 7000)
    out = [v * (0.55 + 0.45 * abs(math.sin(2 * math.pi * 23 * i / RATE))) for i, v in enumerate(out)]
    return banyo.seamless(lowpass(out, 8000))


def cardboard() -> list:
    # Kutu tezgaha kondu: boş kartonun tok "donk"u
    out = sweep(200, 120, 0.18, 0.002, 20.0, 0.6)
    mix(out, envelope(bandpass(noise(0.12, 210), 250, 1600), 0.002, 30.0), 0.0, 0.8)
    return lowpass(out, 3000)


def flap() -> list:
    # Kapak kapandı: yumuşak "pof"
    out = envelope(bandpass(noise(0.15, 211), 300, 2000), 0.004, 22.0)
    mix(out, sweep(260, 160, 0.1, 0.002, 30.0, 0.6), 0.0, 0.5)
    return lowpass(out, 2500)


def scale_ding() -> list:
    # Kutu teraziye kondu: yay "boing"ciği ve küçük çan
    out = sweep(300, 520, 0.12, 0.002, 18.0, 0.6)
    mix(out, bell(note("A6"), 0.5, 7.0), 0.1, 0.5)
    return out


def stamp_stick() -> list:
    # Pul yapıştı: minik "pıt" ve parıltı
    out = sweep(900, 1500, 0.05, 0.001, 50.0, 0.5)
    mix(out, bell(note("D7"), 0.22, 14.0), 0.03, 0.25)
    return out


def rubber_stamp() -> list:
    # Mühür basıldı: tok "küt"
    out = sweep(140, 70, 0.16, 0.001, 28.0, 0.6)
    mix(out, envelope(bandpass(noise(0.1, 212), 200, 1200), 0.001, 40.0), 0.0, 0.9)
    return lowpass(out, 2200)


def copy_voices() -> None:
    for name in VOICES:
        shutil.copyfile(os.path.join(BESLE, name + ".wav"), os.path.join(HERE, name + ".wav"))
        print(name + ".wav (Hayvanları Besle'den kopya)")


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    save("motor.wav", motor_loop())
    save("zarf.wav", paper())
    save("goz.wav", slot())
    save("kutu.wav", mailbox())
    save("korna.wav", horn())
    save("bant.wav", belt())
    save("cirt.wav", tape_loop())
    save("karton.wav", cardboard())
    save("kapak.wav", flap())
    save("terazi.wav", scale_ding())
    save("pul.wav", stamp_stick())
    save("muhur.wav", rubber_stamp())
    save("sayfa.wav", pastane.page_turn())
    save("cikartma.wav", pastane.sticker())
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
