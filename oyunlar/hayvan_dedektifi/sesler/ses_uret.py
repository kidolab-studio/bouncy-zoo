# Hayvan Dedektifi sesleri: sadece Python standart kütüphanesiyle üretilir.
# Çalıştırma: py ses_uret.py   (bu klasöre .wav yazar, sonunda hepsini denetler)
# Ortak yardımcılar ortak/ses/sentez.py içinde; pop, kıkırdama, hayır, gün sonu ve final Hayvanları Besle'nin, temiz ve
# adim Hayvan Banyosu'nun ses_uret.py'sinden (oradan içe aktarılır, o dosyalara dokunulmaz). Hepsi save_loudness()
# ile eşitlenir.
#
# - kapi: büroya gelen hayvan kapıyı çalar (iki yumuşak tahta "tok tok").
# - bulundu: büyüteç ipucunu bulunca yükselen parlak çan ("tiriring").
# - hisirti: çalı aralanır / yaprak yığını dağılır (kısa yaprak hışırtısı).
# - flas: vakanın fotoğrafı çekilir (deklanşör "çık" + yumuşak "vuş").
# - pop, kikir, hayir, temiz, adim, gun_sonu, final: öteki oyunlardan.
# - Hayvan sesleri Hayvanları Besle'den KOPYADIR (bu betik kopyalar): kedi, kopek, inek (CC0 kayıtlar,
#   bkz. CREDITS.md) ve tavsan, maymun, fare, ayi, sincap, panda, kus (orada sentezlenmiş yer tutucular).

import importlib.util
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
GAMES = os.path.join(HERE, "..", "..")
BESLE = os.path.join(GAMES, "hayvan_besle", "sesler")
sys.path.insert(0, os.path.join(GAMES, "..", "ortak", "ses"))
from sentez import bandpass, bell, envelope, lowpass, mix, note, noise, check_all, save_loudness, sweep  # noqa: E402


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


def knock() -> list:
    # Kapı: iki tahta "tok"
    out = []
    for k in range(2):
        hit = sweep(260, 170, 0.09, 0.001, 40.0)
        mix(hit, envelope(bandpass(noise(0.06, 401 + k), 250, 1800), 0.001, 70.0), 0.0, 0.6)
        mix(out, hit, k * 0.2)
    return lowpass(out, 3000)


def found() -> list:
    # Bulundu: dört hızlı yükselen çan
    out = []
    for k, n in enumerate(["C6", "E6", "G6", "C7"]):
        mix(out, bell(note(n), 0.4, 8.0), k * 0.06, 0.8 - k * 0.1)
    return out


def rustle() -> list:
    # Yaprak hışırtısı: kesik kesik bant geçiren gürültü
    out = []
    for k in range(4):
        mix(out, envelope(bandpass(noise(0.12, 410 + k), 1500, 6500), 0.01, 22.0), k * 0.055, 0.8 - k * 0.12)
    return out


def flash() -> list:
    # Fotoğraf: deklanşör "çık" ve yumuşak "vuş"
    out = envelope(bandpass(noise(0.03, 420), 2000, 8000), 0.001, 120.0)
    mix(out, envelope(bandpass(noise(0.03, 421), 1500, 6000), 0.001, 120.0), 0.07, 0.7)
    mix(out, envelope(bandpass(noise(0.4, 422), 600, 3000), 0.08, 8.0), 0.05, 0.35)
    return out


def copy_voices() -> None:
    for name in VOICES:
        shutil.copyfile(os.path.join(BESLE, name + ".wav"), os.path.join(HERE, name + ".wav"))
        print(name + ".wav (Hayvanları Besle'den kopya)")


if __name__ == "__main__":
    copy_voices()
    save("kapi.wav", knock())
    save("bulundu.wav", found())
    save("hisirti.wav", rustle(), 0.08)
    save("flas.wav", flash(), 0.08)
    save("pop.wav", besle.pop())
    save("hayir.wav", besle.refuse())
    save("kikir.wav", besle.giggle())
    save("gun_sonu.wav", besle.level_end())
    save("final.wav", besle.finale())
    save("temiz.wav", banyo.clean())
    save("adim.wav", banyo.step_done())
    check_all(HERE)
