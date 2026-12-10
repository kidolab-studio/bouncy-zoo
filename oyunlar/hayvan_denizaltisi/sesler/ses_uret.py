# Hayvan Denizaltısı sesleri: sadece Python standart kütüphanesiyle üretilir.
# Çalıştırma: python ses_uret.py   (bu klasöre .wav yazar, sonunda hepsini denetler)
# Ortak yardımcılar ortak/ses/sentez.py içinde; pop, hayır, kıkırdama Hayvanları Besle'nin; tamam ve boing
# Tamirhane'nin ses_uret.py'sinden (oradan içe aktarılır, o dosyalara dokunulmaz). Hepsi save_loudness() ile eşitlenir.
#
# - binis: kaptan denizaltıya biner: kısa "hop" ve kapak "tık".
# - blup: dalış: suya batan yumuşak "bluup" ve kabarcıklar.
# - kabarcik: küçük kabarcık patlaması (dokunuş, düğüm kesilince).
# - pervane: denizaltı giderken kısık, yumuşak uğultu (döngü; hızla açılıp kapanır).
# - cit: kıskaç / makas düğümü keser: iki kısa yumuşak tık.
# - kopus: ağ çözüldü: aşağı kayan yumuşak "fışş" ve küçük çan.
# - tut: kıskaç bir şeyi tuttu: yumuşak "tok".
# - yuzey: yüzeye çıkış: yükselen kabarcıklı "vuup".
# - vik: kaplumbağanın sevinci: tatlı, yükselen iki "vık".
# - cik: yunus yavrusunun sevinci: hızlı tıkırtı ve yükselip inen ıslık.
# - sepet: çöp sepete düştü: yumuşak hasır "tıkş" ve küçük çan.
# - isilti: fener bir ışıltıyı buldu: parlak, kısa çan.
# - fener: fener yandı / alet takıldı: yumuşak "tık".
# - bulu: ahtapotun sevinci: kabarcıklı, yuvarlak "bulu-bulu".
# - uuu: balina yavrusu: alçak, kayan, yumuşak "uuu-uu".
# - ork: fok yavrusu: iki kısa, tatlı "ö-ö".
# - tikir: yengeç: hızlı tıkır tıkır kıskaç.
# - sisir: kaldırma balonu şişer: kısa yükselen hava sesi (basılı tutarken tekrar çalar).
# - kum: kum savrulur: yumuşak "fşş".
# - gun_sonu (günün üç dalışı bitti), final (son gün bitti): Hayvanları Besle'nin.
# - foto (fotoğraf: deklanşör), cikartma (albüme yeni fotoğraf): Tamirhane'nin.
# - piti: denizatının sevinci: üç minik, yükselen "pit" ve kabarcık.
# - boing (kayaya değdi), tamam, pop, hayir, kikir.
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
tamir = _load("tamir_ses", os.path.join(GAMES, "tamirhane", "sesler", "ses_uret.py"))
banyo = _load("banyo_ses", os.path.join(GAMES, "hayvan_banyosu", "sesler", "ses_uret.py"))

TARGET = 0.1
VOICES = ["kedi", "kopek", "inek", "tavsan", "maymun", "fare", "ayi", "sincap", "panda", "kus"]


def save(name: str, samples: list, target: float = TARGET) -> None:
    save_loudness(HERE, name, samples, target)


def _bubble(freq: float, seconds: float = 0.08) -> list:
    # Tek kabarcık: hızla yükselen kısa sinüs (su altı "blop")
    return sweep(freq, freq * 2.2, seconds, 0.002, 30.0, 0.5)


def bubbles(count: int, start: float, spread: float, seed: int) -> list:
    out = []
    for k in range(count):
        f = 500 + ((k * 7919 + seed * 104729) % 900)
        mix(out, _bubble(f), start + k * spread * (0.6 + 0.4 * ((k * 31 + seed) % 7) / 7), 0.5)
    return out


def board() -> list:
    # Kaptan biner: "hop" ve kapak tıkı
    out = sweep(420, 860, 0.2, 0.005, 7.0, 0.6)
    mix(out, tamir.cap_click(), 0.22, 0.7)
    return out


def blup() -> list:
    # Dalış: yumuşak, aşağı inen "bluup" ve ardından kabarcıklar
    out = sweep(380, 140, 0.5, 0.01, 5.0, 0.8)
    out = lowpass(out, 2000)
    mix(out, bubbles(9, 0.15, 0.07, 1), 0.0, 0.8)
    return out


def bubble_pop() -> list:
    return bubbles(3, 0.0, 0.05, 2)


def propeller_loop() -> list:
    # Pervane: kısık, yumuşak uğultu (tok sinüs + çok hafif su gürültüsü); döngü
    s = 1.6
    out = []
    for i in range(int(RATE * s)):
        t = i / RATE
        w = 1.0 + 0.15 * math.sin(2 * math.pi * 5.0 * t)
        out.append((0.6 * math.sin(2 * math.pi * 90 * t) + 0.25 * math.sin(2 * math.pi * 180 * t)) * w * 0.5)
    mix(out, [v * 0.25 for v in lowpass(bandpass(noise(s, 61), 200, 1500), 1200)], 0.0, 1.0)
    return banyo.seamless(lowpass(out, 1500))


def snip() -> list:
    # Makas: iki kısa, yumuşak tık
    out = []
    for k in range(2):
        mix(out, envelope(bandpass(noise(0.04, 71 + k), 1500, 6000), 0.001, 90.0), k * 0.09, 0.8)
        mix(out, bell(note("A6"), 0.08, 40.0), k * 0.09, 0.2)
    return out


def net_free() -> list:
    # Ağ çözüldü: aşağı kayan "fışş" ve küçük çan
    out = [v * 0.5 for v in envelope(lowpass(bandpass(noise(0.5, 81), 400, 4000), 3000), 0.02, 6.0)]
    mix(out, melody(["G5", "C6", "E6"], 0.07, 0.35), 0.12, 0.5)
    return out


def grab() -> list:
    # Kıskaç tuttu: yumuşak "tok"
    return lowpass(sweep(300, 180, 0.12, 0.002, 25.0, 0.7), 1800)


def surface() -> list:
    # Yüzeye çıkış: yükselen "vuup" ve kabarcıklar
    out = lowpass(sweep(160, 520, 0.6, 0.02, 3.0, 0.6), 2200)
    mix(out, bubbles(10, 0.05, 0.06, 3), 0.0, 0.8)
    return out


def turtle_voice() -> list:
    # Kaplumbağa sevinir: tatlı, yükselen iki "vık"
    out = []
    for k, f in enumerate((700, 900)):
        mix(out, sweep(f, f * 1.6, 0.14, 0.005, 9.0, 0.6), k * 0.16, 0.8)
    return lowpass(out, 4000)


def dolphin_voice() -> list:
    # Yunus yavrusu: kısa tıkırtılar, sonra yükselip inen tatlı ıslık
    out = []
    for k in range(4):
        mix(out, envelope(bandpass(noise(0.02, 91 + k), 2500, 7000), 0.001, 160.0), k * 0.045, 0.5)
    mix(out, sweep(1400, 2300, 0.16, 0.01, 4.0, 0.8), 0.2, 0.6)
    mix(out, sweep(2300, 1700, 0.14, 0.005, 9.0, 1.0), 0.36, 0.5)
    return lowpass(out, 5000)


def basket() -> list:
    # Çöp sepete düştü: yumuşak hasır "tıkş" ve küçük çan
    out = [v * 0.6 for v in envelope(lowpass(bandpass(noise(0.12, 95), 600, 3500), 2500), 0.002, 30.0)]
    mix(out, bell(note("E6"), 0.25, 14.0), 0.03, 0.3)
    return out


def glow_found() -> list:
    # Işıltı bulundu: parlak, kısa iki çan
    out = bell(note("E6"), 0.35, 9.0)
    mix(out, bell(note("B6"), 0.3, 11.0), 0.06, 0.6)
    return out


def lantern_click() -> list:
    # Fener / alet: yumuşak "tık"
    out = envelope(bandpass(noise(0.03, 97), 1200, 5000), 0.001, 120.0)
    mix(out, sweep(900, 600, 0.06, 0.002, 40.0), 0.0, 0.5)
    return out


def octopus_voice() -> list:
    # Ahtapot: iki yuvarlak, kabarcıklı "bulu"
    out = []
    for k, f in enumerate((420, 560)):
        mix(out, sweep(f, f * 1.25, 0.12, 0.01, 10.0, 0.5), k * 0.14, 0.8)
        mix(out, _bubble(f * 2.2, 0.06), k * 0.14 + 0.03, 0.4)
    return lowpass(out, 3000)


def whale_voice() -> list:
    # Balina yavrusu: alçak, kayan "uuu-uu"
    out = sweep(220, 330, 0.45, 0.06, 2.5, 0.7)
    mix(out, sweep(330, 260, 0.3, 0.03, 4.0), 0.42, 0.8)
    return lowpass(out, 1600)


def seal_voice() -> list:
    # Fok yavrusu: iki kısa, tatlı "ö-ö"
    out = []
    for k, f in enumerate((520, 600)):
        tone = sweep(f, f * 0.85, 0.13, 0.01, 8.0, 0.8)
        mix(out, lowpass(tone, 2200), k * 0.17, 0.8)
        mix(out, envelope(bandpass(noise(0.1, 101 + k), 300, 1500), 0.01, 18.0), k * 0.17, 0.2)
    return out


def crab_voice() -> list:
    # Yengeç: hızlı tıkır tıkır
    out = []
    for k in range(5):
        mix(out, envelope(bandpass(noise(0.03, 111 + k), 1800, 5000), 0.004, 120.0), k * 0.06, 0.7)
        mix(out, envelope(bell(note("C6") if k % 2 else note("G5"), 0.06, 40.0), 0.004, 40.0), k * 0.06, 0.25)
    return lowpass(out, 4500)


def inflate() -> list:
    # Balon şişer: kısa yükselen hava sesi
    out = [v * 0.6 for v in envelope(bandpass(noise(0.22, 121), 600, 2400), 0.03, 7.0)]
    mix(out, sweep(300, 520, 0.2, 0.02, 6.0), 0.0, 0.35)
    return lowpass(out, 3000)


def sand() -> list:
    # Kum savrulur: yumuşak "fşş"
    return [v * 0.7 for v in envelope(lowpass(bandpass(noise(0.35, 131), 300, 3000), 2000), 0.01, 8.0)]


def seahorse_voice() -> list:
    # Denizatı: üç minik yükselen "pit", sonda küçük kabarcık
    out = []
    for k, f in enumerate((1100, 1300, 1600)):
        mix(out, sweep(f, f * 1.35, 0.07, 0.004, 22.0, 0.5), k * 0.09, 0.7)
    mix(out, _bubble(900, 0.08), 0.3, 0.5)
    return lowpass(out, 4500)


def copy_voices() -> None:
    for name in VOICES:
        shutil.copyfile(os.path.join(BESLE, name + ".wav"), os.path.join(HERE, name + ".wav"))
        print(name + ".wav (Hayvanları Besle'den kopya)")


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    save("binis.wav", board())
    save("blup.wav", blup())
    save("kabarcik.wav", bubble_pop())
    save("pervane.wav", propeller_loop(), 0.06)
    save("cit.wav", snip())
    save("kopus.wav", net_free())
    save("tut.wav", grab())
    save("yuzey.wav", surface())
    save("vik.wav", turtle_voice())
    save("cik.wav", dolphin_voice())
    save("sepet.wav", basket())
    save("isilti.wav", glow_found())
    save("fener.wav", lantern_click())
    save("bulu.wav", octopus_voice())
    save("uuu.wav", whale_voice())
    save("ork.wav", seal_voice())
    save("tikir.wav", crab_voice())
    save("sisir.wav", inflate())
    save("kum.wav", sand())
    save("piti.wav", seahorse_voice())
    save("gun_sonu.wav", besle.level_end())
    save("final.wav", besle.finale())
    save("foto.wav", tamir.shutter())
    save("cikartma.wav", tamir.sticker())
    save("boing.wav", tamir.boing())
    save("tamam.wav", tamir.happy())
    save("pop.wav", besle.pop())
    save("hayir.wav", besle.refuse())
    save("kikir.wav", besle.giggle())
    copy_voices()
    if not check_all(HERE):
        print("\nDenetim: SORUN VAR")
        sys.exit(1)
    print("\nDenetim: hepsi tamam")
