# Hayvan Postacısı SVG üreticisi (sadece Python standart kütüphanesi).
# Çalıştırma: py svg_uret.py   (bu klasöre ve alt klasörlerine yazar)
# Stil ve yardımcılar Hayvanları Besle'nin svg_uret.py'sinden (oradan içe aktarılır, o dosyaya dokunulmaz):
# koyu mor kalın hat, radyal gradyanlı parlak dolgular, beyaz parıltılar.
#
# - hayvanlar/<ad>_govde.svg, <ad>_kafa.svg: Hayvanları Besle'deki çizimler (256 tuval; göz ve ağız yok, onları
#   hayvan_yuzu.gd çizer). Yüz yerleri FACES (Besle) ile aynı.
# - yuz_<ad>.svg: hayvan anahtarlı zarfta alıcının gülen yüzü (256 tuval; Besle'nin kafa çizimi + kapalı yay gözler,
#   pembe yanaklar, gülen ağız; Hayvan İnşaatçıları'ndaki happy_face ile aynı).
# - esya_<ad>.svg: gişede paketlenen eşyalar; Hayvan İnşaatçıları'nın mobilyalarından (top, resim, saat, bitki,
#   abajur, sandalye, akvaryum) ve Hayvanları Besle'nin bal kavanozundan kopya (ITEMS; ayarlar.gd ITEMS ile aynı adlar).
# - yildiz.svg, isilti.svg, kalp.svg Hayvanları Besle'den kopya.
# Evler, zarflar, posta kutuları, araba, postane ve harita kodla çizilir (ev.gd, zarf.gd, posta_arabasi.gd, postane.gd,
# harita.gd).

import importlib.util
import os

HERE = os.path.dirname(os.path.abspath(__file__))
GAMES = os.path.join(HERE, "..", "..")

_spec = importlib.util.spec_from_file_location("besle_svg", os.path.join(GAMES, "hayvan_besle", "gorseller", "svg_uret.py"))
besle = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(besle)


def write(name: str, w: float, h: float, body: str, defs: str = "") -> None:
    besle.HERE = HERE
    besle.write(name, w, h, body, defs)


def copy(src: str, name: str) -> None:
    with open(os.path.join(GAMES, src), encoding="utf-8") as f:
        text = f.read()
    with open(os.path.join(HERE, name), "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print(name)


st = besle.st


def happy_face(name: str) -> str:
    # Mutlu yüz (256 tuval): kapalı yay gözler, pembe yanaklar, açık gülen ağız; FACES'ten
    f = besle.FACES[name]
    y, dx, rx, ry = f["eye"]
    face = ""
    for x in (128 - dx, 128 + dx):
        face += f'  <path d="M{x - rx} {y + 4} Q{x} {y - ry - 2} {x + rx} {y + 4}" fill="none" {st(6)}/>\n'
    cy, cdx = f["cheek"]
    face += "".join(f'  <ellipse cx="{x:g}" cy="{cy:g}" rx="17" ry="10" fill="url(#yanak)"/>\n' for x in (128 - cdx, 128 + cdx))
    my, mw = f["mouth"]
    k = mw / 13.0
    face += (f'  <path d="M{128 - 16 * k:.1f} {my} Q128 {my - 3} {128 + 16 * k:.1f} {my} Q{128 + 14 * k:.1f} {my + 22 * k:.1f} 128 {my + 22 * k:.1f} '
             f'Q{128 - 14 * k:.1f} {my + 22 * k:.1f} {128 - 16 * k:.1f} {my} Z" fill="#8A2A4A" {st(5)}/>\n')
    face += (f'  <path d="M{128 - 10 * k:.1f} {my + 14 * k:.1f} Q128 {my + 8 * k:.1f} {128 + 10 * k:.1f} {my + 14 * k:.1f} '
             f'Q128 {my + 21 * k:.1f} {128 - 10 * k:.1f} {my + 14 * k:.1f} Z" fill="#FF8FB0"/>\n')
    return face


def faces() -> None:
    for name, draw in besle.ANIMALS.items():
        bd, b, hd, h = draw()
        write(f"yuz_{name}.svg", 256, 256, h + happy_face(name), hd + besle.EYE_DEFS)


def animals() -> None:
    for name, draw in besle.ANIMALS.items():
        bd, b, hd, h = draw()
        write(f"hayvanlar/{name}_govde.svg", 256, 256, b, bd)
        write(f"hayvanlar/{name}_kafa.svg", 256, 256, h, hd)


ITEMS = {
    "top": "hayvan_insaatcilari/gorseller/mobilya_top.svg",
    "bal": "hayvan_besle/gorseller/yiyecekler/bal.svg",
    "resim": "hayvan_insaatcilari/gorseller/mobilya_resim.svg",
    "saat": "hayvan_insaatcilari/gorseller/mobilya_saat.svg",
    "bitki": "hayvan_insaatcilari/gorseller/mobilya_bitki.svg",
    "abajur": "hayvan_insaatcilari/gorseller/mobilya_abajur.svg",
    "sandalye": "hayvan_insaatcilari/gorseller/mobilya_sandalye.svg",
    "akvaryum": "hayvan_insaatcilari/gorseller/mobilya_akvaryum.svg",
}


if __name__ == "__main__":
    animals()
    faces()
    for name, src in ITEMS.items():
        copy(src, f"esya_{name}.svg")
    for name in ("yildiz.svg", "isilti.svg", "kalp.svg"):
        copy(os.path.join("hayvan_besle", "gorseller", name), name)
