# Hayvan Dedektifi SVG üreticisi (sadece Python standart kütüphanesi).
# Çalıştırma: py svg_uret.py   (bu klasöre ve alt klasörlerine yazar)
# Stil ve yardımcılar Hayvanları Besle'nin svg_uret.py'sinden (oradan içe aktarılır, o dosyaya dokunulmaz):
# koyu mor kalın hat, radyal gradyanlı parlak dolgular, beyaz parıltılar.
#
# - hayvanlar/<ad>_govde.svg, <ad>_kafa.svg: Hayvanları Besle'deki çizimler (256 tuval; göz ve ağız yok, onları
#   hayvan_yuzu.gd çizer). Yüz yerleri FACES (Besle) ile aynı.
# - yuz_<ad>.svg: vaka rozetindeki (sağ üst) sahibin gülen yüzü (256 tuval; Besle'nin kafa çizimi + Hayvan
#   Postacısı'nın happy_face'i).
# - kart_dedektif.svg: büroda duran ve final ekranında dans eden dedektif baykuş (kahverengi tüy, krem göğüs,
#   kocaman gözler, düz yeşil kasket (ekose / kulaklı değil), kanadında büyüteç; pipo yok).
# - esya_<ad>.svg: kaybolan eşyalar (256 tuval): top (renkli plaj topu), ayi (oyuncak ayı), ucurtma.
# - Menü kapağının parçaları (yalnızca ana_menu/svg_uret.py kullanır): kart_<hayvan>.svg (kedi, tavsan, kopek, panda:
#   Besle çizimi + mutlu yüz + göğsünde kavuştuğu eşya), kart_buyutec.svg (büyüteç), kart_izler.svg (üç pati izi).
# - yiyecek_<ad>.svg (ipucu: yiyecek kırıntısı), yildiz.svg, isilti.svg, kalp.svg Hayvanları Besle'den kopya.
# Büro, olay yerleri, ayak izleri, büyüteç ve ipucu kartları kodla çizilir (buro.gd, olay_yeri.gd, ipucu.gd).

import importlib.util
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
GAMES = os.path.join(HERE, "..", "..")

_spec = importlib.util.spec_from_file_location("besle_svg", os.path.join(GAMES, "hayvan_besle", "gorseller", "svg_uret.py"))
besle = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(besle)
_spec = importlib.util.spec_from_file_location("posta_svg", os.path.join(GAMES, "hayvan_postacisi", "gorseller", "svg_uret.py"))
posta = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(posta)

st = besle.st
shine = besle.shine
ten = besle.ten


def write(name: str, w: float, h: float, body: str, defs: str = "") -> None:
    besle.HERE = HERE
    besle.write(name, w, h, body, defs)


def copy(src: str, name: str) -> None:
    with open(os.path.join(GAMES, src), encoding="utf-8") as f:
        text = f.read()
    with open(os.path.join(HERE, name), "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print(name)


def animals() -> None:
    for name, draw in besle.ANIMALS.items():
        bd, b, hd, h = draw()
        write(f"hayvanlar/{name}_govde.svg", 256, 256, b, bd)
        write(f"hayvanlar/{name}_kafa.svg", 256, 256, h, hd)


def faces() -> None:
    for name, draw in besle.ANIMALS.items():
        bd, b, hd, h = draw()
        write(f"yuz_{name}.svg", 256, 256, h + posta.happy_face(name), hd + besle.EYE_DEFS)


def detective() -> None:
    # Dedektif baykuş (256 tuval): ayaklar (128, 246) civarında
    defs = (ten("tuy", "#A8784E") + ten("gogus", "#F6E2BE") + ten("kasket", "#3FAE9C") + ten("ayak", "#FFA640")
            + ten("cam", "#CDEFFF") + ten("sap", "#B0703A") + besle.SHADOW_DEF)
    b = '  <ellipse cx="128" cy="246" rx="78" ry="9" fill="url(#golge)"/>\n'
    # Ayaklar
    for x in (104, 152):
        b += f'  <path d="M{x - 16} 240 Q{x - 12} 226 {x} 226 Q{x + 12} 226 {x + 16} 240 Q{x} 246 {x - 16} 240 Z" fill="url(#ayak)" {st(5)}/>\n'
    # Gövde ve göğüs (tüy pulları)
    b += f'  <ellipse cx="128" cy="172" rx="70" ry="72" fill="url(#tuy)" {st()}/>\n'
    b += '  <ellipse cx="128" cy="184" rx="44" ry="50" fill="url(#gogus)"/>\n'
    for row, y in enumerate((166, 186, 206)):
        for k in range(3 if row != 1 else 2):
            x = 104 + k * 24 + (12 if row == 1 else 0)
            b += f'  <path d="M{x - 9} {y} Q{x} {y + 10} {x + 9} {y}" fill="none" stroke="#C99A62" stroke-width="4" stroke-linecap="round"/>\n'
    # Sol kanat (gövdeye yaslı)
    b += f'  <path d="M62 150 Q40 190 64 230 Q84 214 86 176 Z" fill="url(#tuy)" {st(6)}/>\n'
    # Sağ kanat büyüteci tutar: sap çapraz, cam omzun üstünde
    b += f'  <rect x="176" y="150" width="14" height="62" rx="6" transform="rotate(-35 183 181)" fill="url(#sap)" {st(5)}/>\n'
    b += f'  <circle cx="214" cy="128" r="30" fill="url(#cam)" opacity="0.9" {st(8)}/>\n'
    b += '  <path d="M200 116 Q206 108 216 108" fill="none" stroke="#FFFFFF" stroke-width="6" stroke-linecap="round"/>\n'
    b += f'  <path d="M194 150 Q214 186 190 222 Q172 206 170 172 Z" fill="url(#tuy)" {st(6)}/>\n'
    # Kafa (gövdeyle bir; kulak tüyleri)
    for s in (-1, 1):
        b += f'  <path d="M{128 + s * 40} 70 L{128 + s * 60} 30 L{128 + s * 18} 58 Z" fill="url(#tuy)" {st(6)}/>\n'
    b += f'  <ellipse cx="128" cy="100" rx="66" ry="54" fill="url(#tuy)" {st()}/>\n'
    # Göz diskleri, gözler
    for x in (100, 156):
        b += f'  <circle cx="{x}" cy="104" r="28" fill="#FFF6E2" {st(5)}/>\n'
        b += f'  <circle cx="{x + 2}" cy="106" r="15" fill="url(#goz)"/>\n'
        b += f'  <circle cx="{x - 3}" cy="100" r="5" fill="#FFFFFF"/>\n'
        b += f'  <ellipse cx="{x + (-14 if x < 128 else 14)}" cy="132" rx="11" ry="6" fill="url(#yanak)"/>\n'
    # Gaga ve gülümseme
    b += f'  <path d="M118 124 L138 124 L128 142 Z" fill="url(#ayak)" {st(4)}/>\n'
    # Düz kasket: kubbe ve önde siper (ekose / kulaklı değil)
    b += f'  <path d="M74 66 Q80 30 128 28 Q176 30 182 66 Z" fill="url(#kasket)" {st(6)}/>\n'
    b += f'  <path d="M70 64 L186 64 Q196 72 182 78 L74 78 Q60 72 70 64 Z" fill="#2E8A7C" {st(5)}/>\n'
    b += '  <circle cx="128" cy="30" r="6" fill="#2E8A7C"/>\n'
    b += shine(100, 42, 12, 5)
    b += shine(92, 150, 10, 5)
    write("kart_dedektif.svg", 256, 256, b, defs + besle.EYE_DEFS)


def item_ball() -> tuple:
    # Renkli plaj topu: dilimler, beyaz göbek
    defs = besle.radial("parlak", [(0, "#FFFFFF"), (1, "#FFFFFF00")], 0.35, 0.3, 0.6)
    cx, cy, r = 128, 132, 100
    colors = ["#F05A5A", "#FFD23F", "#4F9DF0", "#5CC24A", "#FF9A3D", "#A274F0"]
    b = ""
    for k, c in enumerate(colors):
        a0 = -math.pi / 2 + k * math.tau / 6
        a1 = a0 + math.tau / 6
        b += (f'  <path d="M{cx} {cy} L{cx + math.cos(a0) * r:.1f} {cy + math.sin(a0) * r:.1f} '
              f'A{r} {r} 0 0 1 {cx + math.cos(a1) * r:.1f} {cy + math.sin(a1) * r:.1f} Z" fill="{c}"/>\n')
    b += f'  <circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#parlak)" opacity="0.45"/>\n'
    b += f'  <circle cx="{cx}" cy="{cy}" r="{r}" fill="none" {st(8)}/>\n'
    b += f'  <circle cx="{cx}" cy="{cy}" r="18" fill="#FFFFFF" {st(5)}/>\n'
    b += shine(88, 82, 24, 11)
    return defs, b


def item_teddy() -> tuple:
    # Oyuncak ayı: oturur, düğme gözlü, kırmızı papyonlu
    defs = ten("pelus", "#C98A55") + ten("pburun", "#F3D3A8") + ten("papyon", "#F05A5A")
    b = ""
    for x in (84, 172):
        b += f'  <ellipse cx="{x}" cy="220" rx="30" ry="22" fill="url(#pelus)" {st(6)}/>\n'
        b += f'  <ellipse cx="{x}" cy="224" rx="15" ry="11" fill="url(#burun)"/>\n'
    b += f'  <ellipse cx="128" cy="180" rx="58" ry="56" fill="url(#pelus)" {st()}/>\n'
    b += '  <ellipse cx="128" cy="190" rx="32" ry="32" fill="url(#burun)"/>\n'
    for x, a in ((70, 30), (186, -30)):
        b += f'  <ellipse cx="{x}" cy="172" rx="17" ry="30" transform="rotate({a} {x} 172)" fill="url(#pelus)" {st(6)}/>\n'
    for x in (80, 176):
        b += f'  <circle cx="{x}" cy="48" r="24" fill="url(#pelus)" {st(6)}/>\n'
        b += f'  <circle cx="{x}" cy="50" r="11" fill="url(#burun)"/>\n'
    b += f'  <ellipse cx="128" cy="86" rx="58" ry="52" fill="url(#pelus)" {st()}/>\n'
    b += f'  <ellipse cx="128" cy="104" rx="26" ry="20" fill="url(#burun)" {st(4)}/>\n'
    b += f'  <ellipse cx="128" cy="96" rx="9" ry="7" fill="#3B2F6B"/>\n'
    b += f'  <path d="M118 110 Q128 118 138 110" fill="none" {st(4)}/>\n'
    for x in (106, 150):
        b += f'  <circle cx="{x}" cy="78" r="7" fill="#3B2F6B"/>\n'
        b += f'  <circle cx="{x - 2}" cy="76" r="2.5" fill="#FFFFFF"/>\n'
    b += f'  <path d="M128 136 L100 122 L100 150 Z M128 136 L156 122 L156 150 Z" fill="url(#papyon)" {st(5)}/>\n'
    b += f'  <circle cx="128" cy="136" r="8" fill="#C23A3A" {st(4)}/>\n'
    b += shine(98, 64, 13, 6)
    return defs, b.replace("url(#burun)", "url(#pburun)")


def item_kite() -> tuple:
    # Eşkenar dörtgen uçurtma, çapraz çıtalar, fiyonklu kuyruk
    defs = ten("ust", "#FF8FC0") + ten("alt", "#4F9DF0")
    b = f'  <path d="M128 112 C110 160 150 180 126 214 C110 236 140 244 132 252" fill="none" stroke="#3B2F6B" stroke-width="5" stroke-linecap="round"/>\n'
    for x, y, c in ((120, 168, "#FFD23F"), (136, 204, "#5CC24A"), (122, 238, "#F05A5A")):
        b += f'  <path d="M{x} {y} L{x - 14} {y - 9} L{x - 14} {y + 9} Z M{x} {y} L{x + 14} {y - 9} L{x + 14} {y + 9} Z" fill="{c}" {st(4)}/>\n'
    b += f'  <path d="M128 12 L196 70 L128 126 L60 70 Z" fill="url(#alt)" {st(7)}/>\n'
    b += f'  <path d="M128 12 L196 70 L128 70 Z M128 70 L60 70 L128 126 Z" fill="url(#ust)"/>\n'
    b += f'  <path d="M128 12 L196 70 L128 126 L60 70 Z" fill="none" {st(7)}/>\n'
    b += '  <path d="M128 14 V124 M62 70 H194" stroke="#B0703A" stroke-width="5" stroke-linecap="round"/>\n'
    b += shine(104, 52, 12, 5, -40)
    return defs, b


ITEMS = {"top": item_ball, "ayi": item_teddy, "ucurtma": item_kite}


def items() -> None:
    for name, draw in ITEMS.items():
        defs, b = draw()
        write(f"esya_{name}.svg", 256, 256, b, defs)


KART_ESYALARI = {"kedi": "top", "tavsan": "ayi", "kopek": "ucurtma", "panda": "top"}


def card_animal(name: str) -> None:
    # Menü kapağındaki hayvan (256 tuval): Besle çizimi, göğsünde kavuştuğu eşya, mutlu yüz
    bd, b, hd, h = besle.ANIMALS[name]()
    head_defs = "".join(line + "\n" for line in hd.splitlines() if line and line not in bd)
    item_defs, item = ITEMS[KART_ESYALARI[name]]()
    s = 0.4
    held = f'  <g transform="translate({128 - 128 * s - 30:.1f} {184 - 128 * s:.1f}) rotate(-12 128 128) scale({s})">\n{item}  </g>\n'
    write(f"kart_{name}.svg", 256, 256, b + h + posta.happy_face(name) + held, bd + head_defs + besle.EYE_DEFS + item_defs)


def card_lens() -> None:
    # Büyüteç: yeşil çerçeveli cam, tahta sap
    defs = ten("cam", "#CDEFFF") + ten("sap", "#B0703A")
    b = f'  <rect x="150" y="150" width="34" height="110" rx="14" transform="rotate(-45 167 205)" fill="url(#sap)" {st(7)}/>\n'
    b += f'  <circle cx="108" cy="108" r="78" fill="url(#cam)" opacity="0.9"/>\n'
    b += f'  <circle cx="108" cy="108" r="78" fill="none" stroke="#3B2F6B" stroke-width="26"/>\n'
    b += f'  <circle cx="108" cy="108" r="78" fill="none" stroke="#3FAE9C" stroke-width="14"/>\n'
    b += '  <path d="M70 84 Q80 58 108 54" fill="none" stroke="#FFFFFF" stroke-width="12" stroke-linecap="round"/>\n'
    write("kart_buyutec.svg", 256, 256, b, defs)


def card_prints() -> None:
    # Üç pati izi, çapraz yürüyen (kahverengi)
    b = ""
    for k, (x, y) in enumerate(((60, 200), (128, 128), (196, 56))):
        off = 16 if k % 2 == 0 else -16
        cx, cy = x + off, y + off
        b += f'  <ellipse cx="{cx}" cy="{cy + 10}" rx="22" ry="18" fill="#7A5236" transform="rotate(45 {cx} {cy})"/>\n'
        for dx, dy in ((-24, -10), (-10, -26), (10, -26), (24, -10)):
            b += f'  <ellipse cx="{cx + dx}" cy="{cy + dy}" rx="7" ry="9" fill="#7A5236" transform="rotate(45 {cx} {cy})"/>\n'
    write("kart_izler.svg", 256, 256, b)


if __name__ == "__main__":
    animals()
    faces()
    detective()
    items()
    for name in KART_ESYALARI:
        card_animal(name)
    card_lens()
    card_prints()
    for name in ("yildiz.svg", "isilti.svg", "kalp.svg"):
        copy(os.path.join("hayvan_besle", "gorseller", name), name)
    for name in ("balik", "kemik", "bal", "bambu", "ot", "tohum", "havuc", "muz", "palamut", "peynir"):
        copy(os.path.join("hayvan_besle", "gorseller", "yiyecekler", name + ".svg"), "yiyecek_" + name + ".svg")
