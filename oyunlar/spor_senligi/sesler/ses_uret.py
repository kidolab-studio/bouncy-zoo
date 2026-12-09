# Hayvan Spor Şenliği sesleri: sadece Python standart kütüphanesiyle üretilir.
# Çalıştırma: py ses_uret.py   (bu klasöre .wav yazar, sonunda hepsini denetler)
# Ortak yardımcılar ortak/ses/sentez.py içinde; pop, kıkırdama, gün sonu ve final Hayvanları Besle'nin, temiz ve
# adim Hayvan Banyosu'nun ses_uret.py'sinden (oradan içe aktarılır, o dosyalara dokunulmaz). Hepsi save_loudness()
# ile eşitlenir.
#
# - duduk: başlama düdüğü (kısa, yumuşak, titreşimli "fırrt"; kulak tırmalamasın diye pes ve süzgeçli).
# - kosu: koşarken bir ayak sesi (yumuşak "pat"; dal hızlandıkça daha sık çalar).
# - zipla: tahtadan sıçrayış ("vınnn" yükselen hava sesi + tahta "tok").
# - kum: kuma iniş (yumuşak "pof" + saçılan kum hışırtısı).
# - alkis: tribünden alkış ve tezahürat (gürültü patlamaları; birkaç kişi, dağınık).
# - madalya: madalya boyna takılınca parlak "çın" (iki çan).
# - rekor: rekor kırılınca kısa yükselen melodi.
# - hop: çuvalla hop (tok, yumuşak "pof"); super: ritimde süper hop (yükselen parlak "tiriring").
# - su: kısa su şıpırtısı (zayıf kulaç, duvara değme); kulac: güçlü kulaç (şıpırtı + hışırtı).
# - atis: top atılınca hafif "vuş"; sekme: top yere / panoya sekince tok "bom"; cember: çembere değince yumuşak
#   metal "tonk"; file: basket olunca file "fışş" ve küçük çan.
# - pedal: pedal çeyrek tur dönünce zincir "tık"; zil: bisiklet bitişte "zırr zırr" zili; kar: kayak karda
#   dönünce "şşşt".
# - pop, kikir, hayir, temiz, adim, gun_sonu, final: öteki oyunlardan (hayir: kapalı mekâna dokununca).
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


def whistle() -> list:
    # Başlama düdüğü: iki kısa titreşimli ton ("fırt-fırrrt"), yumuşak süzgeçli
    out = []
    for start, length in ((0.0, 0.12), (0.18, 0.38)):
        part = []
        for i in range(int(RATE * length)):
            t = i / RATE
            trill = 1.0 + 0.04 * math.sin(2 * math.pi * 28 * t)
            env = min(1.0, t / 0.015) * min(1.0, (length - t) / 0.04)
            v = math.sin(2 * math.pi * 1650 * trill * t) * 0.8 + math.sin(2 * math.pi * 3300 * trill * t) * 0.12
            part.append(v * env * (0.75 + 0.25 * abs(math.sin(2 * math.pi * 28 * t))))
        mix(out, part, start)
    mix(out, [v * 0.15 for v in bandpass(noise(0.56, 301), 1200, 4000)], 0.0, 1.0)
    return lowpass(out, 3800)


def footstep() -> list:
    # Koşu adımı: yumuşak "pat"
    out = envelope(bandpass(noise(0.08, 302), 150, 1400), 0.002, 45.0)
    mix(out, sweep(180, 110, 0.06, 0.001, 55.0), 0.0, 0.5)
    return out


def jump() -> list:
    # Sıçrayış: tahta "tok" + yükselen hava "vınnn"
    out = sweep(330, 220, 0.08, 0.001, 45.0)
    mix(out, envelope(bandpass(noise(0.05, 303), 300, 2000), 0.001, 70.0), 0.0, 0.5)
    air = []
    n = int(RATE * 0.35)
    for i in range(n):
        t = i / RATE
        air.append(math.sin(2 * math.pi * (300 + 500 * t / 0.35) * t) * min(1.0, t / 0.05) * math.exp(-5 * t) * 0.35)
    mix(out, air, 0.03)
    mix(out, [v * 0.25 for v in envelope(bandpass(noise(0.35, 304), 800, 3000), 0.06, 6.0)], 0.03)
    return out


def sand() -> list:
    # Kuma iniş: tok "pof" ve saçılan kum
    out = envelope(lowpass(noise(0.3, 305), 500), 0.003, 14.0)
    mix(out, sweep(140, 70, 0.15, 0.002, 18.0), 0.0, 0.6)
    mix(out, envelope(bandpass(noise(0.35, 306), 2000, 7000), 0.02, 9.0), 0.04, 0.35)
    return out


def applause() -> list:
    # Alkış ve tezahürat: dağınık el çırpmaları (kısa gürültü patlamaları) + hafif "yaşasın" mırıltısı
    length = 1.8
    out = [0.0] * int(RATE * length)
    claps = 70
    for k in range(claps):
        start = (k * 0.6180339 % 1.0) * (length - 0.25)
        clap = envelope(bandpass(noise(0.05, 400 + k), 700 + (k * 97) % 900, 5000), 0.001, 60.0)
        fade = 1.0 if start < length * 0.6 else (length - start) / (length * 0.4)
        mix(out, clap, start, 0.45 * fade)
    crowd = []
    for i in range(int(RATE * length)):
        t = i / RATE
        f0 = 260 + 40 * math.sin(2 * math.pi * 1.3 * t)
        env = min(1.0, t / 0.15) * max(0.0, 1.0 - t / length) ** 1.5
        crowd.append((math.sin(2 * math.pi * f0 * t) + 0.5 * math.sin(2 * math.pi * f0 * 1.5 * t)) * env * 0.08)
    mix(out, lowpass(crowd, 1500), 0.0)
    return out


def medal() -> list:
    # Madalya: parlak iki çan "çın-çın"
    out = bell(note("E6"), 0.6, 6.0)
    mix(out, bell(note("B6"), 0.7, 5.0), 0.09, 0.8)
    mix(out, bell(note("E7"), 0.5, 7.0), 0.18, 0.4)
    return out


def record() -> list:
    # Rekor: kısa yükselen neşeli melodi
    return melody(["C5", "E5", "G5", "C6", None, "G5", "C6"], 0.09, 0.45)


def sack_hop() -> list:
    # Çuvalla hop: kalın, yumuşak "pof" ve çuval hışırtısı
    out = sweep(150, 80, 0.14, 0.002, 22.0)
    mix(out, envelope(lowpass(noise(0.12, 310), 700), 0.002, 25.0), 0.0, 0.7)
    mix(out, envelope(bandpass(noise(0.1, 311), 1500, 5000), 0.003, 35.0), 0.0, 0.25)
    return out


def super_hop() -> list:
    # Süper hop: üç hızlı yükselen çan
    out = []
    for k, n in enumerate(["E6", "G#6", "B6"]):
        mix(out, bell(note(n), 0.35, 9.0), k * 0.05, 0.8 - k * 0.15)
    return out


def splash(seed: int, length: float) -> list:
    # Su: bant geçiren gürültü patlamaları (damlacıklar) ve kısa "blup"
    out = envelope(bandpass(noise(length, seed), 600, 5000), 0.004, 9.0 / length)
    for k in range(5):
        mix(out, sweep(500 + 170 * k, 900 + 200 * k, 0.05, 0.002, 60.0), 0.02 + k * length * 0.12, 0.25)
    return lowpass(out, 6000)


def stroke() -> list:
    # Güçlü kulaç: hışırtı ve şıpırtı
    out = envelope(bandpass(noise(0.3, 320), 300, 2500), 0.04, 7.0)
    mix(out, splash(321, 0.25), 0.08, 0.9)
    return out


def throw() -> list:
    # Atış: hafif hava "vuş"
    return envelope(bandpass(noise(0.3, 330), 500, 2500), 0.06, 9.0)


def bounce() -> list:
    # Top sekmesi: tok "bom"
    out = sweep(190, 110, 0.18, 0.001, 18.0)
    mix(out, envelope(lowpass(noise(0.05, 331), 1200), 0.001, 60.0), 0.0, 0.5)
    return out


def rim() -> list:
    # Çember: yumuşak metal "tonk"
    out = bell(note("A4"), 0.45, 8.0)
    mix(out, bell(note("E5") * 1.07, 0.3, 12.0), 0.0, 0.4)
    return lowpass(out, 3500)


def net() -> list:
    # File: "fışş" ve küçük çan
    out = envelope(bandpass(noise(0.35, 332), 2000, 8000), 0.01, 9.0)
    mix(out, bell(note("C6"), 0.5, 7.0), 0.05, 0.5)
    mix(out, bell(note("G6"), 0.5, 7.0), 0.12, 0.4)
    return out


def pedal_click() -> list:
    # Zincir tıkı: kısa metalik tık
    out = envelope(bandpass(noise(0.04, 350), 2500, 8000), 0.001, 90.0)
    mix(out, bell(note("E7"), 0.05, 60.0), 0.0, 0.3)
    return out


def bike_bell() -> list:
    # Bisiklet zili: iki parlak "zırr"
    out = []
    for k in range(2):
        ring = bell(note("A6"), 0.4, 7.0)
        mix(ring, bell(note("A6") * 1.5, 0.4, 9.0), 0.0, 0.4)
        trill = [v * (0.7 + 0.3 * math.sin(2 * math.pi * 32 * i / RATE)) for i, v in enumerate(ring)]
        mix(out, trill, k * 0.22)
    return out


def snow() -> list:
    # Kar: kayak dönünce yumuşak "şşşt"
    return envelope(bandpass(noise(0.3, 352), 1500, 7000), 0.04, 9.0)


def copy_voices() -> None:
    for name in VOICES:
        shutil.copyfile(os.path.join(BESLE, name + ".wav"), os.path.join(HERE, name + ".wav"))
        print(name + ".wav (Hayvanları Besle'den kopya)")


if __name__ == "__main__":
    copy_voices()
    save("duduk.wav", whistle(), 0.08)
    save("kosu.wav", footstep())
    save("zipla.wav", jump())
    save("kum.wav", sand())
    save("alkis.wav", applause(), 0.08)
    save("madalya.wav", medal())
    save("rekor.wav", record())
    save("hop.wav", sack_hop())
    save("super.wav", super_hop())
    save("su.wav", splash(340, 0.3))
    save("kulac.wav", stroke())
    save("atis.wav", throw(), 0.07)
    save("sekme.wav", bounce())
    save("cember.wav", rim())
    save("file.wav", net())
    save("pedal.wav", pedal_click(), 0.06)
    save("zil.wav", bike_bell())
    save("kar.wav", snow(), 0.07)
    save("pop.wav", besle.pop())
    save("hayir.wav", besle.refuse())
    save("kikir.wav", besle.giggle())
    save("gun_sonu.wav", besle.level_end())
    save("final.wav", besle.finale())
    save("temiz.wav", banyo.clean())
    save("adim.wav", banyo.step_done())
    check_all(HERE)
