# Hayvan İtfaiyesi sesleri: sadece Python standart kütüphanesiyle üretilir.
# Çalıştırma: python ses_uret.py   (bu klasöre .wav yazar, sonunda hepsini denetler)
# Ortak yardımcılar ortak/ses/sentez.py içinde; pop, hayır, kıkırdama Hayvanları Besle'nin; tamam, yapis, motor ve
# klak (kriko tıkırtısı) Tamirhane'nin ses_uret.py'sinden (oradan içe aktarılır, o dosyalara dokunulmaz). Hepsi
# save_loudness() ile eşitlenir.
#
# - alarm: istasyonda çağrı geldi: iki kez çalan yumuşak çan (korkutucu değil, tatlı).
# - siren: yola çıkış: kısa, kısık iki tonlu "ii-uu ii-uu" (yüksek ve uzun değil; çocuk kulağı).
# - kayma: itfaiyeci direkten kayar: aşağı kayan "vıjjj".
# - giyin: takım giyildi: yumuşak "fışt" ve küçük çan.
# - klak: merdivenin bir bölümü açıldı / kapandı.
# - motor (araç gider), kapi (istasyon kapısı), tamam, yapis, pop, hayir, kikir, kurtar (kurtarılan hayvan sepete
#   atladı: neşeli yükselen "hop").
# - gun_sonu (günün üç çağrısı bitti), final (son gün bitti): Hayvanları Besle'nin.
# - sayfa (albüm sayfası), cikartma (albüme rozet geldi), foto (kutlamada fotoğraf: deklanşör): Tamirhane'nin.
# - Su: baglan (hortum musluğa takıldı: Tamirhane kapak tıkı), pompa (pompa vuruşu) ve dolu (depo doldu: Tamirhane),
#   su (hortumdan akan su, döngü: Hayvan Banyosu'nun duş döngüsü), pif (alev söndü: yumuşak "pıf" ve küçük çan),
#   fan (fan dumanı dağıtır: yumuşak "vuuş").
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


def alarm() -> list:
    # Çağrı geldi: iki kez "ding-ding" (yumuşak, tatlı çan)
    out = []
    for k in range(4):
        mix(out, bell(note("E6" if k % 2 == 0 else "C6"), 0.5, 7.0), k * 0.16, 0.8)
    return lowpass(out, 6000)


def siren() -> list:
    # Yola çıkış: iki kez yumuşak "ii-uu" (iki nota arasında kayan, kısık sinüs; vibrato yok, sert değil)
    seconds = 1.6
    out = []
    phase = 0.0
    for i in range(int(RATE * seconds)):
        t = i / RATE
        cycle = (t % 0.8) / 0.8
        f = note("A5") if cycle < 0.5 else note("E5")
        edge = min(1.0, abs(cycle - 0.5) * 20, cycle * 20, (1 - cycle) * 20)
        phase += 2 * math.pi * f / RATE
        env = min(1.0, t / 0.05) * min(1.0, (seconds - t) / 0.2) * (0.6 + 0.4 * edge)
        out.append((math.sin(phase) + 0.2 * math.sin(2 * phase)) * env)
    return lowpass(out, 3000)


def slide() -> list:
    # Direkten kayma: aşağı kayan yumuşak ıslık
    return sweep(1400, 500, 0.6, 0.02, 2.5, 0.8)


def dress() -> list:
    # Takım giyildi: kısa kumaş "fışt" ve küçük çan
    out = [v * 0.6 for v in envelope(bandpass(noise(0.25, 301), 1500, 6000), 0.01, 12.0)]
    mix(out, bell(note("G6"), 0.35, 8.0), 0.12, 0.5)
    return out


def rescue() -> list:
    # Kurtarılan hayvan sepete atladı: neşeli yükselen "hop"
    out = sweep(400, 900, 0.22, 0.005, 6.0, 0.6)
    mix(out, melody(["C6", "E6", "G6"], 0.06, 0.3), 0.12, 0.5)
    return out


def door() -> list:
    # İstasyon kapısı açılır: kısa tıkırtılı kayma (Tamirhane garaj sesinin kornasız hali)
    out = [v * 0.5 for v in envelope(bandpass(noise(0.5, 302), 300, 2500), 0.02, 6.0)]
    for k in range(6):
        mix(out, envelope(bandpass(noise(0.03, 303 + k), 800, 3000), 0.002, 80.0), 0.05 + k * 0.06, 0.6)
    return lowpass(out, 4000)


def puff_out() -> list:
    # Alev söndü: yumuşak, aşağı inen "pıf" (hava) ve küçük tatlı çan
    out = [v * 0.7 for v in envelope(lowpass(bandpass(noise(0.35, 311), 300, 3000), 2500), 0.01, 9.0)]
    mix(out, sweep(700, 300, 0.18, 0.004, 10.0, 0.4), 0.0, 0.3)
    mix(out, bell(note("E6"), 0.4, 7.0), 0.08, 0.25)
    return out


def fan_whoosh() -> list:
    # Fan: yükselip alçalan yumuşak hava "vuuuş"
    sec = 1.0
    out = lowpass(bandpass(noise(sec, 321), 250, 3000), 2200)
    n = len(out)
    return [v * math.sin(math.pi * i / n) ** 1.5 for i, v in enumerate(out)]


def copy_voices() -> None:
    for name in VOICES:
        shutil.copyfile(os.path.join(BESLE, name + ".wav"), os.path.join(HERE, name + ".wav"))
        print(name + ".wav (Hayvanları Besle'den kopya)")


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    save("alarm.wav", alarm())
    save("siren.wav", siren(), 0.08)
    save("kayma.wav", slide())
    save("giyin.wav", dress())
    save("klak.wav", tamir.jack_click())
    save("motor.wav", tamir.engine())
    save("kapi.wav", door())
    save("kurtar.wav", rescue())
    save("tamam.wav", tamir.happy())
    save("yapis.wav", tamir.stick())
    save("pop.wav", besle.pop())
    save("hayir.wav", besle.refuse())
    save("kikir.wav", besle.giggle())
    save("baglan.wav", tamir.cap_click())
    save("pompa.wav", tamir.pump_stroke())
    save("dolu.wav", tamir.full_tire())
    save("su.wav", banyo.shower_loop())
    save("pif.wav", puff_out())
    save("fan.wav", fan_whoosh())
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
