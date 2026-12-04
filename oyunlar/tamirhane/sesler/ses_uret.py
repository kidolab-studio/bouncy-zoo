# Tamirhane sesleri: sadece Python standart kütüphanesiyle üretilir.
# Çalıştırma: python ses_uret.py   (bu klasöre .wav yazar, sonunda hepsini denetler)
# Ortak yardımcılar ortak/ses/sentez.py içinde; pop, hayır, kıkırdama, gün sonu ve final Hayvanları Besle'nin,
# sünger / duş / havlu döngüleri, temiz, adim ve seamless Hayvan Banyosu'nun ses_uret.py'sinden (oradan içe aktarılır,
# o dosyalara dokunulmaz). Hepsi save_loudness() ile eşitlenir.
#
# - Döngüler (parmak hareket ettikçe açılır, durunca susar; sesler.gd döngü yapar): sunger (köpürtme), su (hortum),
#   bez (kurulama, far silme ve cila), sprey (boya), zimpara.
# - Seçimli arızalar: plop (vantuz), tik (çekiç), otur (far / lastik yerine oturdu), cam (kırık cam çıktı).
# - Patlak lastik: bijon (anahtar takıldı / bijon fırladı / sıkıştı: metal "tın"), circir (anahtar dönerken), kriko
#   (kriko kolunun bir vuruşu), boing (eski lastik çıktı).
# - Boş depo, dumanlı motor, kopuk egzoz: dolum (döngü: yakıt / yağ dökülürken "gluk gluk"), kapak (depo kapağı
#   açıldı / kapandı: kısa tık), kaput (kaput açıldı / kapandı: yumuşak "vuuş" ve tok oturma), klonk (eski egzoz
#   çıktı: tok metal).
# - Kısa sesler: garaj (kapıdan araç girerken kepenk ve kısa korna), motor (araç çalışıp giderken "brrm"), pompa
#   (bir pompa vuruşu: "pış"), sisti (lastik doldu: kısa tıslama ve çan), korna (test sürüşü: iki neşeli "dıt dıt"),
#   yapis (çıkartma yapıştı), tamam (araç tamir oldu, müşteri sevindi), hayir (yanlış seçim), temiz (adım bitince
#   ışıltı), adim, pop, kikir, gun_sonu (üç müşteri bitince), final (son gün), sayfa (albüm sayfası), cikartma
#   (albüme çıkartma geldi), foto (test sürüşünde aracın fotoğrafı çekildi: deklanşör).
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


def tone(freq: float, seconds: float, harmonics: tuple = (1.0, 0.5, 0.25), attack: float = 0.01, release: float = 0.05) -> list:
    # Kare dalgaya yakın yumuşak ton (korna, motor): birkaç tek harmonik, yumuşak atak ve bitiş
    out = []
    n = int(RATE * seconds)
    for i in range(n):
        t = i / RATE
        env = min(1.0, t / attack) * min(1.0, (seconds - t) / release)
        v = sum(a * math.sin(2 * math.pi * freq * (2 * k + 1) * t) / (2 * k + 1) for k, a in enumerate(harmonics))
        out.append(v * env)
    return out


# --- Kısa sesler ---

def horn() -> list:
    # Test sürüşü: iki neşeli "dıt dıt" (iki notalı çizgi film kornası)
    out = []
    for k, start in enumerate((0.0, 0.2)):
        beep = tone(note("A4"), 0.15, (1.0, 0.45, 0.2))
        mix(beep, tone(note("C#5"), 0.15, (1.0, 0.45, 0.2)), 0.0, 0.8)
        mix(out, beep, start, 0.9 if k == 0 else 1.0)
    return lowpass(out, 3500)


def garage() -> list:
    # Araç geldi: kepencin kısa tıkırtısı ve uzaktan kısa korna
    out = [v * 0.5 for v in envelope(bandpass(noise(0.5, 91), 300, 2500), 0.02, 6.0)]
    for k in range(6):
        mix(out, envelope(bandpass(noise(0.03, 92 + k), 800, 3000), 0.002, 80.0), 0.05 + k * 0.06, 0.6)
    beep = tone(note("E5"), 0.12, (1.0, 0.4))
    mix(beep, tone(note("G#5"), 0.12, (1.0, 0.4)), 0.0, 0.7)
    mix(out, beep, 0.45, 0.5)
    return lowpass(out, 4000)


def engine() -> list:
    # Araç çalışıp gider: yükselen yumuşak "brrrm" (titreşimli alçak ton + hafif hışırtı)
    seconds = 1.3
    out = []
    phase = 0.0
    for i in range(int(RATE * seconds)):
        t = i / RATE
        f = 70 + 60 * min(1.0, t / 0.9)
        phase += 2 * math.pi * f / RATE
        wobble = 0.6 + 0.4 * math.sin(2 * math.pi * 22 * t)
        env = min(1.0, t / 0.08) * min(1.0, (seconds - t) / 0.35)
        out.append((math.sin(phase) + 0.5 * math.sin(2 * phase) + 0.3 * math.sin(3 * phase)) * wobble * env)
    mix(out, [v * 0.2 for v in envelope(bandpass(noise(seconds, 93), 200, 1200), 0.05, 1.5)], 0.0)
    return lowpass(out, 1800)


def pump_stroke() -> list:
    # Bir pompa vuruşu: kısa hava "pış"
    out = envelope(bandpass(noise(0.22, 94), 1500, 7000), 0.015, 14.0)
    mix(out, sweep(500, 300, 0.06, 0.002, 40.0, 0.7), 0.0, 0.25)
    return lowpass(out, 8000)


def full_tire() -> list:
    # Lastik doldu: kısa tıslama, "pop" ve parlak çan
    out = [v * 0.5 for v in envelope(bandpass(noise(0.25, 95), 2000, 8000), 0.005, 18.0)]
    mix(out, besle.pop(), 0.1, 0.7)
    mix(out, bell(note("E6"), 0.5, 6.0), 0.15, 0.5)
    return out


def stick() -> list:
    # Çıkartma yapıştı: yumuşak "çıt" ve parıltı
    out = sweep(1200, 700, 0.05, 0.001, 50.0, 0.6)
    mix(out, envelope(bandpass(noise(0.06, 96), 2000, 6000), 0.002, 60.0), 0.0, 0.4)
    mix(out, bell(note("G6"), 0.25, 12.0), 0.03, 0.25)
    return out


def happy() -> list:
    # Araç tamir oldu: zıplayan dört nota ve çan
    out = melody(["C5", "E5", "G5", "C6"], 0.09, 0.5)
    mix(out, bell(note("G7"), 0.5, 7.0), 0.28, 0.25)
    return out


# --- Seçimli arızaların sesleri (2b) ---

def spray_loop() -> list:
    # Boya spreyi: ince, düzgün "fısss" (tiz hışırtı, hafif dalgalı)
    sec = 1.2
    out = bandpass(noise(sec, 97), 3000, 9000)
    out = [v * (0.8 + 0.2 * math.sin(2 * math.pi * 5.0 * i / RATE)) for i, v in enumerate(out)]
    return banyo.seamless(lowpass(out, 10000))


def sand_loop() -> list:
    # Zımpara: pürüzlü, ileri geri "hırş hırş"
    sec = 1.2
    out = bandpass(noise(sec, 98), 900, 5000)
    out = [v * (0.45 + 0.55 * abs(math.sin(2 * math.pi * 2.5 * i / RATE))) for i, v in enumerate(out)]
    return banyo.seamless(lowpass(out, 6000))


def plop() -> list:
    # Vantuz yapıştı / göçük çıktı: yumuşak, yukarı kayan "plop"
    out = sweep(220, 520, 0.12, 0.002, 26.0, 0.8)
    mix(out, envelope(bandpass(noise(0.05, 99), 300, 1500), 0.001, 70.0), 0.0, 0.3)
    return lowpass(out, 3000)


def tap() -> list:
    # Lastik çekiç: tok, yumuşak "tok" (alçak ton ve kısa vuruş)
    out = sweep(260, 140, 0.12, 0.001, 35.0, 0.9)
    mix(out, envelope(bandpass(noise(0.04, 100), 200, 1800), 0.001, 90.0), 0.0, 0.5)
    mix(out, bell(note("C6"), 0.15, 25.0), 0.0, 0.08)
    return lowpass(out, 2500)


def snap() -> list:
    # Parça yerine oturdu: iki kısa "tık" ve parlak çan
    out = envelope(bandpass(noise(0.03, 101), 1500, 6000), 0.001, 120.0)
    mix(out, envelope(bandpass(noise(0.03, 102), 1200, 5000), 0.001, 120.0), 0.07, 0.8)
    mix(out, bell(note("A6"), 0.4, 8.0), 0.08, 0.35)
    return out


def glass() -> list:
    # Kırık cam çıktı: yumuşak, minik çın çın (çocuğu korkutmayan, tiz çanlar)
    out = []
    for k, n in enumerate(("E7", "B6", "G7", "D7")):
        mix(out, bell(note(n), 0.25, 14.0), 0.03 + k * 0.05, 0.3)
    mix(out, envelope(bandpass(noise(0.12, 103), 3000, 9000), 0.002, 30.0), 0.0, 0.2)
    return out


def nut() -> list:
    # Bijon: kısa tık ve küçük metal çan
    out = envelope(bandpass(noise(0.025, 104), 2000, 7000), 0.001, 140.0)
    mix(out, bell(note("E6"), 0.25, 18.0), 0.0, 0.35)
    mix(out, bell(note("B6"), 0.2, 22.0), 0.01, 0.2)
    return out


def ratchet() -> list:
    # Cırcır: art arda üç hızlı, kuru tık
    out = []
    for k in range(3):
        mix(out, envelope(bandpass(noise(0.025, 105 + k), 1500, 5000), 0.002, 180.0), k * 0.035, 1.0 - k * 0.15)
    return lowpass(out, 5000)


def jack_click() -> list:
    # Kriko: tok, mekanik "klak" (alçak kayan ton ve vuruş)
    out = sweep(190, 120, 0.1, 0.001, 30.0, 0.8)
    mix(out, envelope(bandpass(noise(0.05, 108), 400, 3000), 0.001, 80.0), 0.0, 0.6)
    mix(out, envelope(bandpass(noise(0.03, 109), 1500, 5000), 0.001, 150.0), 0.05, 0.4)
    return lowpass(out, 4000)


def boing() -> list:
    # Eski lastik çıktı: titreyen, yukarı kayan yay sesi
    sec = 0.55
    out = []
    phase = 0.0
    for i in range(int(RATE * sec)):
        t = i / RATE
        f = 170 + 260 * min(1.0, t / 0.18) + 60 * math.sin(2 * math.pi * 9 * t) * math.exp(-3 * t)
        phase += 2 * math.pi * f / RATE
        env = min(1.0, t / 0.005) * math.exp(-5.0 * t)
        out.append((math.sin(phase) + 0.3 * math.sin(2 * phase)) * env)
    return lowpass(out, 3000)


def fill_loop() -> list:
    # Dolum: art arda yumuşak, perdesi kayan "gluk"lar (sıvı dökülüyor); döngü
    out = []
    for k in range(6):
        f0 = 300 + 60 * (k % 3)
        mix(out, sweep(f0, f0 * 1.8, 0.09, 0.004, 22.0, 0.7), k * 0.17, 0.8 - 0.1 * (k % 2))
    out = lowpass(out, 2500)
    return banyo.seamless(out + [0.0] * max(0, int(RATE * 1.02) - len(out)))


def cap_click() -> list:
    # Depo kapağı: kısa, yumuşak plastik tık
    out = envelope(bandpass(noise(0.03, 110), 1200, 5000), 0.0015, 120.0)
    mix(out, sweep(700, 500, 0.05, 0.002, 60.0, 0.4), 0.0, 1.0)
    return lowpass(out, 6000)


def hood() -> list:
    # Kaput: kısa yumuşak hava sesi ve sonunda tok oturma
    out = envelope(bandpass(noise(0.25, 111), 300, 1500), 0.08, 9.0)
    mix(out, sweep(160, 110, 0.12, 0.002, 30.0, 0.8), 0.2, 1.0)
    mix(out, envelope(bandpass(noise(0.05, 112), 300, 2000), 0.001, 70.0), 0.2, 0.5)
    return lowpass(out, 3500)


def clunk() -> list:
    # Eski egzoz çıktı: tok metal "klonk" (alçak çan ve vuruş)
    out = sweep(240, 170, 0.15, 0.001, 18.0, 0.7)
    mix(out, bell(note("D5"), 0.35, 10.0), 0.0, 0.25)
    mix(out, envelope(bandpass(noise(0.04, 113), 500, 3000), 0.001, 90.0), 0.0, 0.5)
    return lowpass(out, 3500)


def page_turn() -> list:
    # Albüm sayfası çevrildi: kısa kağıt hışırtısı (Hayvan Doktoru'ndaki gibi)
    out = envelope(bandpass(noise(0.25, 114), 1200, 6000), 0.03, 12.0)
    out = [v * (1.0 - i / len(out)) for i, v in enumerate(out)]
    return lowpass(out, 7000)


def sticker() -> list:
    # Çıkartma kazanıldı: yukarı süzülen "fıııt" ve iki parlak çan (Hayvan Doktoru'ndaki gibi)
    out = sweep(600, 1800, 0.18, 0.004, 10.0, 0.6)
    mix(out, bell(note("G6"), 0.4, 8.0), 0.12, 0.4)
    mix(out, bell(note("C7"), 0.4, 8.0), 0.2, 0.35)
    return out


def shutter() -> list:
    # Fotoğraf çekildi: iki kısa "çık" (deklanşör açılıp kapanır) ve arkasından küçük bir çan
    out = [0.0] * int(RATE * 0.45)
    click = envelope(bandpass(noise(0.03, 115), 1800, 7000), 0.001, 90.0)
    mix(out, click, 0.0, 1.0)
    mix(out, envelope(bandpass(noise(0.03, 116), 1200, 5000), 0.001, 90.0), 0.07, 0.8)
    mix(out, bell(note("E6"), 0.3, 10.0), 0.12, 0.25)
    return out


def copy_voices() -> None:
    for name in VOICES:
        shutil.copyfile(os.path.join(BESLE, name + ".wav"), os.path.join(HERE, name + ".wav"))
        print(name + ".wav (Hayvanları Besle'den kopya)")


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    save("sunger.wav", banyo.sponge_loop())
    save("su.wav", banyo.shower_loop())
    save("bez.wav", banyo.towel_loop())
    save("garaj.wav", garage())
    save("motor.wav", engine())
    save("pompa.wav", pump_stroke())
    save("sisti.wav", full_tire())
    save("korna.wav", horn())
    save("yapis.wav", stick())
    save("tamam.wav", happy())
    save("hayir.wav", besle.refuse())
    save("temiz.wav", banyo.clean())
    save("adim.wav", banyo.step_done())
    save("pop.wav", besle.pop())
    save("kikir.wav", besle.giggle())
    save("sprey.wav", spray_loop())
    save("zimpara.wav", sand_loop())
    save("plop.wav", plop())
    save("tik.wav", tap())
    save("otur.wav", snap())
    save("cam.wav", glass())
    save("bijon.wav", nut())
    save("circir.wav", ratchet())
    save("kriko.wav", jack_click())
    save("boing.wav", boing())
    save("dolum.wav", fill_loop())
    save("kapak.wav", cap_click())
    save("kaput.wav", hood())
    save("klonk.wav", clunk())
    save("gun_sonu.wav", besle.level_end())
    save("final.wav", besle.finale())
    save("sayfa.wav", page_turn())
    save("cikartma.wav", sticker())
    save("foto.wav", shutter())
    copy_voices()
    if not check_all(HERE):
        print("\nDenetim: SORUN VAR")
        sys.exit(1)
    print("\nDenetim: hepsi tamam")
