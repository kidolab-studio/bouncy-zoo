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
# - kart_postaci.svg: final ekranı karakteri ve menü kapağının ortası (postacı pelikan: beyaz gövde, turuncu gaga ve
#   kesesi, nane yeşili şapka ve omzunda mektup çantası; gerçek bir posta şirketinin rengi ya da amblemi değil).
# - Menü kapağının parçaları (yalnızca ana_menu/svg_uret.py kullanır): kart_<hayvan>.svg (kedi, tavsan, kopek, panda:
#   Besle çizimi + mutlu yüz, göğsünde pembe zarf tutar), kart_zarf.svg, kart_koli.svg, kart_posta_kutusu.svg.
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


def pelican() -> None:
    # Postacı pelikan (256 tuval): gövde, kanat, ayaklar, kafa, uzun gaga ve kesesi, mutlu yüz, şapka, mektup çantası
    defs = (besle.ten("tuy", "#F4F1FA") + besle.ten("gaga", "#FFB347") + besle.ten("kese", "#FFD27A")
            + besle.ten("sapka", "#3CC8B0") + besle.ten("canta", "#B07A4A") + besle.EYE_DEFS)
    b = ""
    for x in (104, 148):
        b += f'  <ellipse cx="{x}" cy="240" rx="22" ry="9" fill="#FF9A3D" {st(5)}/>\n'
        b += f'  <rect x="{x - 4}" y="214" width="8" height="24" rx="3" fill="#FF9A3D" {st(4)}/>\n'
    b += f'  <ellipse cx="124" cy="172" rx="66" ry="56" fill="url(#tuy)" {st()}/>\n'
    b += f'  <path d="M78 150 Q60 196 104 214 Q90 182 112 156 Z" fill="#DCD6EC" {st(5)}/>\n'
    b += besle.shine(96, 140, 16, 7)
    # Çanta askısı ve çanta (zarf ucu görünür)
    b += f'  <path d="M150 122 L92 196" stroke="#85552C" stroke-width="9" stroke-linecap="round" fill="none"/>\n'
    b += f'  <rect x="58" y="176" width="64" height="46" rx="10" fill="url(#canta)" {st(5)}/>\n'
    b += f'  <rect x="68" y="166" width="44" height="22" rx="3" fill="#FFFFFF" {st(4)}/>\n'
    b += f'  <path d="M68 166 L90 180 L112 166" fill="none" {st(3)}/>\n'
    b += f'  <path d="M58 194 Q90 206 122 194" fill="none" {st(4)}/>\n'
    b += f'  <circle cx="90" cy="204" r="5" fill="#FFD23F" {st(3)}/>\n'
    # Boyun ve kafa
    b += f'  <path d="M132 130 Q128 104 146 86 L170 100 Q158 116 160 136 Z" fill="url(#tuy)" {st(6)}/>\n'
    b += f'  <circle cx="156" cy="80" r="36" fill="url(#tuy)" {st()}/>\n'
    # Gaga ve kese
    b += f'  <path d="M178 88 Q214 96 246 110 Q214 132 184 116 Q176 104 178 88 Z" fill="url(#kese)" {st(6)}/>\n'
    b += f'  <path d="M178 84 Q214 90 248 108 Q212 106 180 100 Z" fill="url(#gaga)" {st(6)}/>\n'
    # Mutlu göz, yanak
    b += f'  <ellipse cx="158" cy="78" rx="10" ry="12" fill="url(#goz)" {st(3)}/>\n'
    b += '  <circle cx="155" cy="73" r="4" fill="#FFFFFF"/>\n  <circle cx="161" cy="83" r="2" fill="#FFFFFF" opacity="0.8"/>\n'
    b += '  <ellipse cx="170" cy="96" rx="12" ry="7" fill="url(#yanak)"/>\n'
    # Şapka: kubbe, siper, önünde kalpli zarf rozeti
    b += f'  <path d="M122 56 Q124 22 160 22 Q192 24 190 56 Z" fill="url(#sapka)" {st(6)}/>\n'
    b += f'  <path d="M118 56 L196 56 Q206 60 210 66 L120 66 Z" fill="#229A92" {st(5)}/>\n'
    b += f'  <rect x="146" y="32" width="26" height="18" rx="3" fill="#FFFFFF" {st(3)}/>\n'
    b += '  <path d="M159 46 C152 41 152 36 156 36 C158 36 159 38 159 39 C159 38 160 36 162 36 C166 36 166 41 159 46 Z" fill="#FF6F9A"/>\n'
    b += besle.shine(140, 34, 9, 4)
    write("kart_postaci.svg", 256, 256, b, defs)


def card_animal(name: str) -> None:
    # Menü kapağındaki mutlu hayvan (256 tuval): Besle çizimi + mutlu yüz + göğsünde tuttuğu pembe zarf
    bd, b, hd, h = besle.ANIMALS[name]()
    head_defs = "".join(line + "\n" for line in hd.splitlines() if line and line not in bd)
    env = f'  <rect x="96" y="176" width="64" height="44" rx="6" fill="#FFD6E8" {st(5)}/>\n'
    env += f'  <path d="M98 178 L128 200 L158 178" fill="none" {st(4)}/>\n'
    env += '  <path d="M128 214 C120 208 120 202 124 202 C126 202 128 204 128 205 C128 204 130 202 132 202 C136 202 136 208 128 214 Z" fill="#FF5C8A"/>\n'
    write(f"kart_{name}.svg", 256, 256, b + h + happy_face(name) + env, bd + head_defs + besle.EYE_DEFS)


def card_envelope() -> None:
    body = f'  <rect x="6" y="6" width="108" height="72" rx="8" fill="#FFFFFF" {st(6)}/>\n'
    body += f'  <path d="M8 10 L60 50 L112 10" fill="none" {st(5)}/>\n'
    body += f'  <rect x="84" y="14" width="22" height="22" fill="#FF8FC0" {st(3)}/>\n'
    write("kart_zarf.svg", 120, 84, body)


def card_parcel() -> None:
    body = f'  <rect x="8" y="22" width="104" height="78" rx="6" fill="#F2CF98" {st(6)}/>\n'
    body += f'  <rect x="11" y="25" width="98" height="16" fill="#E0AA66"/>\n'
    body += f'  <rect x="50" y="22" width="20" height="78" fill="#9EC6F2" opacity="0.9"/>\n'
    body += f'  <path d="M60 22 L40 6 M60 22 L80 6" {st(5)}/>\n'
    body += f'  <rect x="18" y="56" width="26" height="30" fill="#FF8FC0" {st(3)}/>\n'
    write("kart_koli.svg", 120, 108, body)


def card_mailbox() -> None:
    body = f'  <rect x="52" y="90" width="16" height="96" fill="#A0663A" {st(5)}/>\n'
    body += f'  <path d="M14 96 L14 52 Q14 22 60 22 Q106 22 106 52 L106 96 Z" fill="#6FB8F0" {st(6)}/>\n'
    body += f'  <path d="M30 62 L90 62" {st(5)}/>\n'
    body += f'  <path d="M106 60 L106 8" {st(5)}/>\n'
    body += f'  <path d="M106 8 L136 16 L106 26 Z" fill="#FF5A6E" {st(4)}/>\n'
    write("kart_posta_kutusu.svg", 140, 190, body)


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
    pelican()
    for card in ("kedi", "tavsan", "kopek", "panda"):
        card_animal(card)
    card_envelope()
    card_parcel()
    card_mailbox()
    for name, src in ITEMS.items():
        copy(src, f"esya_{name}.svg")
    for name in ("yildiz.svg", "isilti.svg", "kalp.svg"):
        copy(os.path.join("hayvan_besle", "gorseller", name), name)
