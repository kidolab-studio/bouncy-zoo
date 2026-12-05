# Hayvan Kuaförü sesleri: sadece Python standart kütüphanesiyle üretilir.
# Çalıştırma: python ses_uret.py   (bu klasöre .wav yazar, sonunda hepsini denetler)
# Ortak yardımcılar ortak/ses/sentez.py içinde; pop, hayır, kıkırdama Hayvanları Besle'nin; sünger (şampuan), duş,
# havlu döngüleri, temiz ve adim Hayvan Banyosu'nun; yapis, tamam ve kriko (pedal) Tamirhane'nin ses_uret.py'sinden
# (oradan içe aktarılır, o dosyalara dokunulmaz). Hepsi save_loudness() ile eşitlenir.
#
# - Döngüler (parmak hareket ettikçe açılır, durunca susar; sesler.gd döngü yapar): sunger (şampuan köpürtme), su
#   (duş), bez (havlu ve boya fırçası), tarak (taranırken yumuşak "hışır hışır"), fon (fön: boğuk hava uğultusu).
# - Kısa sesler: zil (kapı zili: müşteri girdi), pedal (koltuk pedalı: kısa mekanik tık), makas (kesim: iki hızlı
#   metal "çıt"), fis (maşa: tutam kıvrıldı, "fıs" ve küçük "boing"), cozuldu (düğüm çözüldü: yukarı kayan "fiyuv"), ayna (aynaya bakıldı: parlak arpej), yapis
#   (aksesuar başa kondu), tamam (hizmet bitti), hayir, temiz, adim, pop, kikir, gun_sonu (üç müşteri bitince),
#   final (son gün; ikisi Hayvanları Besle'nin), sayfa (albüm sayfası), cikartma (albüme çıkartma geldi), foto (aynadan
#   sonra müşterinin fotoğrafı çekildi: deklanşör; üçü Tamirhane'nin).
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
tamir = _load("tamir_ses", os.path.join(GAMES, "tamirhane", "sesler", "ses_uret.py"))

TARGET = 0.1
VOICES = ["kedi", "kopek", "inek", "tavsan", "maymun", "fare", "ayi", "sincap", "panda", "kus"]


def save(name: str, samples: list, target: float = TARGET) -> None:
    save_loudness(HERE, name, samples, target)


def comb_loop() -> list:
    # Tarak: yumuşak, ritmik "hışır hışır" (tarağın dişleri saçta)
    sec = 1.2
    out = bandpass(noise(sec, 201), 1800, 7000)
    out = [v * (0.35 + 0.65 * abs(math.sin(2 * math.pi * 3.0 * i / RATE)) ** 2) for i, v in enumerate(out)]
    return banyo.seamless(lowpass(out, 8000))


def dryer_loop() -> list:
    # Fön: yumuşak, boğuk hava uğultusu ve hafif motor vızıltısı (yüksek ve sert değil)
    sec = 1.5
    out = lowpass(bandpass(noise(sec, 204), 300, 4000), 3500)
    hum = [0.12 * math.sin(2 * math.pi * 180 * i / RATE) + 0.05 * math.sin(2 * math.pi * 360 * i / RATE) for i in range(len(out))]
    out = [v + h for v, h in zip(out, hum)]
    return banyo.seamless(out)


def curl_puff() -> list:
    # Maşa: kısa, yumuşak "fıs" ve tutam kıvrılınca küçük yay gibi "boing" çanı
    out = envelope(bandpass(noise(0.35, 205), 2500, 8000), 0.03, 8.0)
    mix(out, sweep(700, 1200, 0.18, 0.01, 10.0, 0.5), 0.12, 0.6)
    mix(out, bell(note("A6"), 0.3, 9.0), 0.22, 0.25)
    return out


def door_bell() -> list:
    # Kapı zili: iki tatlı nota "ding dong"
    out = bell(note("E6"), 0.6, 5.0)
    mix(out, bell(note("C6"), 0.8, 4.0), 0.22, 1.0)
    return out


def pedal() -> list:
    # Koltuk pedalı: kısa, tok mekanik tık ve hafif hava
    out = tamir.jack_click()
    mix(out, envelope(bandpass(noise(0.12, 202), 600, 3000), 0.005, 25.0), 0.02, 0.25)
    return out


def snip() -> list:
    # Makas: iki hızlı, parlak metal "çıt çıt"
    out = []
    for k in range(2):
        mix(out, envelope(bandpass(noise(0.02, 203 + k), 3000, 9000), 0.001, 200.0), k * 0.07, 1.0)
        mix(out, bell(note("A7"), 0.08, 40.0), k * 0.07, 0.15)
    return lowpass(out, 10000)


def untangle() -> list:
    # Düğüm çözüldü: yukarı kayan yumuşak "fiyuv" ve küçük çan
    out = sweep(500, 1400, 0.22, 0.01, 8.0, 0.6)
    mix(out, bell(note("E7"), 0.3, 10.0), 0.15, 0.25)
    return out


def mirror() -> list:
    # Aynaya bakıldı: parlak, yükselen arpej ve çan
    out = melody(["G5", "C6", "E6", "G6", "C7"], 0.07, 0.6)
    mix(out, bell(note("E7"), 0.6, 6.0), 0.35, 0.3)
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
    save("tarak.wav", comb_loop())
    save("fon.wav", dryer_loop())
    save("fis.wav", curl_puff())
    save("zil.wav", door_bell())
    save("pedal.wav", pedal())
    save("makas.wav", snip())
    save("cozuldu.wav", untangle())
    save("ayna.wav", mirror())
    save("yapis.wav", tamir.stick())
    save("tamam.wav", tamir.happy())
    save("hayir.wav", besle.refuse())
    save("temiz.wav", banyo.clean())
    save("adim.wav", banyo.step_done())
    save("pop.wav", besle.pop())
    save("kikir.wav", besle.giggle())
    save("gun_sonu.wav", besle.level_end())
    save("final.wav", besle.finale())
    save("sayfa.wav", tamir.page_turn())
    save("cikartma.wav", tamir.sticker())
    save("foto.wav", tamir.shutter())
    copy_voices()
    if not check_all(HERE):
        print("\nDenetim: SORUN VAR")
        sys.exit(1)
    print("\nDenetim: hepsi tamam")
